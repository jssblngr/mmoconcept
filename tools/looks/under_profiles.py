"""The ten bodies from the side, each under its painting at one scale. Run from the repository's root:

    python3 tools/looks/under_profiles.py out.png
"""
import sys,json,subprocess
from PIL import Image,ImageDraw
sys.path.insert(0,'tools/looks')
from under_sheets import Figure,MARKS,SHEETS
import tempfile,os;S=tempfile.mkdtemp()+'/'
B='human_m human_f elf_m elf_f dwarf_m dwarf_f halfling_m halfling_f zo_m zo_f'.split()
from under import rests,A
n=[""]*5; items=[]
T=dict(human_m=1.80,human_f=1.76,elf_m=1.88,elf_f=1.84,dwarf_m=1.40,dwarf_f=1.37,halfling_m=1.14,halfling_f=1.10,zo_m=2.13,zo_f=2.09)
W={}
from face_bodies import BODIES
for b in B:
    hy=BODIES[b]['rest']['Head'][1]; head=T[b]-hy; w=T[b]*.42; W[b]=w
    items.append(dict(body=b,worn=n,turn=90,wide=w/head,up=(T[b]-w*.5-hy)/head+.03))
json.dump(dict(items=items),open(S+'p.json','w'))
print(subprocess.run(['python3','tools/looks/board.py',S+'p.png','10','380',S+'p.json'],capture_output=True,text=True).stdout[:20])
r=Image.open(S+'p.png'); out=Image.new('RGB',(1900,1520))
for i,b in enumerate(B):
    m=MARKS[b]; im=Image.open(SHEETS/'flat'/(b+'.jpg')); f=Figure(b); k=380/(W[b]/f.metre); px=380/k
    cx=f.side[m['pit']].mean()+px*.03; y0=m['top']-px*.009
    q=im.crop((int(cx-px/2),int(y0),int(cx+px/2),int(y0+px))).resize((380,380),Image.LANCZOS)
    out.paste(q,((i%5)*380,(i//5)*760)); out.paste(r.crop((i*380,0,(i+1)*380,380)),((i%5)*380,(i//5)*760+380))
out.save(sys.argv[1])
