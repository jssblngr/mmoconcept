#!/usr/bin/env python3
"""The arithmetic behind "Trainers that pull" in docs/lore.md. Reads today's
rank effects from game/data/teachers.json. Nothing in the game uses it.

    python3 tools/classes.py            every table
    python3 tools/classes.py turn       a fighter who becomes a healer
    python3 tools/classes.py mix        half and half, and dabblers
    python3 tools/classes.py spirit     two ways with Spirit, today's and the proposal's
    python3 tools/classes.py arms       what weapons and armour ask for, and when somebody gets there
    python3 tools/classes.py places     where every lesson stands, and who pulls on what
    python3 tools/classes.py doors      when each trainer opens, in several lives
    python3 tools/classes.py moon       the blue light, and what a scholar learns by
    python3 tools/classes.py crafts     how long the crafts take, and who has room for how many
    python3 tools/classes.py notices    when somebody remarks on how you lean
    python3 tools/classes.py map        the picture of it, as SVG
    python3 tools/classes.py born       how the gap between the peoples closes (tools/peoples.json)

It assumes that ranks lie evenly in six fighting and five healing skills, and
that experience comes in as in docs/economy.md "Ranks over years of play", a
Fighter in a regular three. Playing well, walking, falling and gear are not in
it. Change the numbers at the top to try something else."""
import json, math, os, random, sys

FIGHTING, HEALING = 6, 5
PULL = 4/3          # old ranks forgotten for each one earned with the purest trainer
GLOW = .8           # an ember burns as bright as (healing share) ** GLOW
HOURS = [(2, 73), (10, 166), (25, 288), (50, 427), (130, 707), (260, 1002), (520, 1402), (780, 1688)]
HERE = os.path.dirname(os.path.abspath(__file__))
RANKS = json.load(open(os.path.join(HERE, '../game/data/teachers.json')))['ranks']
BORN = {k: v for k, v in json.load(open(os.path.join(HERE, 'peoples.json'))).items() if k != 'about'}

def paid(ranks, skills):
    """Experience in this many ranks spread over this many skills."""
    whole = int(ranks); each, more = divmod(whole, skills)
    return sum(20*x*(x+1) for x in [each+1]*more+[each]*(skills-more))+(ranks-whole)*40*(each+1)

def ranks(experience, skills):
    low, high = 0., 1e5
    for _ in range(60):
        mid = (low+high)/2
        if paid(mid, skills) <= experience: low = mid
        else: high = mid
    return low

def pace(at):
    """Experience an hour for somebody with this many ranks."""
    before = (0, 0)
    for hours, reached in HOURS:
        if at <= reached or hours == HOURS[-1][0]:
            return (paid(reached, FIGHTING)-paid(before[1], FIGHTING))/(hours-before[0])
        before = (hours, reached)

def turn(fighting, stops=(), step=.05):
    """Lessons with the purest healer: whole ranks, and what is forgotten pays
    for more, but only what it once cost. Returns the end and the stops."""
    f, h, kept, spent, earned = float(fighting), 0., 0., 0., 0.
    seen, stops, speed = [], list(stops), pace(fighting)
    while (f > 1e-6 or kept > 1) and earned < 5000:
        price = 40*(math.floor(h/HEALING)+1)*step
        h += step; spent += price; earned += step
        gone = min(f, step*PULL)
        kept += paid(f, FIGHTING)-paid(f-gone, FIGHTING); f -= gone
        cost = paid(h+step*PULL, HEALING)-paid(h, HEALING)
        if cost <= kept: h += step*PULL; kept -= cost
        else: h = ranks(paid(h, HEALING)+kept, HEALING); kept = 0
        while stops and spent/speed >= stops[0]: seen.append((stops.pop(0), f, h))
    return h, earned, spent/speed, seen

def mellow(step, limit, at): return limit*step*at/(limit+step*at) if at > 0 else 0

def fights(at, lean=1.):
    """(damage a second, how much it takes to fell them); lean 0..1 to the Earth."""
    k, r = at/FIGHTING, RANKS; grown = at/(100+at)
    breath = 12+mellow(r['Footwork']['balance_per_second'], r['Footwork']['balance_per_second_limit'], k)+lean*(3+4*grown)
    swings = min(1/.85, breath/(31-2*lean))
    hit = (1+mellow(r['Force']['extra_damage'], r['Force']['extra_damage_limit'], k))*(1-.08/(1+r['Aim']['accuracy']*k))
    health = 100+mellow(r['Endurance']['health'], r['Endurance']['health_limit'], k)
    return swings*hit, health/(1-mellow(r['Dodge']['evasion'], r['Dodge']['evasion_limit'], k))

def heals(at):
    r = RANKS['Mending']
    return 1+mellow(r['heal_others'], r['heal_others_limit'], at/HEALING)

def glow(healing, fighting): return (healing/(healing+fighting))**GLOW if healing else 0

def show_turn():
    print('A pure fighter who trains only with the purest healer')
    for n in (100, 300, 600, 1000):
        end, earned, hours, _ = turn(n)
        print(f'  {n:5d} ranks: {earned:4.0f} lessons, {hours:4.0f} h, ends as a healer of {end:.0f}')
    print('  on the way, from 1,000 (healing beside a healer of the same hours)')
    for hours, f, h in turn(1000, (10, 50, 100, 200))[3]:
        same = ranks(paid(1000, FIGHTING)+pace(1000)*hours, HEALING)
        print(f'  after {hours:3d} h: {f:5.0f} fighting, {h:5.0f} healing, heals {glow(h, f)*heals(h)/heals(same):4.0%}')

