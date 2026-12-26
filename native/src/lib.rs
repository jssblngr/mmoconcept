// Who stands in whose way in a big battle.
//
// Every sum here is also in the scripts, which are what counts: game/encounter.gd
// (move_creature, look_round, contact, retaliate) and game/world.gd (step). Only a
// server uses this file, and only if it has been built (tools/native.sh). Without it
// the scripts do the same, more slowly. game/tests/melee.gd holds the two together.
//
// So nothing is decided here: no dice, no damage, no choice of whom to go after.
// Anything the scripts can't check against themselves doesn't belong in this file.
//
// Godot keeps places in 32 bits and all other numbers in 64. The sums below go back and
// forth between the two exactly where the scripts do. That is what makes them the same to
// the last bit, so don't tidy it.
use godot::prelude::*;

struct Melee32;
#[gdextension]
unsafe impl ExtensionLibrary for Melee32 {}

// Goes up whenever a function here changes what it takes, gives or means
// (game/server/melee.gd EDITION).
const EDITION: i64 = 1;

#[derive(Clone, Copy, Default)]
struct Creature {
    at: Vector2,
    up: bool,
    // Beyond anybody's reach this tick: in the air, down its hole or under the water.
    hidden: bool,
    underfoot: bool,
    radius: f64,
    hold_off: f64,
    reach: f64,
}

#[derive(GodotClass)]
#[class(init, base=RefCounted)]
struct Melee {
    creatures: Vec<Creature>, // by place in the roster
    awake: Vec<usize>,        // who is up, in roster order
    hidden: Vec<usize>,
    close: Vec<Vec<usize>>, // for each traveller, the creatures near them this tick
    // The traveller being looked at just now (face, meet, best).
    who: usize,
    next: usize,
    facing: Vector2,
    intent: Vector2,
    still: bool,
    engaged: i64,
    target: i64,
    score: f64,
}

fn squared(a: Vector2, b: Vector2) -> f64 {
    let (x, y) = (a.x - b.x, a.y - b.y);
    (x * x + y * y) as f64
}

fn length(v: Vector2) -> f64 {
    (v.x * v.x + v.y * v.y).sqrt() as f64
}

fn normalized(v: Vector2) -> Vector2 {
    let l = v.x * v.x + v.y * v.y;
    if l == 0.0 {
        return v;
    }
    let l = l.sqrt();
    Vector2::new(v.x / l, v.y / l)
}

fn dot(a: Vector2, b: Vector2) -> f64 {
    (a.x * b.x + a.y * b.y) as f64
}

impl Melee {
    fn entry(&mut self, place: i64) -> Option<&mut Creature> {
        let place = usize::try_from(place).ok()?;
        if place >= self.creatures.len() {
            // Far more than any world holds, so a wrong number can't eat the memory.
            if place > 1_000_000 {
                return None;
            }
            self.creatures.resize(place + 1, Creature::default());
        }
        self.creatures.get_mut(place)
    }
}

#[godot_api]
impl Melee {
    #[func]
    fn edition() -> i64 {
        EDITION
    }

    // What kind of creature it is, whenever that changes.
    #[func]
    fn know(&mut self, place: i64, radius: f64, hold_off: f64, reach: f64, underfoot: bool) {
        if let Some(c) = self.entry(place) {
            c.radius = radius;
            c.hold_off = hold_off;
            c.reach = reach;
            c.underfoot = underfoot;
        }
    }

    // Where it is, whenever that changes.
    #[func]
    fn stand(&mut self, place: i64, at: Vector2) {
        if let Some(c) = self.entry(place) {
            c.at = at;
        }
    }

    // Whether it is alive.
    #[func]
    fn live(&mut self, place: i64, up: bool) {
        if let Some(c) = self.entry(place) {
            c.up = up;
        }
    }

    // Who is not in bed, in roster order (encounter.gd waken).
    #[func]
    fn muster(&mut self, places: PackedInt32Array) {
        self.awake.clear();
        let known = self.creatures.len();
        self.awake.extend(places.as_slice().iter().filter_map(|&i| usize::try_from(i).ok()).filter(|&i| i < known));
    }

    // Whom it could bump into before it next looks (look_round).
    #[func]
    fn look(&self, place: i64, within: f64) -> PackedInt32Array {
        let mut near = PackedInt32Array::new();
        let Some(me) = usize::try_from(place).ok().filter(|&i| i < self.creatures.len()) else {
            return near;
        };
        let here = self.creatures[me].at;
        for &i in &self.awake {
            let other = &self.creatures[i];
            if i != me && other.up && squared(other.at, here) < within * within {
                near.push(i as i32);
            }
        }
        near
    }

