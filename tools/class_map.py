"""Draws every class between Earth, Sun and Moon. SPOILERS.

    python3 tools/class_map.py "25 December 2026" docs/art/classes/all-classes-2026-12-25.jpg

To revise it, change the list below and draw it with a new date and a new name,
so that the older ones stay. Each class has its shares of Earth, Sun and Moon,
adding up to 1. It stops if one lies outside the circles it is listed under, and
says so if two may touch. Needs Node with Playwright, and ImageMagick.
"""
import base64,os,re,subprocess,sys,tempfile
if len(sys.argv)!=3: sys.exit(__doc__)
DATE,OUT=sys.argv[1],os.path.abspath(sys.argv[2])
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
R,HERE=ROOT+'/game/icons/',ROOT+'/docs/art/classes/map/'
def svg(path):
    s=open(path+'.svg').read(); return re.search(r'<svg[^>]*>(.*)</svg>',s,re.S).group(1).replace('#ffffff','currentColor').replace('#fff"','currentColor"')
own=lambda name: svg(R+name)
ext=lambda name: svg(HERE+name)
IN,PLAN,IDEA='in','plan','idea'
C=[ # name, group, spot (earth,sun,moon), icon, state, line
('Fighter','E',(.62,.19,.19),own('professions/fighter'),IN,'Goes out, gets bitten, comes home and compares.'),
('Anchor','E',(.73,.17,.10),own('dock/anchor'),IN,'They bite you, and not your friends.'),
('Mauler','E',(.91,.05,.04),own('tools/hammer'),IN,'The worse you’re hurt, the harder you hit.'),
('Fencer','E',(.80,.05,.15),ext('fencer'),PLAN,'They miss, and you’ve already hit back.'),
('Strider','E',(.70,.05,.25),ext('wingfoot'),PLAN,'You’re never where they look.'),
('Ranger','E',(.525,.275,.20),ext('pocket-bow'),PLAN,'The first arrow comes sooner.'),
('Lancer','E',(.83,.17,0),ext('barbed-spear'),IDEA,'You strike from the second row.'),
('Healer','S',(.19,.62,.19),own('own/ember-hand'),IN,'Looks at where it hurts before looking at who did it.'),
('Lifecaller','S',(.05,.91,.04),own('care/raise'),IN,'Nobody is too far down.'),
('Beacon','S',(.04,.80,.16),own('own/ring-fire'),IN,'Your warmth spills over.'),
('Scholar','M',(.12,.12,.76),ext('spell-book'),PLAN,'A deep pool, a wide light, and sitting still.'),
('Paladin','ES',(.495,.385,.12),ext('bordered-shield'),PLAN,'Each bite you take for a friend warms you.'),
('Wayfarer','ES',(.49,.49,.02),own('own/kettle'),IN,'A bit of both, anywhere.'),
('Viper','EM',(.50,.06,.44),ext('snake'),PLAN,'You throw, you wait, it slows down.'),
('Warden','EM',(.55,.15,.30),ext('paw-print'),PLAN,'You know how it thinks.'),
('Herald','EM',(.415,.235,.35),ext('hunting-horn'),IDEA,'Keeps the whole line in step with music.'),
('Blightblade','EM',(.64,.01,.35),ext('dripping-blade'),IDEA,'Strongest when nearly down.'),
('Conduit','SM',(.142,.495,.363),ext('droplets'),PLAN,'Neither quite the Sun’s nor quite the Moon’s.'),
('Geomancer','SM',(.10,.36,.54),ext('stone-stack'),IDEA,'Sets stones that hold a place for your friends.'),
('Traveller','C',(1/3,1/3,1/3),own('professions/traveller'),IN,'A bit of everything. Everybody begins here.'),
]
assert len(C)==20
def near(s,c): d=[a-b for a,b in zip(s,c)]; return (-(d[0]*d[1]+d[1]*d[2]+d[2]*d[0]))**.5
WIDE={'E':.6,'S':.6,'M':.69}
for n,g,s,*_ in C:
    inn=''.join(k for k,c in zip('ESM',((1,0,0),(0,1,0),(0,0,1))) if near(s,c)<WIDE[k]); assert inn==(g if g!='C' else 'ESM') and abs(sum(s)-1)<.002,(n,g,inn,sum(s))