def show_mix():
    print('Beside specialists who have trained just as long')
    for n in (100, 300, 1000):
        all_ = paid(n, FIGHTING); f, h, pure = ranks(all_/2, FIGHTING), ranks(all_/2, HEALING), ranks(all_, HEALING)
        a, b = fights(f, f/(f+h)), fights(n)
        print(f'  half and half, {n:5d}: {f:.0f} and {h:.0f} ranks, heals {glow(h, f)*heals(h)/heals(pure):.0%}'
              f' ({heals(h)/heals(pure):.0%} without the glow), damage {a[0]/b[0]:.0%}, stands {a[1]/b[1]:.0%}')
    for hours in (2, 10, 25, 50):
        more = pace(1000)*hours; h, pure = ranks(more, HEALING), ranks(paid(1000, FIGHTING)+more, HEALING)
        print(f'  fighter of 1,000 after {hours:2d} h with a halfway trainer: +{h:.0f} healing ranks, heals {glow(h, 1000)*heals(h)/heals(pure):.0%}')

def lean(step, limit, at): return limit*step*at/(limit+step*at)     # also below nothing

def born(people, skill, trained, step, limit):
    """What a skill gives somebody of a people who has trained it this far."""
    return lean(RANKS[skill][step], RANKS[skill][limit], trained+BORN[people].get(skill, 0))

def show_born():
    r = RANKS
    print('How the gap closes, ranks spread evenly over six fighting skills. Fights are in tools/peoples.gd.')
    print('  Health           '+''.join(f'{p:>10}' for p in BORN))
    for n in (0, 20, 50, 100, 300, 1000, 2000):
        print(f'  {n:5d} trained    '+''.join(f"{100+born(p, 'Endurance', n/FIGHTING, 'health', 'health_limit'):10.0f}" for p in BORN))
    print('  Balance')
    for n in (0, 50, 300, 1000):
        print(f'  {n:5d} trained    '+''.join(f"{100+born(p, 'Poise', n/FIGHTING, 'balance', 'balance_limit'):10.0f}" for p in BORN))
    print('  Damage of a hundred swings at something easy')
    for n in (0, 50, 300, 1000):
        print(f'  {n:5d} trained    '+''.join(f"{100*(1-.08/(1+r['Aim']['accuracy']*(n/FIGHTING+BORN[p].get('Aim', 0))))*(1+born(p, 'Force', n/FIGHTING, 'extra_damage', 'extra_damage_limit')):10.0f}" for p in BORN))
    print('  Spirit, ranks spread over five healing skills')
    for n in (0, 50, 300, 1000):
        print(f'  {n:5d} trained    '+''.join(f"{100+born(p, 'Spirit', n/HEALING, 'spirit', 'spirit_limit'):10.0f}" for p in BORN))
    print('  What a birth is worth for good: the ranks that help a fighter, against 1,000 ranks')
    useful = ('Endurance', 'Poise', 'Footwork', 'Aim', 'Dodge', 'Force', 'Renewal')
    for p in BORN:
        n = sum(BORN[p].get(k, 0) for k in useful)
        print(f'    {p:9} {n:+3d} ranks, about {paid(1000+n, FIGHTING)/pace(1000)-paid(1000, FIGHTING)/pace(1000):+4.0f} h of the {HOURS[5][0]} it takes')

# The proposal of docs/classes.md, part B.
BACK, KINDLING, QUIET = .8, {'Flow': 6, 'Mending': .4, 'Solace': .2}, 3
SIT = (.05, .2)            # what sitting still adds a second: the first rank .04, the limit a quarter of BACK. The creator's cap to begin with (28 December)
GIVE, GIVE_COST = 5, 1.5  # Health a second out of your own, and what it costs you
COLD, AGAINST = 10, (.5, 7)  # minutes a Moon art keeps Spirit away, and what lessons take off

