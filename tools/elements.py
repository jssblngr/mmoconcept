#!/usr/bin/env python3
"""Six elements laid over Earth, Sun and Moon. Proposed, nothing is built. The page is docs/elements.md.

    python3 tools/elements.py wheel      who beats whom, and by how much
    python3 tools/elements.py who        where the classes and lessons land on it
    python3 tools/elements.py blows      how many blows something takes
    python3 tools/elements.py seams      what it would do if blue light showed weak spots
    python3 tools/elements.py looks      which creatures would have one, by their colour (needs git and origin/main)
    python3 tools/elements.py picture    the sketch, as SVG
"""
import json, math, subprocess, sys

# Clockwise from the top, as on a clock: twelve, two, four, six, eight, ten. Shares of Earth, Sun and Moon.
WHEEL = [('Frost', (0, 0, 1)), ('Wind', (0, .5, .5)), ('Flame', (0, 1, 0)), ('Root', (.5, .5, 0)), ('Stone', (1, 0, 0)), ('Tide', (.5, 0, .5))]
ACROSS, ALIKE = 1.25, .8        # what a blow does to what it beats, and to its own kind
CHASE = [('Flame', 'Frost'), ('Frost', 'Stone'), ('Stone', 'Flame')]    # one way: flame melts frost, frost splits stone, stone smothers flame
CORNERS = [(-math.sqrt(3)/2, -.5), (math.sqrt(3)/2, -.5), (0, 1)]    # Earth, Sun, Moon
NAMES = [n for n, _ in WHEEL]

def mix(place):
    """How much of each element somebody has who stands here: shared between the two it lies between, all of it at the edge, none in the middle."""
    x, y = [sum(p*c[i] for p, c in zip(place, CORNERS)) for i in (0, 1)]
    out = max(0, 1-3*min(place)); turn = math.degrees(math.atan2(x, y)) % 360/60
    if out < 1e-6: return {}
    low = int(turn+1e-9); part = turn-low
    return {n: w for n, w in ((NAMES[low % 6], out*(1-part)), (NAMES[(low+1) % 6], out*part)) if w > .005}

def beats(a, b): return (a, b) in CHASE or (NAMES.index(a)-NAMES.index(b)) % 6 == 3

def one(a, b): return ALIKE if a == b else ACROSS if beats(a, b) else 1

def does(blow, foe):
    """What a blow is worth, or a bite. Both are mixes. Nothing on either side is 1."""
    return 1+sum(v*w*(one(a, b)-1) for a, v in blow.items() for b, w in foe.items())

def show_wheel():
    print('A blow of the one on the left against one of the others'); print(' '*8+''.join(f'{n:>7}' for n in NAMES))
    for a in NAMES: print(f'  {a:6}'+''.join(f'{one(a, b):7.2f}' for b in NAMES)+'   beats '+' and '.join(b for b in NAMES if beats(a, b))+', minds '+' and '.join(b for b in NAMES if beats(b, a)))
    for few in (('Flame',), ('Flame', 'Stone')): print(f"  With {', '.join(few)} there's something against "+', '.join(n for n in NAMES if any(beats(f, n) for f in few)))

CLASSES = {'Mauler': (.91, .05, .04), 'Fencer, Strider': (.8, .05, .15), 'Anchor': (.73, .17, .10), 'Paladin': (.65, .35, 0), 'Wayfarer': (.49, .49, .02), 'Ranger': (.42, .34, .24),
           'Viper': (.5, .05, .45), 'Warden': (.5, .1, .4), 'Lifecaller': (.05, .91, .04), 'Beacon': (.04, .80, .16), 'Conduit': (0, .5, .5), 'Scholar': (.05, .05, .9), 'Traveller': (1/3, 1/3, 1/3)}

def show_who():
    print('What somebody far along is made of, and what a bite of each element does to them')
    print(' '*46+''.join(f'{n:>7}' for n in NAMES))
    for name, place in CLASSES.items():
        has = mix(place); print(f"  {name:16}{', '.join(f'{n} {w:.0%}' for n, w in sorted(has.items(), key=lambda x: -x[1])) or 'nothing':28}"+''.join(f'{does({n: 1}, has):7.2f}' for n in NAMES))

def show_blows():
    print('Whole blows until it falls: plain, with what beats it, with its own kind')
    for hits in (4, 6, 10, 12, 30, 100): print(f'  {hits:4}'+''.join(f'{math.ceil(hits/x-1e-9):6}' for x in (1, ACROSS, ALIKE)))

