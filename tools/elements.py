#!/usr/bin/env python3
"""Six elements laid over Earth, Sun and Moon. Who beats whom is decided, the rest is proposed, nothing is built. The page is docs/elements.md.

    python3 tools/elements.py wheel      who beats whom, and by how much
    python3 tools/elements.py who        where the classes and lessons land on it
    python3 tools/elements.py blows      how many blows something takes
    python3 tools/elements.py harmony    where the three pairs lie
    python3 tools/elements.py seams      what it would do if blue light showed weak spots
    python3 tools/elements.py looks      which creatures would have one, by their colour (needs git and origin/main)
    python3 tools/elements.py picture    the sketch, as SVG
"""
import json, math, subprocess, sys

# Clockwise from the top, as on a clock: twelve, two, four, six, eight, ten. Shares of Earth, Sun and Moon.
WHEEL = [('Frost', (0, 0, 1)), ('Wind', (0, .5, .5)), ('Flame', (0, 1, 0)), ('Root', (.5, .5, 0)), ('Stone', (1, 0, 0)), ('Water', (.5, 0, .5))]
ACROSS, ALIKE = 1.25, .8        # what a blow does to what it beats, and to its own kind
# Who beats whom. Water and roots break stone, and neither wind nor frost does: that much is the creator's (28 December). The rest is what everybody
# would nod at. It's the only way for each to beat two and mind two without any pair hurting each other.
BEATS = {'Frost': {'Water': 'freezes', 'Root': 'kills'}, 'Wind': {'Water': 'dries', 'Frost': 'sweeps away'}, 'Flame': {'Frost': 'melts', 'Root': 'burns'},
         'Root': {'Stone': 'breaks', 'Wind': 'holds off'}, 'Stone': {'Flame': 'smothers', 'Wind': 'stops'}, 'Water': {'Stone': 'wears down', 'Flame': 'puts out'}}
CORNERS = [(-math.sqrt(3)/2, -.5), (math.sqrt(3)/2, -.5), (0, 1)]    # Earth, Sun, Moon
NAMES = [n for n, _ in WHEEL]

def mix(place):
    """How much of each element somebody has who stands here: shared between the two it lies between, all of it at the edge, none in the middle."""
    x, y = [sum(p*c[i] for p, c in zip(place, CORNERS)) for i in (0, 1)]
    out = max(0, 1-3*min(place)); turn = math.degrees(math.atan2(x, y)) % 360/60
    if out < 1e-6: return {}
    low = int(turn+1e-9); part = turn-low
    return {n: w for n, w in ((NAMES[low % 6], out*(1-part)), (NAMES[(low+1) % 6], out*part)) if w > .005}

def beats(a, b): return b in BEATS[a]

def one(a, b): return ALIKE if a == b else ACROSS if beats(a, b) else 1

def does(blow, foe):
    """What a blow is worth, or a bite. Both are mixes. Nothing on either side is 1."""
    return 1+sum(v*w*(one(a, b)-1) for a, v in blow.items() for b, w in foe.items())

def show_wheel():
    print('A blow of the one on the left against one of the others'); print(' '*8+''.join(f'{n:>7}' for n in NAMES))
    for a in NAMES: print(f'  {a:6}'+''.join(f'{one(a, b):7.2f}' for b in NAMES)+'   beats '+' and '.join(b for b in NAMES if beats(a, b))+', minds '+' and '.join(b for b in NAMES if beats(b, a)))
    print('  '+' '.join(f"{a} "+' and '.join(f'{how} {b}' for b, how in BEATS[a].items())+'.' for a in NAMES))
    print('  Leave each other alone: '+', '.join(f'{a} and {b}' for i, a in enumerate(NAMES) for b in NAMES[i+1:] if not beats(a, b) and not beats(b, a)))
    for few in (('Flame',), ('Flame', 'Water'), ('Flame', 'Water', 'Stone')): print(f"  With {', '.join(few)} there's something against "+', '.join(n for n in NAMES if any(beats(f, n) for f in few)))

CLASSES = {'Mauler': (.91, .05, .04), 'Fencer, Strider': (.8, .05, .15), 'Anchor': (.73, .17, .10), 'Paladin': (.65, .35, 0), 'Wayfarer': (.49, .49, .02), 'Ranger': (.42, .34, .24),
           'Viper': (.5, .05, .45), 'Warden': (.5, .1, .4), 'Lifecaller': (.05, .91, .04), 'Beacon': (.04, .80, .16), 'Conduit': (0, .5, .5), 'Scholar': (.05, .05, .9), 'Traveller': (1/3, 1/3, 1/3)}

