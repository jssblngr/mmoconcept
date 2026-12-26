"""Renders travellers for tools/looks/gear_worn.gd in four processes at once and joins the pictures. From the root:

    python3 tools/looks/board.py out.png COLUMNS WIDTH[xHEIGHT] jobs.json

jobs.json is {"items": [...]}. An item: body; worn, five dyes or "" for off: [cloak, head, shirt, trousers, boots]; turn in
degrees (180 front, 90 side, 0 back); pitch (34 is the game's camera); and full: true for the whole figure, or wide (how many
heads across) and up (how many heads above the chin the middle is). Also walk, clip and at, guise. gear_worn.gd has the rest.
"""
import json,sys,subprocess,os
from PIL import Image
out,cols,cell,jobs=sys.argv[1],int(sys.argv[2]),sys.argv[3],json.load(open(sys.argv[4]))
w,h=(list(map(int,cell.split('x')))*2)[:2]
items=jobs['items']; k=min(4,len(items)); ps=[]
for i in range(k):
    part=dict(jobs,items=items[i::k],cols=1,cell=w,tall=h); json.dump(part,open(f'{out}.{i}.json','w'))
    ps.append(subprocess.Popen(['sh','tools/looks/gear_worn.sh',f'{out}.{i}.json',f'{out}.{i}.png'],stdout=open(f'{out}.{i}.log','w'),stderr=subprocess.STDOUT))
[p.wait() for p in ps]
sheet=Image.new('RGB',(cols*w,-(-len(items)//cols)*h))
err=set()
for i in range(k):
    for l in open(f'{out}.{i}.log'):
        if 'ERROR' in l or 'WARNING' in l: err.add(l.strip()[:200])
    im=Image.open(f'{out}.{i}.png')
    for n in range(len(items[i::k])):
        j=i+n*k; sheet.paste(im.crop((0,n*h,w,(n+1)*h)),((j%cols)*w,(j//cols)*h))
sheet.save(out); print(sheet.size,*sorted(err)[:12],sep='\n')
