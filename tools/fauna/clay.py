"""Clay for animals (0.48). Bodies are unions of soft cones and balls, turned
into one smooth skin; ears, antlers, bristles and feathers are swept on
afterwards. Every vertex gets a painted colour, a surface kind and soft bone
weights, and the result is one small .glb with a skeleton.

Metres, nose toward -Z, right is +X, feet at y=0. Requires numpy,
scikit-image and fast-simplification. No outside art goes in.
"""
import json
import math
import struct

import numpy as np
import fast_simplification
from skimage.measure import marching_cubes

# Surface kinds, read by game/art/fur.gdshader from UV2.y.
FUR, LEG, FEATHER, SKIN, SHELL, HORN, EYE, STONE, BARK, WOOD = range(10)
SIDES = ((-1,"_L"),(1,"_R"))


def hexed(c):
    if isinstance(c,str):
        c = c.lstrip("#")
        return np.array([int(c[i:i+2],16)/255 for i in (0,2,4)])
    return np.asarray(c,float)


def ease(a,b,v):
    t = np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def mix(a,b,t):
    return np.asarray(a)+(np.asarray(b)-np.asarray(a))*np.asarray(t)[...,None]


def unit(v):
    v = np.asarray(v,float)
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)


def noise(p,scale,seed=0):
    """Smooth value noise in three dimensions, 0 to 1."""
    q = np.asarray(p,float)/scale+seed*17.31
    i = np.floor(q).astype(np.int64)
    f = q-i
    f = f*f*(3-2*f)
    out = 0
    for dx in (0,1):
        for dy in (0,1):
            for dz in (0,1):
                h = ((i[...,0]+dx)*374761393+(i[...,1]+dy)*668265263+(i[...,2]+dz)*2147483647+seed*1274126177) & 0xFFFFFFFF
                h = ((h^(h>>13))*1274126177) & 0xFFFFFFFF
                w = (f[...,0] if dx else 1-f[...,0])*(f[...,1] if dy else 1-f[...,1])*(f[...,2] if dz else 1-f[...,2])
                out = out+w*(((h^(h>>16)) & 0xFFFF)/65535.)
    return out


def turned(v,pitch=0.,yaw=0.,roll=0.):
    """Rotate by degrees: pitch lifts the nose, yaw turns it left, roll leans right."""
    a,b,c = (math.radians(q) for q in (pitch,yaw,roll))
    rx = np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]])
    ry = np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]])
    rz = np.array([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]])
    return np.asarray(v,float)@(ry@rx@rz).T


def curve(points,n):
    """A smooth line through the given points, n+1 of them out."""
    p = np.asarray(points,float)
    if len(p)==2:
        return p[0]+(p[1]-p[0])*np.linspace(0,1,n+1)[:,None]
    q = np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]])
    out = []
    for t in np.linspace(0,len(p)-1,n+1):
        i = min(int(t),len(p)-2)
        f = t-i
        a,b,c,d = q[i:i+4]
        out.append(.5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f*f+(3*b-a-3*c+d)*f**3))
    return np.array(out)