    // Nobody stands inside anybody else: the end of a creature's step (move_creature).
    #[func]
    fn settle(&self, place: i64, next: Vector2, near: PackedInt32Array) -> Vector2 {
        let mut next = next;
        let Some(me) = usize::try_from(place).ok().and_then(|i| self.creatures.get(i)) else {
            return next;
        };
        for &i in near.as_slice() {
            let Some(other) = usize::try_from(i).ok().and_then(|i| self.creatures.get(i)) else {
                continue;
            };
            let spacing = me.radius + other.radius;
            if other.up && length(next - other.at) < spacing {
                let way = normalized(next - other.at);
                next = other.at + Vector2::new(way.x * spacing as f32, way.y * spacing as f32);
            }
        }
        next
    }

    // Who has which creatures near them this tick (world.gd step). Gives back those who
    // have any, by their place among the travellers.
    #[func]
    fn pair(&mut self, awake: PackedInt32Array, hidden: PackedInt32Array, people: PackedVector2Array, touch: f64) -> PackedInt32Array {
        for i in self.hidden.drain(..) {
            self.creatures[i].hidden = false;
        }
        let known = self.creatures.len();
        for i in hidden.as_slice().iter().filter_map(|&i| usize::try_from(i).ok()).filter(|&i| i < known) {
            self.creatures[i].hidden = true;
            self.hidden.push(i);
        }
        let people = people.as_slice();
        for list in &mut self.close {
            list.clear();
        }
        self.close.resize_with(people.len().max(self.close.len()), Vec::new);
        for i in awake.as_slice().iter().filter_map(|&i| usize::try_from(i).ok()).filter(|&i| i < known) {
            let at = self.creatures[i].at;
            for (who, &p) in people.iter().enumerate() {
                // As the script says it: not further, so that nothing is lost on the line.
                if !(squared(p, at) > touch * touch) {
                    self.close[who].push(i);
                }
            }
        }
        let mut beset = PackedInt32Array::new();
        for who in 0..people.len() {
            if !self.close[who].is_empty() {
                beset.push(who as i32);
            }
        }
        beset
    }

    // Look at one traveller's creatures (contact): which way they face, where they mean to
    // go, and whom they were fighting.
    #[func]
    fn face(&mut self, who: i64, facing: Vector2, intent: Vector2, still: bool, engaged: i64) {
        self.who = usize::try_from(who).unwrap_or(usize::MAX);
        self.next = 0;
        self.facing = facing;
        self.intent = intent;
        self.still = still;
        self.engaged = engaged;
        self.target = -1;
        self.score = 0.55;
    }

    // The next creature that shoves them, standing where they do now, or -1 when there is
    // no other. The script shoves, because that takes the walls into account, and asks again.
    #[func]
    fn meet(&mut self, here: Vector2) -> i64 {
        let Some(list) = self.close.get(self.who) else {
            return -1;
        };
        while self.next < list.len() {
            let i = list[self.next];
            self.next += 1;
            let c = &self.creatures[i];
            if !c.up || c.hidden {
                continue;
            }
            let way = c.at - here;
            let far = length(way);
            let shoves = far < c.hold_off && (!c.underfoot || dot(self.intent, way) > 0.0);
            let mut score = dot(self.facing, normalized(way));
            if i as i64 == self.engaged {
                score += 0.09;
            }
            if far <= c.reach && score > self.score && !self.still {
                self.target = i as i64;
                self.score = score;
            }
            if shoves {
                return i as i64;
            }
        }
        -1
    }

    // Whom they are fighting now, after the last of them, or -1.
    #[func]
    fn target(&self) -> i64 {
        self.target
    }

    // Those near enough to bite them where they stand (retaliate).
    #[func]
    fn biters(&self, who: i64, here: Vector2) -> PackedInt32Array {
        let mut near = PackedInt32Array::new();
        if let Some(list) = usize::try_from(who).ok().and_then(|i| self.close.get(i)) {
            for &i in list {
                let c = &self.creatures[i];
                if c.up && length(c.at - here) < c.hold_off + 0.12 {
                    near.push(i as i32);
                }
            }
        }
        near
    }
}