def show_who():
    print('What somebody far along is made of, and what a bite of each element does to them')
    print(' '*46+''.join(f'{n:>7}' for n in NAMES))
    for name, place in CLASSES.items():
        has = mix(place); print(f"  {name:16}{', '.join(f'{n} {w:.0%}' for n, w in sorted(has.items(), key=lambda x: -x[1])) or 'nothing':28}"+''.join(f'{does({n: 1}, has):7.2f}' for n in NAMES))

def show_harmony():
    """Where a pair lies when its two are put together."""
    place = dict(WHEEL)
    for name, a, b in (('Flourish', 'Water', 'Root'), ('Kindle', 'Wind', 'Flame'), ('Fortify', 'Frost', 'Stone')):
        print(f"  {name:9}{a+' and '+b:16}"+'  '.join(f'{side} {(x+y)/2:.2f}' for side, x, y in zip(('Earth', 'Sun', 'Moon'), place[a], place[b])))
    import classes
    def mended(way, cold, minutes=15, dt=.1):
        """Health mended in a quarter of an hour, somebody hurt for half of each minute, after so many seconds of cold. The mean of beginning at any point of the minute."""
        return sum(once(way, cold, late, minutes, dt) for late in range(0, 60, 5))/12
    def once(way, cold, late, minutes, dt):
        pool, back, speed, price = way; spirit, quiet, out = pool, 0, 0
        for i in range(int(minutes*60/dt)):
            t = i*dt
            if (t+late) % 60 < 30 and spirit >= price*speed*dt: out += speed*dt; spirit -= price*speed*dt; quiet = 3
            else: quiet -= dt
            if quiet <= 0: spirit = min(pool, spirit+(.2 if t < cold else back)*dt)
        return out
    def swings(full, back, seconds, fight, rest, dt=.05):
        """Swings in this time, in fights this long with this much between them."""
        balance, wait, done = full, 0, 0
        for i in range(int(seconds/dt)):
            balance = min(full, balance+back*dt); wait -= dt
            if i*dt % (fight+rest) < fight and wait <= 0 and balance >= 31: balance -= 31; wait = .85; done += 1
        return done
    print('A healer: for 15 seconds whatever they touch goes on mending by itself. One, two, three hurt, touched two seconds apart, against what the cold costs, in Health')
    for n in (500, 1000, 2000):
        for name, way, part in (('pure', classes.way(False, n), 1), ('half and half', classes.mixed(n, .5, 'Earth', True), .5)):
            pool, back, speed, price = way; plain = mended(way, 0)
            print(f'  {n:5} {name:14}'+' / '.join(f'{sum(speed*part*(15-2*i) for i in range(m)):3.0f}' for m in (1, 2, 3))+'   cold for '+', '.join(f'{t} s {plain-mended(way, t):.0f}' for t in (45, 60, 90, 120))+f'   a full pool lasts {pool/price/speed:.0f} s')
    print('A Fighter: blows half as heavy again for 15 seconds, against what a quarter less Balance costs, in blows, by fights of 12, 30 and 60 seconds with rests between')
    for n in (500, 1000, 2000):
        for name, share, part in (('pure', 1, .5), ('half and half', .5, .25)):
            k = n*share/6; back = 12+classes.mellow(.12, 14, k); full = 100+classes.mellow(2, 300, k); twice = 1+classes.mellow(.012, .9, k)
            print(f'  {n:5} {name:14}{swings(full, back, 15, 15, 0)*part*twice:3.0f} more   '+', '.join(f'{t} s '+'/'.join(f'{(swings(full, back, t, f, r)-swings(full, back*.75, t, f, r))*twice:.0f}' for f, r in ((12, 12), (30, 30), (60, 20))) for t in (60, 120)))

def show_blows():
    print('Whole blows until it falls: plain, with what beats it, with its own kind')
    for hits in (4, 6, 10, 12, 30, 100): print(f'  {hits:4}'+''.join(f'{math.ceil(hits/x-1e-9):6}' for x in (1, ACROSS, ALIKE)))

def show_seams():
    """A Fighter who trains evenly in eight skills, one of them Aim and one Force. The landing of training.gd (hand, wide) and teachers.json on main 0.90."""
    print('Blue light shows the weak spots: one miss in six lands after all, and never more than one blow in ten more')
    for n, name, lesson in ((20, 'moss bristleback', 7), (20, 'horned beetle', 8), (20, 'midnight beetle', 12), (60, 'midnight beetle', 12), (20, 'gloam hound', 13.5), (60, 'gloam hound', 13.5), (150, 'gloam hound', 13.5), (60, 'something of 25', 25)):
        k = n/8; hand = 4.2*math.log(1+(4.6+8+2*k+k)/2); gap = max(0, lesson-hand)
        lands = (1-.08/(1+.1*k))*(1-.85*gap**2/(gap**2+36)); more = (1-(1-lands)*5/6)/lands-1
        print(f'  {n:4} ranks, {name:16} {1-lands:4.0%} miss, {more:4.0%} more land, with the limit {min(.1, more):4.0%}')