W=1800; side=1500; hgt=side*1812/2036; X0=(W-side)/2; Y0=232   # triangle box
at=lambda s:(X0+side*(s[1]+s[2]/2), Y0+hgt*(1-s[2]))
E,S,M=at((1,0,0)),at((0,1,0)),at((0,0,1))
bg=base64.b64encode(open(HERE+'backdrop.jpg','rb').read()).decode()
img=side*2048/2036
TINT={'E':'#8fd07a','S':'#f3c462','M':'#b9cdf2','ES':'#cfcf68','EM':'#93cfc0','SM':'#dcd3c0','C':'#f4ecd8'}
HEAD={'E':('Earth','fighting'),'S':('Sun','healing'),'M':('Moon','scholars'),'ES':('Earth and Sun',''),'EM':('Earth and Moon',''),'SM':('Sun and Moon',''),'C':('All three','')}
def badge(icon,col,state,size):
    return f'<span class="b {state}" style="width:{size}px;height:{size}px;color:{col};border-color:{col}"><svg viewBox="0 0 512 512">{icon}</svg></span>'
o=[]
def boxes(n,s): x,y=at(s); w=len(n)*7.6+14; return [(x-44,y-44,x+44,y+44),(x-w,y+46,x+w,y+84)]
for i,a in enumerate(C):
    for b in C[i+1:]:
        for p in boxes(a[0],a[2]):
            for q in boxes(b[0],b[2]):
                if p[0]<q[2] and q[0]<p[2] and p[1]<q[3] and q[1]<p[3]: print('touch',a[0],b[0])
for n,g,s,ic,st,l in C:
    x,y=at(s); o.append(f'<div class="c" style="left:{x:.1f}px;top:{y:.1f}px">{badge(ic,TINT[g],st,84)}<b class="{st}">{n}</b></div>')
def block(g):
    a,b=HEAD[g]; r=f'<h3 style="color:{TINT[g]}">{a}'+(f' <i>{b}</i>' if b else '')+'</h3>'
    for n,k,s,ic,st,l in C:
        if k==g: r+=f'<div class="r">{badge(ic,TINT[g],st,58)}<div><b>{n}</b>{"" if st==IN else "<em>"+("designed" if st==PLAN else "an idea")+"</em>"}<p>{l}</p></div></div>'
    return r
