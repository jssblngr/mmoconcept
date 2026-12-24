#!/usr/bin/env python3
"""The arithmetic behind "Trainers that pull" in docs/lore.md. Reads today's
rank effects from game/data/teachers.json. Nothing in the game uses it.

    python3 tools/classes.py            every table
    python3 tools/classes.py turn       a fighter who becomes a healer
    python3 tools/classes.py mix        half and half, and dabblers
    python3 tools/classes.py spirit     two ways with Spirit, today's and the proposal's
    python3 tools/classes.py arms       what weapons and armour ask for, and when somebody gets there
    python3 tools/classes.py born       how the gap between the peoples closes (tools/peoples.json)

It assumes that ranks lie evenly in six fighting and five healing skills, and
that experience comes in as in docs/economy.md "Ranks over years of play", a
Fighter in a regular three. Playing well, walking, falling and gear are not in
it. Change the numbers at the top to try something else."""
import json, math, os, sys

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
SIT = (.35, 3)             # what sitting still adds a second: the first rank, the limit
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

if __name__ == '__main__':
    tables = {'turn': show_turn, 'mix': show_mix, 'born': show_born, 'spirit': show_spirit, 'arms': show_arms}
    for name in sys.argv[1:] or tables: tables[name](); print()