# By how they look today. Everything that isn't here is plain, but for the thing in the Blackspruce, which lies off the chart.
LOOKS = {
    'Flame': 'rust_bristleback red_boar red_toad red_newt rust_beetle crested_strider redjaw_forager redjaw_worker redjaw_scout redjaw_warrior redjaw_maw redjaw_guard redjaw_broodling redjaw_warden redjaw_queen', 'Frost': 'white_hare white_stoat white_strider white_wolf hoary_gulon hoary_marmot',
    'Root': 'moss_bristleback horned_beetle',
    'Water': 'blue_crab midnight_beetle gloam_hound black_fox', 'Wind': 'marsh_wisp blue_wisp far_wisp pale_bristleback', 'Stone': 'mossback lichen_mossback elder_mossback ash_hound black_bristleback'}

def show_looks():
    read = lambda f: json.loads(subprocess.check_output(['git', 'show', f'origin/main:game/data/{f}.json']))
    names = read('names')['creatures']; every = [v for c in read('creatures')['creatures'].values() for v in c['variants']]; count = 0
    for kind, ids in LOOKS.items():
        ids = ids.split(); lost = [i for i in ids if i not in every]; count += len(ids)
        print(f"  {kind:6}{len(ids):3}  "+', '.join(names.get(i, i) for i in ids)+(f'   NOT IN THE GAME: {lost}' if lost else ''))
    print(f'  {count} of {len(every)} have one')

INK, SOFT = '#2c241c', '#5c5044'
TINTS = {'Frost': '#a9c7e8', 'Wind': '#cfc3d3', 'Flame': '#d9822b', 'Root': '#98a03a', 'Stone': '#8b8d80', 'Water': '#3b7fa6'}
LINES = {'Frost': '#6aa0d8', 'Wind': '#a987b3', 'Flame': '#d0661a', 'Root': '#7f8a1f', 'Stone': '#6b6c62', 'Water': '#1f6690'}     # the same, dark enough for an arrow
MARKS = {   # simple signs, about 60 across
    'Frost': '<g stroke-width="5">'+''.join(f'<g transform="rotate({a})"><path d="M0 0V-30M0 -18L-8 -26M0 -18L8 -26"/></g>' for a in range(0, 360, 60))+'</g>',
    'Wind': '<path stroke-width="5" d="M-30 -8H10a9 9 0 1 0 -9 -9M-30 4H22a10 10 0 1 1 -10 10M-24 16H-2"/>',
    'Flame': '<path stroke-width="5" d="M2 -32C6 -14 24 -8 20 12A20 20 0 0 1 -20 12C-20 0 -10 -4 -8 -16C-2 -12 0 -8 0 -2C6 -8 6 -20 2 -32Z"/>',
    'Root': '<path stroke-width="5" d="M0 -4V-30M0 -14C-14 -14 -18 -24 -18 -30C-6 -30 0 -24 0 -14M0 -14C14 -14 18 -24 18 -30C6 -30 0 -24 0 -14M0 -4C0 10 -8 14 -10 30M0 -4C0 10 8 14 10 30M0 4C-10 8 -20 10 -26 22M0 4C10 8 20 10 26 22"/>',
    'Stone': '<path stroke-width="5" d="M-30 18L-22 -12L-2 -26L20 -16L30 8L22 22H-24ZM-22 -12L-4 -2L20 -16M-4 -2L2 22"/>',
    'Water': '<path stroke-width="5" d="M-32 -6C-22 -20 -12 -20 -4 -6S14 8 32 -8M-32 12C-22 -2 -12 -2 -4 12S14 26 32 10"/>'}