def show_seams():
    """A Fighter who trains evenly in eight skills, one of them Aim and one Force. The landing of training.gd (hand, wide) and teachers.json on main 0.90."""
    print('Blue light shows the weak spots: one miss in six lands after all, and never more than one blow in ten more')
    for n, name, lesson in ((20, 'lichen mossback', 14), (150, 'lichen mossback', 14), (60, 'Redjaw guard', 16), (150, "Queen's warden", 18), (400, 'the Queen', 24), (150, 'the Queen', 24), (60, 'elder mossback', 25), (400, 'elder mossback', 25)):
        k = n/8; hand = 4.2*math.log(1+(4.6+8+2*k+k)/2); gap = max(0, lesson-hand)
        lands = (1-.08/(1+.1*k))*(1-.85*gap**2/(gap**2+36)); more = (1-(1-lands)*5/6)/lands-1
        print(f'  {n:4} ranks, {name:16} {1-lands:4.0%} miss, {more:4.0%} more land, with the limit {min(.1, more):4.0%}')

# By how they look today. Everything that isn't here is plain, but for the thing in the Blackspruce, which lies off the chart.
LOOKS = {
    'Flame': 'rust_bristleback red_boar red_toad red_newt rust_beetle crested_strider', 'Frost': 'white_hare white_stoat white_strider white_wolf hoary_gulon hoary_marmot',
    'Root': 'moss_bristleback horned_beetle redjaw_forager redjaw_worker redjaw_scout redjaw_warrior redjaw_maw redjaw_guard redjaw_broodling redjaw_warden redjaw_queen',
    'Tide': 'blue_crab midnight_beetle gloam_hound black_fox', 'Wind': 'marsh_wisp blue_wisp far_wisp pale_bristleback', 'Stone': 'mossback lichen_mossback elder_mossback ash_hound black_bristleback'}

def show_looks():
    read = lambda f: json.loads(subprocess.check_output(['git', 'show', f'origin/main:game/data/{f}.json']))
    names = read('names')['creatures']; every = [v for c in read('creatures')['creatures'].values() for v in c['variants']]; count = 0
    for kind, ids in LOOKS.items():
        ids = ids.split(); lost = [i for i in ids if i not in every]; count += len(ids)
        print(f"  {kind:6}{len(ids):3}  "+', '.join(names.get(i, i) for i in ids)+(f'   NOT IN THE GAME: {lost}' if lost else ''))
    print(f'  {count} of {len(every)} have one')

INK, SOFT = '#2c241c', '#5c5044'
TINTS = {'Frost': '#a9c7e8', 'Wind': '#cfc3d3', 'Flame': '#d9822b', 'Root': '#98a03a', 'Stone': '#7c8a6b', 'Tide': '#2f7f86'}
MARKS = {   # simple signs, about 60 across
    'Frost': '<g stroke-width="5">'+''.join(f'<g transform="rotate({a})"><path d="M0 0V-30M0 -18L-8 -26M0 -18L8 -26"/></g>' for a in range(0, 360, 60))+'</g>',
    'Wind': '<path stroke-width="5" d="M-30 -8H10a9 9 0 1 0 -9 -9M-30 4H22a10 10 0 1 1 -10 10M-24 16H-2"/>',
    'Flame': '<path stroke-width="5" d="M2 -32C6 -14 24 -8 20 12A20 20 0 0 1 -20 12C-20 0 -10 -4 -8 -16C-2 -12 0 -8 0 -2C6 -8 6 -20 2 -32Z"/>',
    'Root': '<path stroke-width="5" d="M0 -4V-30M0 -14C-14 -14 -18 -24 -18 -30C-6 -30 0 -24 0 -14M0 -14C14 -14 18 -24 18 -30C6 -30 0 -24 0 -14M0 -4C0 10 -8 14 -10 30M0 -4C0 10 8 14 10 30M0 4C-10 8 -20 10 -26 22M0 4C10 8 20 10 26 22"/>',
    'Stone': '<path stroke-width="5" d="M-30 18L-22 -12L-2 -26L20 -16L30 8L22 22H-24ZM-22 -12L-4 -2L20 -16M-4 -2L2 22"/>',
    'Tide': '<path stroke-width="5" d="M-32 -6C-22 -20 -12 -20 -4 -6S14 8 32 -8M-32 12C-22 -2 -12 -2 -4 12S14 26 32 10"/>'}

