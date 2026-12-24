import importlib.util, json, struct
from pathlib import Path
import numpy as np
from PIL import Image
s=importlib.util.spec_from_file_location("pm",str(Path(__file__).resolve().parents[1]/"painted_masks.py"));pm=importlib.util.module_from_spec(s);s.loader.exec_module(pm)
A=Path(__file__).resolve().parents[2]/"game/art/painted"
def doc(path):
    d=path.read_bytes(); n=struct.unpack("<I",d[12:16])[0]
    return json.loads(d[20:20+n]), bytearray(d), 28+n
def outfit(j):
    for node in j["nodes"]:
        if node.get("name")=="Outfit" or ("mesh" in node and j["meshes"][node["mesh"]]["name"]=="Outfit"):
            return j["meshes"][node["mesh"]]["primitives"][0]
def put_positions(src,dst,P):
    j,d,base=doc(src); a=j["accessors"][outfit(j)["attributes"]["POSITION"]]; v=j["bufferViews"][a["bufferView"]]
    assert a["componentType"]==5126
    st=base+v.get("byteOffset",0)+a.get("byteOffset",0); step=v.get("byteStride",0) or 12
    for i,p in enumerate(P.astype("<f4")): d[st+i*step:st+i*step+12]=p.tobytes()
    Path(dst).write_bytes(d)
def rgb2hsv(c):
    mx=c.max(-1); mn=c.min(-1); df=mx-mn+1e-9
    r,g,b=c[...,0],c[...,1],c[...,2]
    h=np.where(mx==r,((g-b)/df)%6,np.where(mx==g,(b-r)/df+2,(r-g)/df+4))/6
    return h,df/(mx+1e-9),mx
def pic(n): return np.asarray(Image.open(A/(n+"_color.jpg")).convert("RGB")).astype(np.float32)/255