def show_picture():
    S, C, R, T, B = 1400, (700, 610), 470, 250, 84       # the sheet, the middle, how far out the signs stand, the triangle's corners, a sign
    at = lambda turn, far: (C[0]+far*math.sin(math.radians(turn)), C[1]-far*math.cos(math.radians(turn)))
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}" width="{S}" height="{S}" font-family="Georgia, Liberation Serif, serif">', '<defs>']
    out += [f'<marker id="h{n}" viewBox="0 0 20 20" refX="13" refY="10" markerWidth="4.2" markerHeight="4.2" orient="auto"><path d="M1 1L19 10L1 19Z" fill="{LINES[n]}"/></marker>' for n in NAMES]
    corners = {'EARTH': (at(240, T), '#4f9440'), 'SUN': (at(120, T), '#cf9732'), 'MOON': (at(0, T), '#5f7fb8')}
    for k, ((x, y), tint) in corners.items():
        out.append(f'<radialGradient id="{k}" gradientUnits="userSpaceOnUse" cx="{x:.0f}" cy="{y:.0f}" r="{T*1.35:.0f}"><stop offset="0" stop-color="{tint}"/><stop offset="1" stop-color="{tint}" stop-opacity="0"/></radialGradient>')
    shape = ' '.join(f'{x:.0f},{y:.0f}' for (x, y), _ in corners.values())
    out += ['</defs>', f'<rect width="{S}" height="{S}" fill="#f6efdf"/>', f'<polygon points="{shape}" fill="#f8f1e0"/>', '<g opacity=".62">']
    out += [f'<polygon points="{shape}" fill="url(#{k})"/>' for k in corners]+['</g>']
    for a in NAMES:
        for b in BEATS[a]:
            i, j = NAMES.index(a), NAMES.index(b); (x, y), (u, v) = at(60*i, R), at(60*j, R); gap = min((i-j) % 6, (j-i) % 6)
            mx, my = (x+u)/2, (y+v)/2
            if gap == 1: bx, by = C[0]+(mx-C[0])*1.24, C[1]+(my-C[1])*1.24          # along the ring, bulging outwards
            elif gap == 2: bx, by = C[0]+(mx-C[0])*1.1, C[1]+(my-C[1])*1.1
            else: d = math.hypot(u-x, v-y); bx, by = mx-(v-y)/d*70, my+(u-x)/d*70      # through the middle, each a little to its own side
            cut = lambda px, py, far: (px+(bx-px)*far/math.hypot(bx-px, by-py), py+(by-py)*far/math.hypot(bx-px, by-py))
            (x, y), (u, v) = cut(x, y, B+8), cut(u, v, B+20)
            out.append(f'<path d="M{x:.0f} {y:.0f}Q{bx:.0f} {by:.0f} {u:.0f} {v:.0f}" fill="none" stroke="#f6efdf" stroke-width="16" stroke-opacity=".8"/><path d="M{x:.0f} {y:.0f}Q{bx:.0f} {by:.0f} {u:.0f} {v:.0f}" fill="none" stroke="{LINES[a]}" stroke-width="9" marker-end="url(#h{a})"/>')
    for name, x, y in (('MOON', C[0]+84, C[1]-T+46), ('EARTH', C[0]-T*.866+104, C[1]+T/2+36), ('SUN', C[0]+T*.866-104, C[1]+T/2+36)):
        out.append(f'<text x="{x:.0f}" y="{y:.0f}" text-anchor="middle" font-size="27" font-weight="bold" letter-spacing="3" fill="{INK}" stroke="#f6efdf" stroke-width="8" stroke-opacity=".8" paint-order="stroke">{name}</text>')
    for i, name in enumerate(NAMES):
        x, y = at(60*i, R)
        out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{B}" fill="{TINTS[name]}" stroke="{INK}" stroke-width="3"/><g transform="translate({x:.0f} {y-14:.0f}) scale(1.08)" fill="none" stroke="{INK}" stroke-linecap="round" stroke-linejoin="round">{MARKS[name]}</g>')
        out.append(f'<text x="{x:.0f}" y="{y+56:.0f}" text-anchor="middle" font-size="30" font-weight="bold" fill="{INK}">{name}</text>')
    for i, a in enumerate(('Water', 'Flame', 'Frost', 'Root', 'Stone', 'Wind')):
        x, y = (110, 740)[i % 2], S-142+(i//2)*48
        out.append(f'<circle cx="{x}" cy="{y-9}" r="11" fill="{LINES[a]}"/><text x="{x+26}" y="{y}" font-size="27" fill="{INK}">{a} '+' and '.join(f'{how} {b}' for b, how in BEATS[a].items())+'.</text>')
    out.append('</svg>'); print('\n'.join(out))

if __name__ == '__main__':
    tables = {'wheel': show_wheel, 'who': show_who, 'blows': show_blows, 'harmony': show_harmony, 'seams': show_seams, 'looks': show_looks, 'picture': show_picture}
    for name in sys.argv[1:] or [t for t in tables if t != 'picture']: tables[name](); print()
