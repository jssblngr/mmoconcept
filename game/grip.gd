extends RefCounted

# Keeping to whoever one presses on (0.117): a creature one fights, or a friend whose
# wounds one's hand is on. Anything round is hard to push against. A little to one side,
# and one slides off that side and past it. So as long as somebody means to press, they
# are held to it, and they are let go as soon as they steer well away or stop.
#
# The server and the client's own prediction both come here (encounter.gd _move). A client
# isn't told whom its hand is on, and has no need to be: next to somebody solid it comes
# to the same step. What only reads the cursor (press) is the client's, and decides
# nothing.

# How straight at them one has to steer, as the cosine: from where a hold begins to where
# it is whole. About 60 and 37 degrees. Beyond the first nothing is struck either.
const WIDE := Vector2(.5,.8)
# And for somebody who is running by, which is as it was before. About 37 and 15 degrees.
const NARROW := Vector2(.8,.965)
# Metres a second past a creature, from where that is so a little to where it is wholly so.
const PASSING := Vector2(1.5,3.5)
# How far off a friend can be and still be held to. An arm's length and a step
# (care.gd REACH and KEEPS).
const ARM := 1.27
# A friend who steps away is kept up with, at no less than this share of a run, until they
# are at hand again. The healer's cursor is as good as on them, and by itself would crawl.
const KEEP_UP := .8
const AT_HAND := .9

# The way they go, for the way they steer. Their drift to the side is taken off as well.
static func keep(f,heading: Vector2) -> Vector2:
	var m = f.motion
	var way := heading.normalized()
	var axis := Vector2.ZERO
	var firm := 0.0
	var foe = f.engaged
	if foe and foe.health>0 and m.point.distance_to(foe.point)<=foe.definition.reach:
		axis = m.point.direction_to(foe.point)
		# Whoever has somebody to get to goes round what is in between, as before.
		var by := 1.0 if f.care.seeks else smoothstep(PASSING.x,PASSING.y,m.velocity.slide(axis).length())
		firm = smoothstep(lerpf(WIDE.x,NARROW.x,by),lerpf(WIDE.y,NARROW.y,by),axis.dot(way))
	var pace := heading.length()
	var friend: Vector2 = f.care.at
	if friend.is_finite() and m.point.distance_to(friend)<=ARM:
		var to: Vector2 = m.point.direction_to(friend)
		var hold := smoothstep(WIDE.x,WIDE.y,to.dot(way))
		if hold>firm or hold==firm and to.dot(way)>axis.dot(way):
			axis = to
			firm = hold
			if m.point.distance_to(friend)>AT_HAND:
				pace = maxf(pace,KEEP_UP)
	if firm<=0:
		return heading
	m.velocity -= m.velocity.slide(axis)*firm
	return heading.lerp(axis*pace,firm)

# Pointing at somebody close by is pressing on them. They stand so near the middle of the
# screen that the cursor on them used to mean a crawl, or to stand still.
const NEAR := 1.7            # metres, for somebody hurt whom one's hand isn't on yet
const ON_THEM := .75         # the cursor is this close to them
const TOWARD := .7           # or beyond them, this straight
const FIRM := .35            # and this is how hard it presses, at least (motion.gd steer)

# heading is what the cursor says by itself. cursor and them are metres from one's own
# feet. Nearer to oneself than to them it means what it always did, so the middle of the
# screen still stops anybody.
static func press(heading: Vector2,cursor: Vector2,them: Vector2) -> Vector2:
	if them.is_zero_approx() or cursor.distance_squared_to(them)>=cursor.length_squared():
		return heading
	if cursor.distance_to(them)<ON_THEM:
		return them.normalized()*maxf(heading.length(),FIRM)
	var way := cursor.normalized() if heading.is_zero_approx() else heading.normalized()
	if way.dot(them.normalized())<TOWARD:
		return heading
	return way*maxf(heading.length(),FIRM)