cols=[['E'],['S','ES','C'],['M','EM','SM']]; clip=f'{M[0]},{M[1]} {S[0]},{S[1]} {E[0]},{E[1]}'
rings=''.join(f'<circle cx="{p[0]}" cy="{p[1]}" r="{side*WIDE[k]}" fill="{c}" fill-opacity=".10" stroke="{c}" stroke-opacity=".95" stroke-width="4"/>' for k,p,c in (('E',E,'#8fd07a'),('S',S,'#f3c462'),('M',M,'#b9cdf2')))
top=Y0+hgt
f=lambda fam,pkg,w: "@font-face{font-family:'%s';font-weight:%d;src:url(data:font/woff2;base64,%s)}"%(fam,w,base64.b64encode(open(HERE+'%s-latin-%d-normal.woff2'%(pkg,w),'rb').read()).decode())
fonts=f('OS','open-sans',400)+f('OS','open-sans',700)+f('AL','alegreya',700)
doc=f'''<!doctype html><meta charset=utf-8><style>
{fonts}
*{{box-sizing:border-box;margin:0}} body{{width:{W}px;background:#0d1d1d;color:#f4ecd8;font-family:OS,sans-serif;position:relative}}
h1{{font:700 72px AL,serif;text-align:center;padding-top:40px;color:#f0d9a0}}
.sub{{text-align:center;font-size:27px;color:#b9c2b4;margin-top:8px}}
.date{{text-align:center;font-size:25px;font-weight:700;color:#f0d9a0;margin-top:6px}}
.stage{{position:absolute;left:0;top:0;width:{W}px;height:{top+150}px}}
.stage img{{position:absolute;left:{X0-side*6/2036:.1f}px;top:{Y0}px;width:{img:.1f}px;filter:brightness(.82) saturate(.95);clip-path:polygon(50% 0,99.7% 88.5%,.3% 88.5%)}}
.stage>svg{{position:absolute;left:0;top:0}}
.c{{position:absolute;width:0;height:0}} .c .b{{position:absolute;left:-42px;top:-42px}}
.c b{{position:absolute;top:47px;left:0;transform:translateX(-50%);white-space:nowrap;font-size:27px;font-weight:700;padding:1px 12px 3px;border-radius:9px;background:rgba(9,20,20,.82)}}
.b{{display:inline-block;border-radius:50%;border:5px solid;background:#0c1a1a;flex:none;position:relative;box-shadow:0 0 0 3px rgba(5,12,12,.7)}}
.b svg{{position:absolute;left:14%;top:14%;width:72%;height:72%}} .b.plan{{border-width:2px}} .b.idea{{border-width:3px;border-style:dashed}}
.corner{{position:absolute;text-align:center;width:360px;font-size:27px;color:#d5d9c8}} .corner b{{display:block;font:700 54px AL,serif}}
.key{{position:absolute;left:0;width:{W}px;top:{top+150}px;display:flex;justify-content:center;gap:56px;font-size:26px;color:#d5d9c8}} .key span.k{{display:flex;align-items:center;gap:14px}}
.list{{position:absolute;top:{top+225}px;left:60px;right:60px;display:grid;grid-template-columns:1fr 1fr 1fr;gap:0 44px}}
h3{{font:700 40px AL,serif;border-bottom:1px solid #41544c;padding:14px 0 8px;margin-bottom:14px}} h3 i{{font:400 25px OS,sans-serif;color:#b9c2b4;margin-left:8px}}
.r{{display:flex;gap:16px;margin-bottom:16px;min-height:74px}} .r b{{font-size:27px}} .r em{{font-style:normal;font-size:21px;color:#a9b3a5;margin-left:12px}} .r p{{font-size:23px;line-height:1.28;color:#d5d9c8;text-wrap:balance}}
.foot{{position:absolute;left:0;width:{W}px;text-align:center;font-size:19px;color:#8b978b}}
</style><h1>Where every class stands</h1><p class=sub>The three circles are the three ways. Where they overlap, a class belongs to both.</p><p class=date>As of {DATE}</p>
<div class=stage><img src="data:image/jpeg;base64,{bg}"><svg width="{W}" height="{top+10}"><clipPath id=t><polygon points="{clip}"/></clipPath><g clip-path="url(#t)">{rings}</g></svg>
<div class=corner style="left:{M[0]+95:.0f}px;top:{M[1]+20:.0f}px;text-align:left"><b style="color:#b9cdf2">Moon</b>scholars</div>
<div class=corner style="left:{E[0]-150:.0f}px;top:{top+34:.0f}px"><b style="color:#8fd07a">Earth</b>fighting</div>
<div class=corner style="left:{S[0]-210:.0f}px;top:{top+34:.0f}px"><b style="color:#f3c462">Sun</b>healing</div>
{''.join(o)}</div>
<div class=key><span class=k>{badge('','#f4ecd8',IN,40)}in the game</span><span class=k>{badge('','#f4ecd8',PLAN,40)}designed, not built</span><span class=k>{badge('','#f4ecd8',IDEA,40)}only an idea, place is a guess</span></div>
<div class=list>{''.join('<div>'+''.join(block(g) for g in c)+'</div>' for c in cols)}</div>
<p class=foot id=foot>Icons from game-icons.net (CC BY 3.0), except the kettle, the ember and the ring of fire, which are ours. Background made with an image model.</p>
<script>document.fonts.ready.then(()=>{{const l=document.querySelector('.list').getBoundingClientRect();foot.style.top=(l.bottom+24)+'px';document.body.style.height=(l.bottom+80)+'px'}})</script>'''
with tempfile.TemporaryDirectory() as tmp:
    open(tmp+'/map.html','w',encoding='utf-8').write(doc)
    open(tmp+'/shot.js','w').write("""const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();
const p=await b.newPage({viewport:{width:1800,height:1000},deviceScaleFactor:2});await p.goto('file://'+__dirname+'/map.html');
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:__dirname+'/map.png',fullPage:true});await b.close()})()""")
    subprocess.run(['node',tmp+'/shot.js'],check=True); subprocess.run(['convert',tmp+'/map.png','-quality','90',OUT],check=True)
print('Drawn',OUT)
