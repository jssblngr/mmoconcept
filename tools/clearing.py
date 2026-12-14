"""Run with blender -b --factory-startup -P tools/clearing.py"""
from pathlib import Path
from math import sin, cos, pi
from random import Random

import bpy
import bmesh

out = Path(__file__).resolve().parents[1] / "game/art"
rng = Random(26)
uniform = rng.uniform
bpy.ops.wm.read_factory_settings(use_empty=True)
vertices, faces, colors = [], [], []


def loft(rings, tint, bevel=0):
    """Join horizontal outlines, winding outward, with chipped stone edges."""
    mesh = bmesh.new()
    loops = [[mesh.verts.new(p) for p in ring] for ring in rings]
    mesh.faces.new(loops[0][::-1])
    mesh.faces.new(loops[-1])
    for low, high in zip(loops, loops[1:]):
        for i in range(len(low)):
            mesh.faces.new((low[i-1], low[i], high[i], high[i-1]))
    if bevel:
        bmesh.ops.bevel(mesh, geom=list(mesh.edges), offset=bevel, segments=1)
    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    mesh.normal_update()
    mesh.verts.index_update()
    base = len(vertices)
    vertices.extend(tuple(v.co) for v in mesh.verts)
    for face in mesh.faces:
        faces.append([base + v.index for v in face.verts])
        shade = uniform(.89, 1.08) * (1 + .19 * face.normal.z)
        colors.extend([tuple((c * shade)**.64 for c in tint) + (1,)] * len(face.verts))
    mesh.free()


def export(name):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    paint = data.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for item, color in zip(paint.data, colors):
        item.color = color
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    bpy.ops.export_scene.gltf(filepath=str(out / (name + ".glb")), export_materials='NONE',
                              export_vertex_color='ACTIVE', export_all_vertex_colors=True)
    bpy.data.objects.remove(obj, do_unlink=True)
    vertices.clear()
    faces.clear()
    colors.clear()


def slate():
    return rng.choice([(.26,.22,.17), (.33,.29,.23), (.25,.24,.22), (.37,.31,.22)])


for side in [-1, 1]:
    z = -.12
    for top, width in [(.32,1.52),(.49,1.34),(.98,1.16),(1.45,1.2),(2,1.17),
                       (2.53,1.18),(2.91,1.23),(3.04,1.45),(3.24,1.55)]:
        loft([[(side*2.6 + x*width + uniform(-.023,.023), y*(width+.14) + uniform(-.03,.03), h)
               for x,y in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]] for h in [z,top]], slate(), .043)
        z = top

# Radial joints instead of intersecting box faces.
for i in range(15):
    key = i == 7
    start, end = i*pi/15, (i+1)*pi/15
    inner = 1.83 if key else 2.02
    outer = 3.44 if key else uniform(3.1,3.23)
    depth = .88 if key else uniform(.63,.72)
    loft([[(r*cos(a), y, 3.24+r*sin(a)) for r,a in
           [(inner,start),(outer,start),(outer,end),(inner,end)]]
          for y in [-depth,depth]], (.49,.35,.18) if key else slate(), .046)
export("old_arch")

for variant in range(2):
    angles = [i*pi/4 + uniform(-.15,.15) for i in range(8)]
    loft([[(r*cos(a)*uniform(.83,1.1)+z*.28, r*sin(a)*.76, z+uniform(-.06,.06))
           for a in angles] for z,r in [(-.32,.81),(.12,1),(.48,.74),(.56,.39)]],
         slate(), .035)
    export("shale%d" % variant)

def circle(x,y,z,r,count=7):
    return [(x+r*cos(i*2*pi/count), y+r*sin(i*2*pi/count), z) for i in range(count)]


loft([circle(0,0,z,r,10) for z,r in [(-.04,.055),(.11,.031),(.64,.018),(.99,.005)]],
     (.105,.052,.027))
for row in range(9):
    height = .32+row*.076
    length = .32*(1-height)**.75
    for i in range(9):
        a = (i+row*.44)*2*pi/9+uniform(-.17,.17)
        x,y = cos(a),sin(a)
        span = length*uniform(.72,1.23)
        h = height+uniform(-.025,.025)
        green = (.022+row*.006,.087+row*.016,.058+row*.004)
        # Drooping sprays with broken tips and a raised central ridge.
        for j in range(3):
            d = span*(.39+.25*j)
            z = h-.28*d
            w = span*(.41-.066*j)
            loft([circle(x*d,y*d,z-.024,w*.35,5),
                  circle(x*d,y*d,z,w,5),
                  circle(x*(d-w*.52),y*(d-w*.52),z+w*.91,w*.16,5)],green)
loft([circle(0,0,.87,.063),circle(0,0,1.02,.004)],(.08,.23,.075))
export("fir")

loft([[(x + uniform(-.034,.034), y + uniform(-.03,.03), z)
       for x,y in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]]
      for z in [-.5,.5]],(.9,.9,.9),.085)
export("wall")