class Clay:
    def __init__(self,name,vox=.012,tris=1800,soft=.05,skin=.035,detail=1.):
        self.name,self.vox,self.tris,self.soft,self.skin = name,vox,tris,soft,skin
        # Small animals want finer hair: detail multiplies the rest position.
        self.detail = detail
        self.bones,self.at,self.parent = [],{},{}
        self.prims,self.pieces = [],[]
        self.paint = None
        self.body = None

    # ---------------------------------------------------------- skeleton

    def bone(self,name,at,parent=None):
        self.bones.append(name)
        self.at[name] = np.asarray(at,float)
        self.parent[name] = parent
        return name

    def limb(self,pair,points,parent):
        """Both legs of a pair: hip, knee, ankle and the tip on the ground.
        Bones leg<pair>a, b, c and the bare tip bone t."""
        for s,tag in SIDES:
            last = parent
            for seg,p in zip("abct",points):
                last = self.bone(f"leg{pair}{seg}{tag}",(p[0]*s,p[1],p[2]),last)

    # ---------------------------------------------------------- clay

    def cone(self,a,b,ra,rb,bone,color,kind=FUR,fur=.6,k=None,sx=1.,tag="",carve=False):
        """A soft cone from a to b. bone may be a pair: weight runs from one
        to the other along it. sx widens or narrows it across the body."""
        self.prims.append(dict(form="cone",a=np.asarray(a,float),b=np.asarray(b,float),ra=ra,rb=rb,
            bone=(bone,bone) if isinstance(bone,str) else bone,color=hexed(color),kind=kind,fur=fur,
            k=self.soft if k is None else k,sx=sx,tag=tag,carve=carve))

    def ball(self,c,r,bone,color,kind=FUR,fur=.6,k=None,tag="",pitch=0.,yaw=0.,roll=0.,carve=False):
        r = np.full(3,r) if np.isscalar(r) else np.asarray(r,float)
        self.prims.append(dict(form="ball",a=np.asarray(c,float),r=r,turn=turned(np.eye(3),pitch,yaw,roll).T,
            bone=(bone,bone) if isinstance(bone,str) else bone,color=hexed(color),kind=kind,fur=fur,
            k=self.soft if k is None else k,tag=tag,carve=carve))

    def twin(self,make):
        """make(side,tag,mirror) for both sides; mirror flips a point."""
        for s,tag in SIDES:
            make(s,tag,lambda p,s=s: (p[0]*s,p[1],p[2]))

    @staticmethod
    def distance(prim,p):
        if prim["form"]=="cone":
            sx = prim["sx"]
            q = p-prim["a"]
            q = q/np.array([sx,1,1])
            ba = (prim["b"]-prim["a"])/np.array([sx,1,1])
            l2 = max(ba@ba,1e-12)
            rr = prim["ra"]-prim["rb"]
            a2 = l2-rr*rr
            il2 = 1/l2
            y = q@ba
            z = y-l2
            c = q*l2-y[...,None]*ba
            x2 = np.einsum("...i,...i->...",c,c)
            y2,z2 = y*y*l2,z*z*l2
            k = np.sign(rr)*rr*rr*x2
            a2 = max(a2,1e-12)
            d = (np.sqrt(np.maximum(x2*a2*il2,0))+y*rr)*il2-prim["ra"]
            d = np.where(np.sign(z)*a2*z2>k,np.sqrt(x2+z2)*il2-prim["rb"],
                np.where(np.sign(y)*a2*y2<k,np.sqrt(x2+y2)*il2-prim["ra"],d))
            return d*min(1,sx) if sx<1 else d
        q = (p-prim["a"])@prim["turn"]
        r = prim["r"]
        k0 = np.linalg.norm(q/r,axis=-1)
        k1 = np.linalg.norm(q/(r*r),axis=-1)
        return np.where(k1>1e-9,k0*(k0-1)/np.maximum(k1,1e-9),-r.min())

    @staticmethod
    def along(prim,p):
        """How far along a cone a point lies, 0 to 1."""
        if prim["form"]=="ball":
            return np.zeros(p.shape[:-1])
        ba = prim["b"]-prim["a"]
        return np.clip((p-prim["a"])@ba/max(ba@ba,1e-12),0,1)

    @staticmethod
    def join(d,e,prim):
        k = prim["k"]
        if prim["carve"]:
            e = -e
            h = np.maximum(k-np.abs(d-e),0)/max(k,1e-9)
            return np.maximum(d,e)+h*h*k*.25
        h = np.maximum(k-np.abs(d-e),0)/max(k,1e-9)
        return np.minimum(d,e)-h*h*k*.25

    def field(self,p):
        d = np.full(p.shape[:-1],9.)
        for prim in self.prims:
            d = self.join(d,self.distance(prim,p),prim)
        return d

    def bounds(self,prim):
        if prim["form"]=="cone":
            r = max(prim["ra"],prim["rb"])
            pad = np.array([r*max(prim["sx"],1),r,r])
            return np.minimum(prim["a"],prim["b"])-pad,np.maximum(prim["a"],prim["b"])+pad
        return prim["a"]-prim["r"].max(),prim["a"]+prim["r"].max()

    def slope(self,p,h=None):
        h = h or self.vox*.5
        g = np.stack([self.field(p+e)-self.field(p-e) for e in np.eye(3)*h],-1)
        return unit(g)

    def model(self):
        """Turn the clay into a mesh: V, normals, faces, colour, kind, fur, weights."""
        lo = np.min([self.bounds(p)[0] for p in self.prims if not p["carve"]],0)-self.vox*4
        hi = np.max([self.bounds(p)[1] for p in self.prims if not p["carve"]],0)+self.vox*4
        size = np.ceil((hi-lo)/self.vox).astype(int)+1
        grid = np.full(size,self.soft+.2,np.float32)
        axes = [lo[i]+np.arange(size[i])*self.vox for i in range(3)]
        for prim in self.prims:
            a,b = self.bounds(prim)
            pad = prim["k"]+self.vox*3
            i0 = np.clip(((a-pad-lo)/self.vox).astype(int),0,size-1)
            i1 = np.clip(((b+pad-lo)/self.vox).astype(int)+2,1,size)
            box = tuple(slice(i0[i],i1[i]) for i in range(3))
            p = np.stack(np.meshgrid(*[axes[i][box[i]] for i in range(3)],indexing="ij"),-1)
            grid[box] = self.join(grid[box],self.distance(prim,p),prim)
        v,f,_,_ = marching_cubes(grid,0.)
        v = v*self.vox+lo
        keep = 1-self.tris/len(f)
        v,f = fast_simplification.simplify(v.astype(np.float32),f.astype(np.int32),target_reduction=float(np.clip(keep,0,.999)),agg=4)
        v = v.astype(float)
        for _ in range(3):
            v = v-self.slope(v)*np.clip(self.field(v),-self.vox,self.vox)[:,None]
        n = self.slope(v)
        # Outward faces, counter-clockwise.
        c = np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        if np.sum(np.einsum("ij,ij->i",c,n[f].mean(1)))<0:
            f = f[:,::-1]
        solid = [p for p in self.prims if not p["carve"]]
        d = np.stack([self.distance(p,v) for p in solid],-1)
        near = d-d.min(-1,keepdims=True)
        tint = np.exp(-near/(self.skin*.33))
        tint /= tint.sum(-1,keepdims=True)
        color = tint@np.stack([p["color"] for p in solid])
        fur = tint@np.array([p["fur"] for p in solid],float)
        kind = np.array([p["kind"] for p in solid],float)[np.argmax(tint,-1)]
        pull = np.exp(-near/self.skin)
        w = np.zeros((len(v),len(self.bones)))
        for j,p in enumerate(solid):
            t = self.along(p,v)
            w[:,self.bones.index(p["bone"][0])] += pull[:,j]*(1-t)
            w[:,self.bones.index(p["bone"][1])] += pull[:,j]*t
        self.tags = {}
        for j,p in enumerate(solid):
            if p["tag"]:
                self.tags[p["tag"]] = self.tags.get(p["tag"],0)+tint[:,j]
        # Creases and the ground's own shade, painted in.
        span = (hi-lo).max()
        shade = np.zeros(len(v))
        for h in (.012,.03,.06,.12):
            h *= span
            shade += np.clip((h-self.field(v+n*h))/h,0,1)
        shade = 1-.16*shade
        shade *= 1-.16*np.clip(-n[:,1],0,1)
        if self.paint:
            color = self.paint(v,n,color,self.tags)
        color = np.clip(color*shade[:,None],0,1)
        self.body = dict(v=v,n=n,f=f,c=color,k=kind,fur=fur,w=w)
        return self.body

    # ---------------------------------------------------------- swept parts

    def piece(self,v,n,f,c,kind,fur,w):
        self.pieces.append(dict(v=np.asarray(v,float),n=unit(n),f=np.asarray(f,int),c=np.asarray(c,float),
            k=np.full(len(v),float(kind)),fur=np.full(len(v),float(fur)) if np.isscalar(fur) else np.asarray(fur,float),w=w))

    def weigh(self,bone,count,t=None):
        """Weights for count vertices. bone is one name, or a list spread
        evenly along t."""
        w = np.zeros((count,len(self.bones)))
        if isinstance(bone,str):
            w[:,self.bones.index(bone)] = 1
            return w
        x = np.clip(t,0,1)*(len(bone)-1)
        i = np.minimum(x.astype(int),len(bone)-2)
        for j,(a,q) in enumerate(zip(i,x-i)):
            w[j,self.bones.index(bone[a])] += 1-q
            w[j,self.bones.index(bone[a+1])] += q
        return w

    def tube(self,points,radii,bone,color,kind=HORN,fur=.1,sides=6,steps=None,flat=1.,face=(0,0,1),back=None,cup=0.,tip=None):
        """Sweep a round, flat or cupped section along a line. flat squashes it
        along face; back colours the side away from face; tip the far end."""
        steps = steps or max(1,(len(points)-1)*2)
        p = curve(points,steps)
        t = np.linspace(0,1,steps+1)
        r = np.interp(t,np.linspace(0,1,len(radii)),radii)
        face = np.asarray(face,float)
        rows,norms,cols = [],[],[]
        c0,c1 = hexed(color),hexed(back if back is not None else color)
        ctip = None if tip is None else hexed(tip)
        for i in range(steps+1):
            d = unit(p[min(i+1,steps)]-p[max(i-1,0)])
            u = face-d*(face@d)
            if np.linalg.norm(u)<1e-4:
                u = np.cross(d,[1,0,0])
            u = unit(u)
            s = np.cross(d,u)
            for j in range(sides):
                a = math.tau*(j+.5)/sides if sides!=4 else math.tau*j/4
                x,y = math.cos(a),math.sin(a)
                rows.append(p[i]+s*x*r[i]+u*(y*r[i]*flat+cup*r[i]*x*x))
                norms.append(unit(s*x*flat+u*y+1e-6))
                c = c0 if y>=-.05 else c1
                if ctip is not None:
                    c = mix(c,ctip,np.asarray(ease(.55,1,t[i])))
                cols.append(c)
        f = []
        for i in range(steps):
            for j in range(sides):
                a,b = i*sides+j,i*sides+(j+1)%sides
                f += [(a,a+sides,b),(b,a+sides,b+sides)]
        if radii[-1]>1e-4:
            f += [(steps*sides,steps*sides+j+1,steps*sides+j) for j in range(1,sides-1)]
        f = np.array(f)
        v = np.array(rows)
        c = np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        if np.sum(np.einsum("ij,ij->i",c,np.array(norms)[f].mean(1)))<0:
            f = f[:,::-1]
        self.piece(v,norms,f,np.array(cols),kind,fur,self.weigh(bone,len(v),np.repeat(t,sides)))

    def ear(self,base,tip,width,bone,color,inside,face,kind=FUR,fur=.5,cup=.35,round_=False):
        """A leaf of an ear, hollow toward face."""
        r = [width*.55,width,width*.95,width*.75,width*.3] if round_ else [width*.6,width,width*.8,width*.45,0.004]
        mid = (np.asarray(base,float)+np.asarray(tip,float))/2-np.asarray(face,float)*width*.18
        self.tube([base,mid,tip],r,bone,color,kind,fur,sides=6,steps=4,flat=.22,face=-np.asarray(face,float),back=inside,cup=cup)

    def tufts(self,where,flow,long,wide,count,bone=None,color=None,tip=None,seed=1,lift=.35,fur=.8,kind=FUR,jitter=.25):
        """Locks of hair standing out of the skin. where(v,n) says how likely
        each vertex is to carry one; they lie along flow, raised by lift, and
        take the skin's own weights and colour unless told otherwise."""
        b = self.body
        rng = np.random.default_rng(seed)
        tri = b["v"][b["f"]]
        area = np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
        chance = np.clip(where(b["v"],b["n"]),0,1)[b["f"]].mean(1)*area
        if chance.sum()<=0:
            raise ValueError(f"{self.name}: no skin for tufts")
        pick = rng.choice(len(tri),count,p=chance/chance.sum())
        uvw = rng.dirichlet([1,1,1],count)
        at = np.einsum("ij,ijk->ik",uvw,tri[pick])
        n = unit(np.einsum("ij,ijk->ik",uvw,b["n"][b["f"]][pick]))
        c = np.einsum("ij,ijk->ik",uvw,b["c"][b["f"]][pick])
        w = np.einsum("ij,ijk->ik",uvw,b["w"][b["f"]][pick])
        w /= w.sum(1,keepdims=True)
        if bone:
            w = self.weigh(bone,count)
        flow = flow(at) if callable(flow) else np.tile(np.asarray(flow,float),(count,1))
        flow = unit(flow+rng.normal(0,jitter,(count,3)))
        flow = unit(flow-n*np.einsum("ij,ij->i",flow,n)[:,None])
        d = unit(flow*(1-lift)+n*lift)
        s = unit(np.cross(d,n))
        l = (long(at) if callable(long) else long)*rng.uniform(.65,1.25,count)
        base = c if color is None else np.tile(hexed(color),(count,1))
        end = base*1.25 if tip is None else np.tile(hexed(tip),(count,1))
        end = end*rng.uniform(.8,1.15,(count,1))
        v,nn,f,cc,ww,ff = [],[],[],[],[],[]
        for i in range(count):
            o = at[i]-n[i]*wide*.4
            k = len(v)
            v += [o-s[i]*wide,o+s[i]*wide,o+n[i]*wide*.9,o+d[i]*l[i]]
            nn += [unit(n[i]-s[i]*.5),unit(n[i]+s[i]*.5),n[i],unit(n[i]+d[i]*.4)]
            f += [(k,k+2,k+3),(k+2,k+1,k+3),(k+1,k,k+3)]
            cc += [base[i]*.8,base[i]*.8,base[i],np.clip(end[i],0,1)]
            ww += [w[i]]*4
            ff += [fur]*4
        f,v,nn = np.array(f),np.array(v),np.array(nn)
        c = np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        out = v[f].mean(1)-np.repeat(np.array([v[4*i:4*i+4].mean(0) for i in range(count)]),3,0)
        flip = np.einsum("ij,ij->i",c,out)<0
        f[flip] = f[flip][:,::-1]
        self.piece(v,nn,f,np.array(cc),kind,np.array(ff),np.array(ww))

    def eye(self,at,r,bone,color="17110d",iris=None,out=None):
        """A glossy bead. out is the way it looks; the iris rings the middle."""
        rings,seg = 4,7
        out = unit(out if out is not None else (np.sign(at[0]),.1,-.4))
        u = unit(np.cross(out,[0,1,.01])); w = np.cross(out,u)
        v,n,c = [np.asarray(at)+out*r],[out],[hexed(color)]
        for i in range(1,rings):
            a = math.pi*.62*i/(rings-1)
            for j in range(seg):
                b = math.tau*j/seg
                d = out*math.cos(a)+(u*math.cos(b)+w*math.sin(b))*math.sin(a)
                v.append(np.asarray(at)+d*r); n.append(d)
                c.append(hexed(iris) if iris and i==1 else hexed(color)*(1 if i<2 else .7))
        f = [(0,1+j,1+(j+1)%seg) for j in range(seg)]
        for i in range(rings-2):
            for j in range(seg):
                a,b = 1+i*seg+j,1+i*seg+(j+1)%seg
                f += [(a,a+seg,b),(b,a+seg,b+seg)]
        f,v = np.array(f),np.array(v)
        q = np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        if np.sum(np.einsum("ij,ij->i",q,np.array(n)[f].mean(1)))<0:
            f = f[:,::-1]
        self.piece(v,n,f,np.array(c),EYE,0,self.weigh(bone,len(v)))

    # ---------------------------------------------------------- out

    def finish(self,path):
        parts = [self.body]+self.pieces if self.body else self.pieces
        for p in parts:      # bones added after a part was swept
            p["w"] = np.pad(p["w"],((0,0),(0,len(self.bones)-p["w"].shape[1])))
        v = np.vstack([p["v"] for p in parts]); n = np.vstack([p["n"] for p in parts])
        c = np.vstack([p["c"] for p in parts]); w = np.vstack([p["w"] for p in parts])
        k = np.concatenate([p["k"] for p in parts]); fur = np.concatenate([p["fur"] for p in parts])
        f,base = [],0
        for p in parts:
            f.append(p["f"]+base); base += len(p["v"])
        f = np.vstack(f)
        order = np.argsort(-w,1)[:,:4]
        top = np.take_along_axis(w,order,1)
        top[top<.03] = 0
        top /= top.sum(1,keepdims=True)
        assert np.isfinite(v).all() and np.isfinite(n).all() and len(v)<65535,self.name
        chunks = [
            ("POSITION",v.astype("<f4"),"VEC3",5126,False),
            ("NORMAL",unit(n).astype("<f4"),"VEC3",5126,False),
            ("COLOR_0",np.round(np.clip(np.c_[c,fur],0,1)*255).astype("u1"),"VEC4",5121,True),
            ("TEXCOORD_0",(v[:,:2]*self.detail).astype("<f4"),"VEC2",5126,False),
            ("TEXCOORD_1",np.c_[v[:,2]*self.detail,k].astype("<f4"),"VEC2",5126,False),
            ("JOINTS_0",order.astype("u1"),"VEC4",5121,False),
            ("WEIGHTS_0",top.astype("<f4"),"VEC4",5126,False)]
        blob,views,accessors = b"",[],[]
        def add(a,kind,comp,norm,target=None):
            nonlocal blob
            raw = a.tobytes()
            views.append({"buffer":0,"byteOffset":len(blob),"byteLength":len(raw),**({"target":target} if target else {})})
            blob += raw+b"\0"*(-len(raw)%4)
            acc = {"bufferView":len(views)-1,"componentType":comp,"count":len(a),"type":kind}
            if norm:
                acc["normalized"] = True
            accessors.append(acc)
            return len(accessors)-1
        attr = {}
        for name,a,kind,comp,norm in chunks:
            attr[name] = add(a,kind,comp,norm,34962)
        accessors[attr["POSITION"]].update(min=v.min(0).tolist(),max=v.max(0).tolist())
        index = add(f.astype("<u2").reshape(-1),"SCALAR",5123,False,34963)
        bind = np.tile(np.eye(4,dtype="<f4"),(len(self.bones),1,1))
        nodes = []
        for i,b in enumerate(self.bones):
            up = self.parent[b]
            here = self.at[b]-(self.at[up] if up else 0)
            node = {"name":b,"translation":[round(float(q),5) for q in here]}
            kids = [j for j,x in enumerate(self.bones) if self.parent[x]==b]
            if kids:
                node["children"] = kids
            nodes.append(node)
            bind[i,3,:3] = -self.at[b]
        binds = add(bind.reshape(-1,16),"MAT4",5126,False)
        nodes.append({"name":self.name.capitalize(),"mesh":0,"skin":0})
        doc = {"asset":{"version":"2.0","generator":"tools/fauna"},"scene":0,
            "scenes":[{"nodes":[0,len(self.bones)]}],"nodes":nodes,
            "skins":[{"joints":list(range(len(self.bones))),"inverseBindMatrices":binds,"skeleton":0}],
            "meshes":[{"name":self.name,"primitives":[{"attributes":attr,"indices":index,"material":0}]}],
            "materials":[{"name":"coat","pbrMetallicRoughness":{"metallicFactor":0}}],
            "accessors":accessors,"bufferViews":views,"buffers":[{"byteLength":len(blob)}]}
        text = json.dumps(doc,separators=(",",":")).encode()
        text += b" "*(-len(text)%4)
        with open(path,"wb") as out:
            out.write(struct.pack("<III",0x46546C67,2,28+len(text)+len(blob)))
            out.write(struct.pack("<II",len(text),0x4E4F534A)+text)
            out.write(struct.pack("<II",len(blob),0x004E4942)+blob)
        return len(f),len(v),len(self.bones)