def show_picture():
    S, C, R, T = 1400, (700, 670), 455, 335       # the sheet, the middle, how far out the signs stand, and the triangle's corners
    at = lambda turn, far: (C[0]+far*math.sin(math.radians(turn)), C[1]-far*math.cos(math.radians(turn)))
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}" width="{S}" height="{S}" font-family="Georgia, Liberation Serif, serif">', '<defs>',
           f'<marker id="head" viewBox="0 0 20 20" refX="14" refY="10" markerWidth="4.6" markerHeight="4.6" orient="auto"><path d="M1 1L19 10L1 19Z" fill="{INK}"/></marker>']
    corners = {'EARTH': (at(240, T), '#4f9440'), 'SUN': (at(120, T), '#cf9732'), 'MOON': (at(0, T), '#5f7fb8')}
    for k, ((x, y), tint) in corners.items():
        out.append(f'<radialGradient id="{k}" gradientUnits="userSpaceOnUse" cx="{x:.0f}" cy="{y:.0f}" r="{T*1.35:.0f}"><stop offset="0" stop-color="{tint}"/><stop offset="1" stop-color="{tint}" stop-opacity="0"/></radialGradient>')
    shape = ' '.join(f'{x:.0f},{y:.0f}' for (x, y), _ in corners.values())
    out += ['</defs>', f'<rect width="{S}" height="{S}" fill="#f6efdf"/>', f'<circle cx="{C[0]}" cy="{C[1]}" r="{R}" fill="none" stroke="#b9a98c" stroke-width="3"/>', f'<polygon points="{shape}" fill="#f8f1e0"/>']
    out += [f'<polygon points="{shape}" fill="url(#{k})"/>' for k in corners]
    for i in range(3):
        (x, y), (u, v) = at(60*i, R), at(60*i+180, R)
        out.append(f'<line x1="{x:.0f}" y1="{y:.0f}" x2="{u:.0f}" y2="{v:.0f}" stroke="{INK}" stroke-width="4" stroke-dasharray="1 12" stroke-linecap="round" opacity=".8"/>')
    for a, b in ((120, 0), (0, 240), (240, 120)):      # Sun to Moon, Moon to Earth, Earth to Sun
        (x, y), (u, v) = at(a, T), at(b, T); near, far = .09, .91
        out.append(f'<line x1="{x+(u-x)*near:.0f}" y1="{y+(v-y)*near:.0f}" x2="{x+(u-x)*far:.0f}" y2="{y+(v-y)*far:.0f}" stroke="{INK}" stroke-width="9" marker-end="url(#head)"/>')
    out.append(f'<circle cx="{C[0]}" cy="{C[1]}" r="15" fill="#f6efdf" stroke="{INK}" stroke-width="4"/>')
    for name, x, y in (('MOON', C[0]+112, C[1]-T+34), ('EARTH', C[0]-T*.866+92, C[1]+T/2+48), ('SUN', C[0]+T*.866-66, C[1]+T/2+48)):
        out.append(f'<text x="{x:.0f}" y="{y:.0f}" text-anchor="middle" font-size="32" font-weight="bold" letter-spacing="4" fill="{INK}">{name}</text>')
    for i, name in enumerate(NAMES):
        x, y = at(60*i, R); lift = -100 if i in (0, 1, 5) else 128
        out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="82" fill="{TINTS[name]}" stroke="#f6efdf" stroke-width="12"/><circle cx="{x:.0f}" cy="{y:.0f}" r="82" fill="none" stroke="{INK}" stroke-width="3"/>')
        out.append(f'<g transform="translate({x:.0f} {y:.0f}) scale(1.35)" fill="none" stroke="{INK}" stroke-linecap="round" stroke-linejoin="round">{MARKS[name]}</g>')
        out.append(f'<text x="{x:.0f}" y="{y+lift:.0f}" text-anchor="middle" font-size="40" font-weight="bold" fill="{INK}" stroke="#f6efdf" stroke-width="10" paint-order="stroke">{name}</text>')
    out += [f'<text x="{C[0]}" y="{S-72}" text-anchor="middle" font-size="31" font-style="italic" fill="{SOFT}">Flame melts Frost. Frost splits Stone. Stone smothers Flame.</text>',
            f'<text x="{C[0]}" y="{S-30}" text-anchor="middle" font-size="31" font-style="italic" fill="{SOFT}">What lies across hurts both ways.</text>', '</svg>']
    print('\n'.join(out))

if __name__ == '__main__':
    tables = {'wheel': show_wheel, 'who': show_who, 'blows': show_blows, 'seams': show_seams, 'looks': show_looks, 'picture': show_picture}
    for name in sys.argv[1:] or [t for t in tables if t != 'picture']: tables[name](); print()