def way(today, total):
    """Pool, return, Health a second, Spirit for each of a healer with this many ranks."""
    core = ({'Endurance': 1, 'Spirit': 1, 'Flow': 1, 'Mending': 1, 'Solace': .7, 'Stewardship': 1, 'Wellspring': .8} if today else
            {'Kindling': 1.5, 'Endurance': 1, 'Mending': 1.1, 'Solace': .4, 'Stewardship': .7})
    if total <= 4: core = {'Spirit': 1, 'Mending': 1} if today else {'Kindling': 1}
    left = max(0, total-min(7, total//5)-(10 if total >= 100 else 0)); at = {}
    for skill, weight in core.items():
        n = left*weight/sum(core.values())
        parts = {'Kindling': KINDLING, 'Stewardship': RANKS['Stewardship'], 'Wellspring': RANKS['Wellspring']}.get(skill, {skill: 1})
        for part, share in parts.items(): at[part] = at.get(part, 0)+share*n
    pool = 100+mellow(3.5, 900, at.get('Spirit', 0))
    if today: return pool, 4+mellow(.1, 14, at.get('Flow', 0)), 5*(1+mellow(.012, 2.5, at.get('Mending', 0))), 1.2
    speed = 2+mellow(.184, 12.3, at.get('Mending', 0))
    return pool, BACK+mellow(.1, 14, at.get('Flow', 0)), speed, max(1.2, 6/speed)

def show_spirit():
    print('A healer: the pool, seconds until it is full again, Health mended a second, with one full pool, and in a fight of a minute')
    for n in (0, 4, 10, 20, 60, 150, 400, 1000):
        row = []
        for today in (True, False):
            pool, back, speed, price = way(today, n)
            done = pour(pool, back, speed, price, 60)
            row.append(f'{pool:4.0f}, {pool/back:4.0f} s, {speed:4.1f}, {pool/price:4.0f}, {done:4.0f}')
        print(f'  {n:5d} ranks   today {row[0]}   proposed {row[1]}')
    health = 100
    print(f'  Out of your own Health: a newcomer who stops at 40 gives {(health-40)/GIVE_COST:.0f} in {(health-40)/GIVE_COST/GIVE:.0f} s')
    print('The Moon\'s way: ranks in the pool and in sitting still, seconds until full walking about and sitting')
    for pool, sit in ((0, 0), (10, 3), (50, 15), (150, 50), (400, 130)):
        size = 100+mellow(3.5, 900, pool)
        print(f'  {pool:3d} and {sit:3d}   pool {size:4.0f}   {size/BACK:5.0f} s and {size/(BACK+mellow(*SIT, sit)):4.0f} s')
    print('A mix, beside a pure healer who trained just as long: mended in ten seconds, in a minute, in three')
    for side in ('Moon', 'Earth'):
        for wastes in (False, True):
            for n in (300, 1000):
                whole = [pour(*mixed(n, 1, side, wastes), s) for s in (10, 60, 180)]; row = []
                for sun in (.9, .75, .5, .25):
                    row.append(f'{sun:.0%} Sun '+' '.join(f'{pour(*mixed(n, sun, side, wastes), s)/w:4.0%}' for s, w in zip((10, 60, 180), whole)))
                print(f"  with the {side:5} {'a dim ember wastes Spirit' if wastes else 'a dim ember is only slow '} {n:5d} ranks   "+'   '.join(row))
    whole = [pour(*mixed(1000, 1, 'Moon', True), s) for s in (10, 60, 180)]
    pool, back, speed, price = mixed(1000, .5, 'Moon', True)
    print('  half Sun, half Moon, 1,000 ranks, just after a Moon art: '+' '.join(f'{pour(pool, BACK, speed, price, s)/w:4.0%}' for s, w in zip((10, 60, 180), whole)))
    print('A pure healer just after a Moon art, beside themselves before it, half of every minute somebody hurt')
    for n in (20, 60, 150, 400, 1000):
        pool, back, speed, price = way(False, n); row = []
        for minutes in (1, 2, 5, 10):
            def poured(rate):
                spirit, done = pool, 0.
                for second in range(minutes*60):
                    if second % 60 < 30: use = min(spirit, speed*price); spirit -= use; done += use/price
                    elif second % 60 >= 33: spirit = min(pool, spirit+rate)
                return done
            row.append(f'after {minutes} min {poured(BACK)/poured(back):4.0%}')
        print(f'  {n:5d} ranks   '+', '.join(row))
    print('How long the cold lasts, with lessons against it: '+', '.join(f'{n} lessons {COLD-mellow(*AGAINST, n):.1f} min' for n in (0, 1, 5, 15, 50, 200)))
    print(f'A fighter of 1,000 with seven lessons in Kindling: Spirit returns {BACK+mellow(.6, 14, 7):.1f} a second, but the ember burns at {glow(7, 1000):.0%}')

def mixed(total, sun, side, wastes):
    """Pool, return, Health a second, Spirit for each of somebody who gave this part of their hours to the Sun."""
    hours = paid(total, HEALING); a = ranks(hours*sun, HEALING); b = ranks(hours*(1-sun), HEALING if side == 'Moon' else FIGHTING)
    bright = (a/(a+b))**GLOW; core = {'Kindling': 1.5, 'Endurance': 1, 'Mending': 1.1, 'Solace': .4, 'Stewardship': .7}; at = {}
    for skill, weight in core.items():
        for part, share in {'Kindling': KINDLING, 'Stewardship': RANKS['Stewardship']}.get(skill, {skill: 1}).items():
            at[part] = at.get(part, 0)+share*a*weight/sum(core.values())
    speed = 2+mellow(.184, 12.3, at['Mending'])
    return (100+mellow(3.5, 900, at['Spirit']+(.6*b if side == 'Moon' else 0)), BACK+mellow(.1, 14, at['Flow']),
            speed*bright, max(1.2, 6/speed)/(bright if wastes else 1))

def pour(pool, back, speed, price, seconds):
    """Health mended by somebody who mends until empty and goes on once a third is back."""
    spirit, done, quiet, on = pool, 0., 0., True
    for _ in range(seconds*10):
        if on and spirit >= speed*price*.1: spirit -= speed*price*.1; done += speed*.1; quiet = QUIET
        else:
            on = spirit > pool/3; quiet = max(0, quiet-.1)
            if quiet == 0: spirit = min(pool, spirit+back*.1)
    return done

# docs/arms.md. One skill for each thing, with what Fitness, Vanguard, blends and birth add to it.
NEEDS = [('longsword', 'Force', 5), ("woodcutter's axe", 'Force', 8), ('yew longbow', 'Force', 25), ('battle axe, maul', 'Force', 40),
         ('shortbow', 'Aim', 3), ('rapier', 'Aim', 25), ('shield', 'Poise', 12), ('ash pike', 'Poise', 25),
         ('gambeson', 'Poise', 1), ('hide, chitin', 'Poise', 15), ('hauberk', 'Poise', 40), ('plate', 'Poise', 70)]
BUILDS = {'even fighter': {'Endurance': 1, 'Poise': 1, 'Footwork': 1, 'Dodge': 1, 'Aim': .5, 'Force': 1, 'Vanguard': 1, 'Tidewalking': .7},
          'striker': {'Endurance': .6, 'Poise': .3, 'Footwork': 1.4, 'Dodge': .2, 'Aim': 1, 'Force': 2, 'Vanguard': 1},
          'guard': {'Endurance': 2, 'Poise': 1.2, 'Footwork': .8, 'Dodge': 1.6, 'Force': .3, 'Vanguard': 1, 'Tidewalking': .5},
          'healer': {'Endurance': 1, 'Kindling': 1.5, 'Mending': 1.1, 'Solace': .4, 'Stewardship': .7},
          'wayfarer': {'Endurance': 1.8, 'Kindling': 1.2, 'Solace': 1.6, 'Mending': .2, 'Tidewalking': 1.8}}

def measure(build, total, what, people=None):
    core = dict(BUILDS[build])
    if total < 150: core.pop('Tidewalking', 0)
    if total < 30: core.pop('Vanguard', 0)
    fit = min(7, total/4); left = total-fit; at = {}
    for skill, weight in core.items():
        n = left*weight/sum(core.values())
        for part, share in RANKS.get(skill, {}).items() if skill in ('Tidewalking', 'Stewardship') else [(skill, 1)]: at[part] = at.get(part, 0)+share*n
    each = (fit+1.05*at.get('Vanguard', 0))/6
    return at.get(what, 0)+each+(BORN[people].get(what, 0) if people else 0)

def reached(build, what, need, people=None):
    if measure(build, 0, what, people) >= need: return 0
    for n in range(1, 4001):
        if measure(build, n, what, people) >= need: return n
    return None

def hours(n):
    if n is None: return 'never'
    spent = 0; before = 0
    for h, r in HOURS:
        if n <= r: return f'{before+(h-before)*(paid(n, FIGHTING)-paid(spent, FIGHTING))/(paid(r, FIGHTING)-paid(spent, FIGHTING)):.0f} h'
        spent, before = r, h
    return f'over {HOURS[-1][0]} h'

def show_arms():
    print('Ranks in all until it sits right (and until it can be taken up at all, at half of that), hours of play in a regular three for the even fighter')
    print(f"  {'':18}{'asks for':>10}"+''.join(f'{b:>14}' for b in BUILDS)+f"{'hours':>8}   even fighters: "+', '.join(BORN))
    for name, what, need in NEEDS:
        row = [(reached(b, what, need), reached(b, what, need/2)) for b in BUILDS]
        cell = lambda n: 'never' if n is None else str(n)
        print(f"  {name:18}{what+' '+str(need):>10}"+''.join(f'{cell(n)+" ("+cell(h)+")":>14}' for n, h in row)+f"{hours(row[0][0]):>8}   "
              +', '.join(cell(reached('even fighter', what, need, p)) for p in BORN))
    print('After 1,000 ranks, Force, Aim and Poise: '+', '.join(f"{b} {'/'.join(str(round(measure(b, 1000, w))) for w in ('Force', 'Aim', 'Poise'))}" for b in BUILDS))

# docs/classes.md, part C. Where a lesson stands: its share of Earth, Sun and Moon. Thirds are the middle.
MIDDLE = (1/3, 1/3, 1/3)
PLACES = {
    'Fitness': ('Bram', MIDDLE), 'Renewal': ('Bram', MIDDLE), 'Endurance': ('Orla, Ena', MIDDLE), 'Pathfinding': ('Wick', MIDDLE),
    'Force': ('Orla', (1, 0, 0)), 'Vanguard': ('Orla', (1, 0, 0)), 'Aim': ('Orla', (.8, .1, .1)),
    'Poise': ('Kest', (.7, .15, .15)), 'Footwork': ('Kest', (.7, .15, .15)), 'Dodge': ('Kest', (.7, .15, .15)),
    'Challenge': ('Hale', (.6, .35, .05)), 'Fury': ('Brunna', (1, 0, 0)),
    'Draw': ('Linnet', (.42, .34, .24)), 'Answer': ('Moth', (.8, .05, .15)), 'Flank': ('Moth', (.8, .05, .15)),
    'Throwing': ('Posy', (.45, .2, .35)), 'Venom': ('Nettie', (.5, .05, .45)), 'Houndlore': ('Grell', (.5, .1, .4)),
    'Keeping watch': ('Mab', (.5, .5, 0)), 'Tending': ('Mab', (.5, .5, 0)), 'Amber': ('Osric', (.65, .35, 0)),
    'Kindling': ('Ena', (0, 1, 0)), 'Mending': ('Tovin', (0, 1, 0)), 'Solace': ('Tovin', (0, 1, 0)), 'Stewardship': ('Tovin', (0, 1, 0)),
    'Reach': ('Maud', (.3, .65, .05)), 'Surge': ('Maud', (.3, .65, .05)), 'Raising': ('Hesk', (0, 1, 0)), 'Circle': ('Oda', (.05, .65, .3)),
    'Wellspring': ('Oda', (0, .5, .5)), 'Warmth kept': ('Oda', (0, .5, .5)),
    'Moonlight': ('Pip', (.28, .28, .44)), 'Tidewalking': ('Seren', MIDDLE), 'the deep pool': ('Seren', (0, .1, .9)),
    # Decided as skills on 28 December, the places are proposed (docs/longreach.md on claude/lore-refuge).
    'Looking twice': ('Seren', (.15, .15, .7)), 'Lent light': ('the Refuge', (.15, .15, .7)), 'The thread': ('the Refuge', (0, .5, .5)), 'Weather': ('the Refuge', (.05, .05, .9)), 'Moonveil': ('the Refuge', (.05, .05, .9)), 'sitting still': ('the Refuge', (0, 0, 1)),
}

SLACK = .25

def pulls(on, by):
    """How many old ranks of a skill a lesson of another takes, by how little the two have in common. Less than a quarter is nothing at all."""
    much = PULL*max(0, 1-3*sum(map(min, PLACES[on][1], PLACES[by][1])))
    return much if much >= SLACK else 0

def counts(skill):
    """What a rank counts for Earth, Sun and Moon: one in all, towards where it stands. Near the middle it counts less, in it nothing."""
    place = PLACES[skill][1]; out = 1-3*min(place)
    return [0, 0, 0] if out < 1e-9 else [(x-min(place))/out*min(1, 2*out) for x in place]

def show_places():
    print('One lesson: what it counts for (Earth, Sun, Moon), and how many ranks it takes at most from each side\'s purest skill')
    ends = {'Earth': 'Force', 'Sun': 'Mending', 'Moon': 'sitting still'}
    for skill, (who, place) in PLACES.items():
        c = counts(skill)
        print(f"  {who:17}{skill:15}counts {c[0]:.2f} {c[1]:.2f} {c[2]:.2f}   takes from "+', '.join(f'{side} {pulls(pure, skill):.2f}' for side, pure in ends.items())
              )
    show_mab()
    print('Who can keep what they are, training everything their kind needs: ranks lost for each lesson, on average')
    kinds = {'Anchor': 'Endurance Poise Challenge Dodge', 'Mauler': 'Force Fury Endurance Vanguard', 'Fencer, Strider': 'Dodge Footwork Answer Flank Poise',
             'Ranger': 'Aim Draw Force Footwork', 'Viper': 'Throwing Venom Flank Dodge', 'Warden': 'Houndlore Challenge Poise Endurance',
             'Paladin': 'Amber Challenge Keeping_watch Tending Endurance', 'Paladin who also trains Force and Mending': 'Amber Challenge Force Mending',
             'Wayfarer': 'Keeping_watch Tending Endurance Reach Tidewalking', 'Healer with a bow': 'Kindling Mending Draw Reach', 'Healer with a bow, half and half': 'Keeping_watch Tending Draw Reach Endurance',
             'Lifecaller': 'Raising Surge Mending Kindling', 'Beacon': 'Reach Circle Kindling Mending', 'Conduit': 'Wellspring Circle Kindling Warmth_kept',
             'Scholar': 'the_deep_pool sitting_still Tidewalking Pathfinding'}
    for name, skills in kinds.items():
        held = [x.replace('_', ' ') for x in skills.split()]
        lost = {(a, b): pulls(a, b) for a in held for b in held if pulls(a, b) > 0}
        side = [sum(counts(x)[i] for x in held)/len(held) for i in range(3)]
        print(f"  {name:45} leans {side[0]:.0%} {side[1]:.0%} {side[2]:.0%}   "+(', '.join(f'{b} takes {v:.2f} of {a}' for (a, b), v in lost.items()) or 'loses nothing'))

# One rank of each of Mab's two lessons.
WATCH = {'Force': .4, 'Poise': .35, 'Footwork': .4, 'Endurance': .15}
TEND = {'Mending': .65, 'Flow': 4, 'Solace': .4, 'Endurance': .1}

def show_mab():
    print('Somebody who trains only halfway (Keeping watch, Tending, Endurance), beside specialists of the same hours')
    r = RANKS
    for n in (50, 150, 300, 1000):
        hours = paid(n, FIGHTING); w, t, e = (ranks(hours*x, 1) for x in (.42, .42, .16)); at = {'Endurance': e}
        for lesson, much in ((WATCH, w), (TEND, t)):
            for k, v in lesson.items(): at[k] = at.get(k, 0)+v*much
        def hits(force, balance, aim, lean):
            breath = 12+mellow(.12, 14, balance)+lean*(3+4*n/(100+n))
            return min(1/.85, breath/(31-2*lean))*(1+mellow(.012, .9, force))*(1-.08/(1+.1*aim))
        def stands(health, dodge): return (100+mellow(3, 500, health))/(1-mellow(.004, .3, dodge))
        k = n/FIGHTING; speed = 2+mellow(.184, 12.3, at['Mending']); bright = .5**GLOW; pure = way(False, n)
        mine = (100, BACK+mellow(.1, 14, at['Flow']), speed*bright, max(1.2, 6/speed)/bright)
        print(f"  {n:5d}: {w:.0f} watch, {t:.0f} tending, {e:.0f} Endurance. Hits {hits(at['Force'], at['Footwork'], 0, .5)/hits(k, k, k, 1):.0%}, stands {stands(at['Endurance'], 0)/stands(k, k):.0%},"
              f" heals {speed*bright/pure[2]:.0%} as fast, {pour(*mine, 60)/pour(*pure, 60):.0%} in a minute. Force {at['Force']:.0f}, Poise {at['Poise']:.0f}")

def show_map():
    """The trainers between Earth, Sun and Moon. now: teaches today. new: a new person. more: here today, begins to teach or teaches something new."""
    W, H, E, S, M = 1600, 1330, (150, 1130), (1450, 1130), (800, 110)
    at = lambda p: [sum(q*c[i] for q, c in zip(p, (E, S, M))) for i in (0, 1)]
    who = {'Bram': ((1/3, 1/3, 1/3), 'now', 14, 6), 'Wick': ((.29, .29, .42), 'now', 14, 6), 'Orla': ((.90, .07, .03), 'now', 14, 6), 'Brunna': ((.90, .015, .085), 'now', 14, 6),
           'Kest': ((.71, .13, .16), 'now', 14, 6), 'Hale': ((.575, .355, .07), 'now', 14, 6), 'Grell': ((.47, .13, .40), 'now', 14, 6), 'Tovin': ((.05, .92, .03), 'now', -72, 6),
           'Hesk': ((.03, .88, .09), 'now', -70, 6), 'Maud': ((.25, .68, .07), 'now', 14, 6), 'Oda': ((.03, .55, .42), 'more', 16, 6), 'Ena': ((.11, .77, .12), 'more', -60, 6),
           'Seren': ((.10, .12, .78), 'more', 24, 6), 'Pip': ((.255, .265, .48), 'more', -52, 6), 'Linnet': ((.42, .34, .24), 'more', 14, 6), 'Mab': ((.485, .485, .03), 'more', 14, 6), 'Nettie': ((.49, .03, .48), 'more', -90, 6),
           'Corrie': ((.56, .05, .39), 'more', -86, 6), 'Moth': ((.80, .02, .18), 'new', -76, 6), 'Posy': ((.45, .22, .33), 'new', 16, 6), 'Osric': ((.66, .31, .03), 'new', 14, 6)}
    areas = {'MAULER': (315, 1075), 'FENCER · STRIDER': (440, 925), 'ANCHOR': (560, 1015), 'RANGER': (640, 925), 'VIPER': (590, 645), 'WARDEN': (590, 700),
             'PALADIN': (705, 1018), 'WAYFARER': (905, 1050), 'LIFECALLER': (1262, 1066), 'BEACON': (1140, 925), 'CONDUIT': (1030, 760), 'SCHOLAR': (800, 262)}
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" font-family="Verdana, DejaVu Sans, sans-serif">',
           '<defs>']
    for name, (x, y), colour in (('e', E, '#6f9a52'), ('s', S, '#d9a743'), ('m', M, '#5f7fb8')):
        out.append(f'<radialGradient id="{name}" gradientUnits="userSpaceOnUse" cx="{x}" cy="{y}" r="760"><stop offset="0" stop-color="{colour}"/><stop offset="1" stop-color="{colour}" stop-opacity="0"/></radialGradient>')
    points = ' '.join(f'{x},{y}' for x, y in (E, S, M))
    out += ['</defs>', f'<rect width="{W}" height="{H}" fill="#f6efdf"/>', f'<polygon points="{points}" fill="#f8f1e0"/>']
    out += [f'<polygon points="{points}" fill="url(#{k})"/>' for k in 'esm']
    for (x, y), side, what, dy in ((E, 'EARTH', 'fighting', 45), (S, 'SUN', 'healing', 45), (M, 'MOON', 'scholars', -52)):
        out.append(f'<text x="{x}" y="{y+dy}" text-anchor="middle" font-size="30" font-weight="bold" fill="#2c241c">{side}</text><text x="{x}" y="{y+dy+28}" text-anchor="middle" font-size="19" fill="#5c5044">{what}</text>')
    for name, place in areas.items():
        x, y = place; out.append(f'<text x="{x:.0f}" y="{y:.0f}" text-anchor="middle" font-size="17" font-weight="bold" letter-spacing="1" fill="#7a5a40" fill-opacity=".85">{name}</text>')
    looks = {'now': ('#2c241c', '#ffffff'), 'more': ('#1f6f63', '#ffffff'), 'new': ('#b8322a', '#ffffff')}
    for name, (place, kind, dx, dy) in who.items():
        x, y = at(place); fill, edge = looks[kind]
        out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="9" fill="{fill}" stroke="{edge}" stroke-width="3"/><text x="{x+dx:.0f}" y="{y+dy:.0f}" font-size="21" fill="{fill}" {"font-weight=\'bold\'" if kind != 'now' else ''}>{name}</text>')
    for i, (kind, words) in enumerate((('now', 'teaches today'), ('more', 'here today, would teach something new'), ('new', 'a new person'))):
        x = 290+i*300+(160 if i == 2 else 0); out.append(f'<circle cx="{x}" cy="{H-62}" r="9" fill="{looks[kind][0]}" stroke="#fff" stroke-width="3"/><text x="{x+18}" y="{H-55}" font-size="19" fill="#2c241c">{words}</text>')
    out += [f'<text x="{W/2}" y="{H-18}" text-anchor="middle" font-size="18" fill="#5c5044">A trainer takes old ranks only from what has little in common with their own lesson. Capitals are areas: that is a class.</text>', '</svg>']
    print('\n'.join(out))

# docs/classes.md, part D. (trainer, what opens, the lesson whose place it stands at, ranks towards it, how much of what counts must lie there)
DOORS = [
    ('Hale', 'Challenge', 'Challenge', 25, 1/3), ('Brunna', 'Fury', 'Fury', 40, 1/2), ('Moth', 'Answer', 'Answer', 80, 1/2), ('Moth', 'Flank', 'Flank', 200, 1/2),
    ('Osric', 'Amber', 'Amber', 220, 1/2), ('Earth', 'the late door', 0, 500, 2/3), ('Earth', 'the last door', 0, 950, 2/3),
    ('Maud', 'Reach', 'Reach', 25, 1/3), ('Hesk', 'Raising', 'Raising', 40, 1/2), ('Tovin', 'Stewardship', 'Mending', 80, 1/2), ('Oda', 'Circle', 'Circle', 65, 1/3),
    ('Maud', 'Surge', 'Surge', 150, 1/2), ('Hesk', 'the deep falls', 'Raising', 220, 2/3), ('Sun', 'the late door', 1, 500, 2/3), ('Sun', 'the last door', 1, 950, 2/3),
    ('Mab', 'a second book', 'Tending', 200, 1/2), ('Mab', 'the late door', 'Tending', 500, 2/3), ('Mab', 'the last door', 'Tending', 950, 2/3)]
LIVES = {'even fighter': {'Endurance': 1, 'Poise': 1, 'Footwork': 1, 'Dodge': 1, 'Aim': .5, 'Force': 1, 'Vanguard': 1}, 'guard': {'Endurance': 2, 'Poise': 1.2, 'Footwork': .8, 'Dodge': 1.6, 'Force': .3, 'Vanguard': 1},
         'healer': {'Kindling': 1.5, 'Endurance': 1, 'Mending': 1.1, 'Solace': .4, 'Stewardship': .7}, 'halfway': {'Keeping watch': 1, 'Tending': 1, 'Endurance': .5}}

def near(skill, door):
    """How much a rank of one counts on the way to another's trainer: one if they stand together, nothing if they have no more in common than anybody."""
    return min(1, max(0, 1.5*sum(map(min, PLACES[skill][1], PLACES[door][1]))-.5)) if max(counts(skill)) > 0 else 0

def towards(ranks_, door):
    """What lies in a direction, as the ranks an even fighter would have for the same hours, and its part of all that counts for any side."""
    way = sum(paid(n, 1)*(counts(k)[door] if type(door) is int else near(k, door)) for k, n in ranks_.items())
    whole = sum(paid(n, 1)*sum(counts(k)) for k, n in ranks_.items())
    return ranks(way, 6), way/whole if whole else 0

def lived(life, total):
    fit = min(7, total/4); core = LIVES[life]
    return {'Fitness': fit, **{k: (total-fit)*v/sum(core.values()) for k, v in core.items()}}

def show_doors():
    print('Ranks in all, and hours of play in a regular three, until a door opens')
    for life in LIVES:
        opened = []
        for who, what, place, need, share in DOORS:
            def in_(n):
                way, part = towards(lived(life, n), place); return way >= need and part >= share
            low, high = 0, 3000         # more ranks never close a door, for somebody who goes on as they are
            if in_(high):
                while high-low > 1:
                    mid = (low+high)//2
                    if in_(mid): high = mid
                    else: low = mid
                opened.append((high, f'{who} ({what})'))
        opened.sort()
        print(f'  {life:13}'+', '.join(f'{n} {name} {hours(n)}' for n, name in opened))
    print('Getting to 950 ranks towards the Earth by collecting cheap first ranks, beside six skills: what it would cost if doors counted ranks')
    print('  '+', '.join(f'{wide} skills {paid(950, wide)/paid(950, 6):.0%}' for wide in (4, 6, 8, 10, 14))+'. Counting hours it is 100% for everybody')
    healer = lived('healer', 1000); sun = [k for k in healer if counts(k)[1] > .9]
    print('A healer of 1,000 who wants a fighter\'s art')
    for lessons in (25, 50, 100, 200, 400):
        # They learn evenly from Orla and Kest, who take 1.03 on average.
        lost = lessons*1.03; whole = sum(healer[k] for k in sun); now = {k: v*(1-lost/whole) if k in sun else v for k, v in healer.items()}
        back = sum(paid(healer[k], 1)-paid(now[k], 1) for k in sun)
        got = ranks(paid(lessons, 5)+min(back, paid(lessons+lost, 5)-paid(lessons, 5)), 5)
        for k in ('Force', 'Poise', 'Footwork', 'Dodge', 'Aim'): now[k] = got/5
        way, part = towards(now, 'Answer')
        print(f'  {lessons:3d} plain lessons: {way:.0f} towards Moth, {part:.0%} of what counts, {lost:.0f} healing ranks gone')

# docs/classes.md, part F.
# As built (game/data/moonlight.json): metres a lesson adds after the tenth, Spirit a second and what lessons save, a torch's metres, minutes from dusk to dawn.
LIGHT, SPENDS, SAVES, TORCH, NIGHT = (.12, 6), .5, (.004, .15), 12.5, 100*(24-20.5+5.2)/24

def reach_of(rank): return 8+mellow(*LIGHT, max(0, rank-10))

def spends(rank): return SPENDS-mellow(*SAVES, max(0, rank-10))

def walking(size, cold=600, returns=.2):
    """Seconds until this pool is full again after a light without sitting: ten minutes cold, then as usual."""
    return size/returns if size <= cold*returns else cold+(size-cold*returns)/BACK

def show_moon():
    print(f'Moonlight. A torch reaches {TORCH} m for ever, and a night lasts {NIGHT:.0f} minutes. After 10, 20, 40, 100 and 300 lessons it reaches '+', '.join(f'{reach_of(n):.1f}' for n in (10, 20, 40, 100, 300))+' m')
    print('Somebody who studies the Moon: two fifths into the pool, two into the light, one into sitting')
    for total in (50, 150, 300, 1000):
        pool, sit, light = total*.4, total*.2, total*.4
        size = 100+mellow(3.5, 900, pool); lit = size/spends(light); rest = size/(BACK+mellow(*SIT, sit))
        print(f'  {total:5d} Moon ranks: {reach_of(light):4.1f} m for {lit/60:4.1f} min, then {rest/60:.1f} min of sitting. {lit/(lit+rest):.0%} of a night. Without sitting {walking(size)/60:.1f} min, {lit/(lit+walking(size)):.0%}')
    print('Anybody else with a pool of 100 and ten lessons, by how much Spirit comes back a second while cold')
    for back in (.8, .4, .2): print(f'  {back:4}: {100/SPENDS/60:.1f} min of light, {100/back/60:.1f} dark, {(100/SPENDS)/(100/SPENDS+100/back):.0%} of a night')
    print(f"Ten lessons cost {paid(10, 1)} experience: "+', '.join(f'{60*paid(10, 1)/pace(at):.0f} min for a fighter of {at}' for at in (50, 100, 300))+f". One takes {pulls('Force', 'Moonlight'):.2f} of a rank of Force and counts {counts('Moonlight')[2]:.2f} towards the Moon")
    print('What a scholar learns by, beside a fighter in the same company: ranks after')
    for name, part in (('lighting the way, a third of the time dark', .33*.67), ('half of it dark: caves, the Blackspruce', .5*.67), ('always in the dark', .67)):
        row = []
        for hours_, reached in HOURS[1:6]:
            row.append(f'{hours_} h {ranks(paid(reached, FIGHTING)*part, 5):.0f} of {reached}')
        print(f'  {name:44}'+', '.join(row))
    print('  a find worth one lesson each: forty of them for somebody of 100 ranks are 40 more, whatever their hours')

# docs/classes.md, part G. A craft has a hundred steps nobody sees. Each asks for more work than the last, twice as much every so many steps.
STEPS_, DOUBLES, WHOLE = 100, 7.6, 250          # steps, and hours of making until Master
LEVELS = {'Hand': 50, 'Maker': 75, 'Master': 100}
CRAFTS, FULL = 7, 2        # how many there are, and how many somebody can take to Master
HAND_PIECE, GOES_ON = 1.1, 3.  # minutes for one bar by hand (docs/crafting/forge.md, middling), and how long the work might go on by itself after it

def making(step):
    """Hours of making until this step."""
    return WHOLE*(2**(step/DOUBLES)-1)/(2**(STEPS_/DOUBLES)-1)

def tug(life, total):
    """How much of all somebody has learned lies more towards the Earth than the Sun, or the other way round. The Moon doesn't count."""
    known = lived(life, total)
    side = [sum(paid(n, 1)*counts(k)[way] for k, n in known.items()) for way in (0, 1)]
    return abs(side[0]-side[1])/sum(paid(n, 1) for n in known.values())

def ceiling(pull):
    """How many steps the other five crafts go: a Maker's while Earth and Sun hardly tug, a Hand's from half on, sliding in between."""
    return LEVELS['Hand']+(LEVELS['Maker']-LEVELS['Hand'])*min(1, max(0, (.5-pull)/.25))

def town(people, weeks, each, tries=1500, seed=3):
    """A third of the people make things, this many hours a week. Seven in ten lean far out. Everybody takes two crafts to Maker, those in the middle
    the other five as well, and then the two to Master. How many of the seven guilds have no Maker, and how many no Master."""
    luck = random.Random(seed); none = {'Maker': 0, 'Master': 0}
    maker = making(LEVELS['Maker']); master = making(LEVELS['Master'])-maker
    for _ in range(tries):
        has = {'Maker': set(), 'Master': set()}
        for _ in range(max(1, round(people/3))):
            middle = luck.random() > .7; left = each*weeks*luck.uniform(.5, 1.5); order = luck.sample(range(CRAFTS), CRAFTS)
            for level, craft, cost in [('Maker', c, maker) for c in order[:FULL]]+[('Maker', c, maker) for c in order[FULL:] if middle]+[('Master', c, master) for c in order[:FULL]]:
                left -= cost
                if left < 0: break
                has[level].add(craft)
        for level in none: none[level] += (CRAFTS-len(has[level]))/tries
    return none['Maker'], none['Master']

def show_crafts():
    print('Hours of making until a step: '+', '.join(f'{n} {making(n):.1f}' for n in (10, 25, 50, 60, 75, 85, 90, 100))+f'. The last step alone {making(100)-making(99):.0f}')
    print('Weeks at three, six and ten hours a week: '+'; '.join(f'{name} '+', '.join(f'{making(n)/h:.0f}' for h in (3, 6, 10)) for name, n in LEVELS.items()))
    by_hand = 60/HAND_PIECE; mixed = 60/(HAND_PIECE+GOES_ON)
    print(f'Bars somebody has to beat by hand until Master: every one of them {WHOLE*by_hand:.0f}, or one and then the work goes on {WHOLE*mixed:.0f}. In an evening of two hours: {2*by_hand:.0f} or {2*mixed:.0f}')
    print('Everything somebody can learn: far out '+f"{2*WHOLE+5*making(50):.0f} hours, in the middle {2*WHOLE+5*making(75):.0f}")
    print('The tug between Earth and Sun, and how many of a hundred steps the other five crafts go')
    for life in LIVES: print(f'  {life:20}'+', '.join(f'{n} ranks {tug(life, n):.0%} {ceiling(tug(life, n)):.0f}' for n in (60, 150, 400)))
    print('Of seven guilds, how many have no Maker / no Master. A third of the people make things')
    for each in (3, 6):
        for people in (10, 20, 50):
            print(f'  {each} hours a week, {people:2d} people: '+'; '.join(f'{weeks} weeks '+'{:.1f} / {:.1f}'.format(*town(people, weeks, each)) for weeks in (26, 52, 104, 156)))
    # docs/crafting/trade.md, a first budget: minutes of work for each player in a week
    made, field, towns = 108, 33, 15
    print(f'Of all that is made, the field uses up {field/made:.0%} and the towns {towns/made:.0%}. The rest is {20*(made-field-towns)/60:.0f} hours of work a week in a world of 20')

# docs/classes.md, part H. Ranks towards a side, and how much of what counts must lie there, until somebody remarks on it.
STEPS = [(25, 1/3), (100, 1/2), (320, 2/3), (950, 2/3)]
EARLY, LATE = .6, 1.4       # whoever belongs to that side notices sooner, the others later
MIDDLE_STEPS = [60, 300]    # for those who lean nowhere: all their hours, as an even fighter's ranks, with no side above a quarter
LIVES['scholar'] = {'Moonlight': 1, 'the deep pool': 1, 'sitting still': 1, 'Tidewalking': .7, 'Pathfinding': .01}
LIVES.update({
    'mauler': {'Force': 1.5, 'Fury': .3, 'Endurance': 1.2, 'Vanguard': 1, 'Footwork': 1}, 'ranger': {'Aim': 1, 'Draw': 1, 'Force': 1, 'Footwork': 1, 'Endurance': 1},
    'viper': {'Throwing': 1, 'Venom': 1, 'Flank': 1, 'Dodge': 1, 'Endurance': 1}, 'warden': {'Houndlore': 1, 'Challenge': 1, 'Poise': 1, 'Endurance': 1},
    'paladin': {'Amber': .6, 'Challenge': 1, 'Keeping watch': 1, 'Tending': 1, 'Endurance': 1.2}, 'beacon': {'Kindling': 1.5, 'Mending': 1, 'Reach': 1, 'Circle': 1, 'Endurance': 1},
    'conduit': {'Wellspring': 1, 'Circle': 1, 'Kindling': 1, 'Warmth kept': .7, 'Endurance': .7}, 'healer with a bow': {'Kindling': 1.5, 'Mending': 1, 'Draw': 1, 'Reach': 1, 'Endurance': 1}})
LIVES['traveller'] = {'Endurance': 1.5, 'Renewal': 1, 'Draw': .5, 'Throwing': .5, 'Tidewalking': .5, 'Keeping watch': .5}

def most(life, total):
    """The part of all they know that lies on the side they lean to most."""
    known = lived(life, total)
    return max(sum(paid(n, 1)*counts(k)[way] for k, n in known.items()) for way in range(3))/sum(paid(n, 1) for n in known.values())

def show_notices():
    print('Ranks in all, and hours in a regular three, until somebody remarks on it: one who belongs to that side, and one who doesn\'t')
    for life, side in (('even fighter', 0), ('guard', 0), ('healer', 1), ('scholar', 2), ('halfway', 0), ('halfway', 1)):
        row = []
        for need, share in STEPS:
            pair = []
            for sooner in (EARLY, LATE):
                pair.append(next((n for n in range(1, 3001) if towards(lived(life, n), side)[0] >= need*sooner and towards(lived(life, n), side)[1] >= share), None))
            row.append(' and '.join(f'{n} ({hours(n)})' if n else 'never' for n in pair))
        print(f"  {life:13}{('Earth', 'Sun', 'Moon')[side]:6}"+'; '.join(row))
    for life in ('traveller', 'halfway', 'even fighter'):
        n = next((n for n in range(1, 3001) if ranks(sum(paid(v, 1) for v in lived(life, n).values()), 6) >= MIDDLE_STEPS[0]), None)
        print(f'  {life:13}most of what they know lies {most(life, 100):.0%} one way at 100 ranks, {most(life, 300):.0%} at 300. In the middle from a quarter down')

if __name__ == '__main__':
    tables = {'turn': show_turn, 'mix': show_mix, 'born': show_born, 'spirit': show_spirit, 'arms': show_arms, 'places': show_places, 'doors': show_doors, 'moon': show_moon, 'crafts': show_crafts, 'notices': show_notices, 'map': show_map}
    for name in sys.argv[1:] or [t for t in tables if t != 'map']: tables[name](); print()
