extends RefCounted

# What everybody is told of whoever and whatever is about, twenty times a second
# (server/host.gd), and how a client keeps it. A crowd used to be told of a crowd
# in full, name, clothes and all, a hundred bytes for each and every time. Now:
#
# * Who somebody is and what they have on, a look, is told once, reliably, and
#   again when it changes (S_LOOKS). After that they go by a number.
# * What moves is a few bytes a head, written once in each round for each square
#   of 16 m (Board). Everybody gets the squares about them: the same bytes.
# * Whatever has not changed is told every fourth round.
# * No more is told in one round than BUDGET. When there is more, those further
#   off are told of less often, and who stands beside you still every time.
#
# Nobody is told of anything beyond World.INTEREST, as ever: a square that lies
# across that line is gone through one by one. The whole picture as it was
# (protocol.gd encode_snapshot) still goes to whoever is a small light (wisp.gd),
# who sees so little, and the tests hold this one against it.
#
# S_PICTURE, little endian. u8 kind, u32 tick, u8 marks (1: the main part),
# u8 how crowded it is: which of PACES goes for this viewer just now.
# The main part comes last in its round and goes on: u16 the viewer's own number,
# u8 length and the viewer's row (protocol.gd put_row), u8 { u16 number: giving
# to the viewer }, and the tail: f32 Sella's glow, u8 { u16 number: gone from
# there }, u8 the lagoon, f32 hour, f32 moon, piles, finds, glass and eggs as in
# protocol.gd, u8 whether lights follow (put_lights).
# Then in either, to the end: blocks { i16 x, i16 y of the square, u8 people, u8
# creatures, u8 residents, and a row for each }.
const Protocol = preload("res://protocol.gd")
const Weapons = preload("res://weapons.gd")
const Coal = preload("res://coal.gd")
const Moonlight = preload("res://moonlight.gd")
const Loan = preload("res://loan.gd")
const Tools = preload("res://tools.gd")
const Sunglass = preload("res://sunglass.gd")
const Shun = preload("res://shun.gd")

const REACH := 50.0                # World.INTEREST
const SQUARE := 16.0
const WIDE := 64.0
const GRAIN := 65536.0/SQUARE      # a quarter of a millimetre
const STILL := 4                   # rounds between one word of what has not changed and the next
const TWICE := 3                   # a change is told in so many rounds, for some are lost
const ROUND := 3                   # ticks
const BUDGET := 2*Protocol.DATAGRAM
const CHUNK := 480                 # bytes of a block, or as good as
const JUMP := 6.0                  # further than anybody walks in a round

# How often the squares are told, by how far off they lie: their own, those about
# it, the next ring, and beyond. The first that fits into BUDGET.
const PACES := [[1,1,1,1],[1,1,1,2],[1,1,2,4],[1,2,3,6],[1,3,6,8],[2,4,8,12],[3,6,12,16],[5,8,16,24]]

# Marks of a person's row, and what follows for each.
const BODY := 1        # u8 Health, u8 Balance, u8 Spirit in shares, u8 fall, exhausted
const BLOW := 2        # half cooldown, u16 which way, half flash
const CARE := 4        # half mending, u8 giving, self care, tending, u8 heartbeats
const BOW := 8         # u8 drawn, u8 an arrow on it and whether a shot follows { u8 number, 2 x f32, u16 way, u16 mm }
const MOON := 16       # u8 level, u8 reach, 2 x half velocity
const FLOOR := 32      # i8 storey
const STONE := 64      # a stone in the hand, or a coal
const LOW := 128       # u8 how bright the ember in it burns, when that is less than in full

# ---------------------------------------------------------------- the server

# A board is made on the main thread and never changed after. So whoever sends
# (server/door.gd) can go through it on a thread of their own while the world goes
# on, and nothing below compose may look at the world itself.
class Square:
	var key: Vector2i
	var people := []                 # who is in it: [number, how often their look has changed, their card]
	var places := PackedVector2Array()        # and where each of them is
	var beast_places := PackedVector2Array()
	var folk := []                   # rows of residents, and where they are
	var rows := []                   # of the people
	var beast_rows := []
	var news: Array[PackedByteArray] = []     # blocks of the people, only what is due
	var about: Array[PackedByteArray] = []    # and of creatures and residents, only what is due
	var about_size := 0              # bytes of those
	# And all of them, not only what is due. Seldom wanted, so made by whoever wants
	# it, for themselves (whole_of).
	var whole = null
	var about_whole = null
	var weight := 0                  # bytes of all the people
	var roll := 0                    # who is in it and in what clothes, as one number

# One round of telling. Made once for everybody (world.gd board).
class Board:
	var tick := 0
	var round := 0
	var squares := {}
	var wide := {}                   # the same by squares of WIDE metres, to find them by
	var shines := false              # the glass on the lighthouse is at work
	var gone := PackedInt32Array()   # numbers of people who are not where they were
	var dim := PackedInt32Array()    # creatures not everybody near them can see (shun.gd)
	var givers := []                 # guests who give of themselves
	var glow := 0.0
	var piles                        # squares of what lies about (vicinity.gd)
	var plain := PackedByteArray()   # what most are told besides: nothing in particular

static func bearing(way: Vector2) -> int:
	return 65535 if way==Vector2.ZERO else roundi(fposmod(way.angle(),TAU)/TAU*65535.0)%65535

static func way_of(n: int) -> Vector2:
	return Vector2.ZERO if n==65535 else Vector2.from_angle(n/65535.0*TAU)

static func share(part: float,whole: float) -> int:
	return 0 if part<=0 else 255 if part>=whole else clampi(int(255.0*part/whole),1,254)

# How somebody else sees this traveller move.
static func person_row(world,g,base: Vector2) -> PackedByteArray:
	var f = g.fight
	var p = f.player
	var at: Vector2 = (f.motion.point-base)*GRAIN
	var b := PackedByteArray()
	b.resize(9)
	b.encode_u16(0,g.number&0xFFFF)
	b.encode_u16(2,clampi(roundi(at.x),0,65535))
	b.encode_u16(4,clampi(roundi(at.y),0,65535))
	b.encode_u16(6,bearing(p.facing))
	var marks := 0
	if p.health<p.vitality or p.balance<p.capacity or p.spirit<p.spirit_max or p.exhausted or p.fall:
		marks |= BODY
		b.append(share(p.health,p.vitality))
		b.append(share(p.balance,p.capacity))
		b.append(share(p.spirit,p.spirit_max))
		b.append(int(p.fall)|int(p.exhausted)<<4)
	if p.cooldown>0 or p.flash>0:
		marks |= BLOW
		var n := b.size()
		b.resize(n+6)
		b.encode_half(n,p.cooldown)
		b.encode_u16(n+2,bearing(p.swing_direction))
		b.encode_half(n+4,p.flash)
	var borrowed := Loan.shown(g.book)
	if p.mending>0 or p.giving>0 or g.tending or f.care.self_active or borrowed:
		marks |= CARE
		var n := b.size()
		b.resize(n+4)
		b.encode_half(n,p.mending)
		b.encode_u8(n+2,int(p.giving>0)|int(f.care.self_active)<<1|int(g.tending)<<2|borrowed<<3)
		b.encode_u8(n+3,p.beats if p.giving>0 else 0)
	var bow = f.archery
	var tool := Tools.place(p.tool)
	if bow.bow or bow.latest or tool:
		marks |= BOW
		var drawn: float = bow.shown() if bow.bow else -1.0
		b.append(0 if drawn<0 else 1+roundi(clampf(drawn,0,1)*254))
		var shot: Dictionary = bow.latest
		b.append(int(bow.arrows>0)|int(not shot.is_empty())<<1|int(bow.bow)<<2|tool<<3)
		if shot:
			var n := b.size()
			b.resize(n+13)
			b.encode_u8(n,shot.number&255)
			b.encode_float(n+1,shot.from.x)
			b.encode_float(n+5,shot.from.y)
			b.encode_u16(n+9,bearing(shot.way))
			b.encode_u16(n+11,clampi(roundi(shot.far*1000),0,65535))
	if g.book.moon.on or g.book.moon.left>0 or not world.pool.bathing.is_empty():
		var lit: Array = Moonlight.shown(g.book,world.pool.climbed(g.who))
		if lit:
			marks |= MOON
			var n := b.size()
			b.resize(n+6)
			b.encode_u8(n,ceili(clampf(lit[0],0,1)*255))
			b.encode_u8(n+1,roundi(clampf(lit[1],0,15.875)*8)|(128 if lit[2] else 0))
			b.encode_half(n+2,f.motion.velocity.x)
			b.encode_half(n+4,f.motion.velocity.y)
	if f.motion.storey!=0:
		marks |= FLOOR
		b.append(f.motion.storey&255)
	# A Traveller's coal is out in the lighthouse, for all to see.
	if g.book.stone or Coal.carried(g.book) and world.glass.present() and f.motion.storey==0 and f.motion.point.distance_to(world.glass.centre)<Sunglass.HALL:
		marks |= STONE
	if g.book.stone and p.ember<1.0:
		marks |= LOW
		b.append(floori(clampf(p.ember,0,1)*255))
	b.encode_u8(8,marks)
	return b

# Who somebody is, to see. Their name comes before it (looks).
static func look_of(g) -> PackedByteArray:
	var book = g.book
	var worn: Dictionary = book.worn
	var b := PackedByteArray()
	# What is in the marks' highest bit says that they have shown how they feel (emotes.gd).
	for what in [worn.Mantle,worn.Head,book.profession,worn.Shirt,worn.Pants,worn.Boots,worn.Left,worn.Right]:
		b.append(Protocol.token(what))
	var guise: Array = book.shown_guise()
	var guised: bool = guise!=Protocol.Guise.PLAIN
	# Whether they show the clothes they wear goes with who they are, and that what
	# hangs at their hip is away with their gloves (protocol.gd put_row).
	b.append(maxi(0,Protocol.BODIES.find(book.body))|(64 if book.geared and book.body not in Protocol.Wearables.VEILED else 0))
	var arm := Weapons.place(book.blade)
	b.append(int(book.hood)|(arm&1)<<1|int(Coal.dark(book))<<2|int(book.earth.mud>0)<<3|int(guised)<<4|(arm>>1&3)<<5|int(g.mood.last>0)<<7)
	b.append(Protocol.token(worn.get("Gloves",""))|(128 if book.sheathed else 0))
	if guised:
		for n in guise:
			b.append(n)
	if g.mood.last:
		b.append_array([g.mood.stays,g.mood.last,g.mood.turn,g.mood.toward&255,g.mood.toward>>8])
	# Last, with a torch in either hand: how much it still gives.
	if Protocol.TORCH in [worn.Left,worn.Right]:
		b.append(Protocol.torch_byte(book.torch_told()))
	return b

# With their number and name before it.
static func card(g) -> PackedByteArray:
	var name_bytes: PackedByteArray = g.who.to_utf8_buffer()
	var b := PackedByteArray([g.number&255,g.number>>8&255,name_bytes.size()])
	b.append_array(name_bytes)
	b.append_array(g.look)
	return b

static func beast_row(s,place: int,base: Vector2) -> PackedByteArray:
	var at: Vector2 = (s.point-base)*GRAIN
	var b := PackedByteArray()
	b.resize(10)
	b.encode_u16(0,place)
	b.encode_u16(2,clampi(roundi(at.x),0,65535))
	b.encode_u16(4,clampi(roundi(at.y),0,65535))
	b.encode_u16(6,bearing(s.facing))
	var marks := int(s.health>0)|(3 if s.alert else 2 if s.restless else 1 if s.in_egg() else 0)<<1
	for timer in 3:
		var left: float = s.flash if timer==0 else s.lunge if timer==1 else s.dead_time
		if left!=0:
			marks |= 8<<timer
			var n := b.size()
			b.resize(n+2)
			b.encode_half(n,clampf(left,-60000.0,60000.0))
	b.encode_u8(8,marks)
	b.encode_u8(9,s.form|s.pose<<4)
	return b

static func folk_row(index: int,r: Dictionary,base: Vector2) -> PackedByteArray:
	var at: Vector2 = (r.place-base)*GRAIN
	var b := PackedByteArray()
	b.resize(8)
	b.encode_u16(0,index)
	b.encode_u16(2,clampi(roundi(at.x),0,65535))
	b.encode_u16(4,clampi(roundi(at.y),0,65535))
	b.encode_u8(6,roundi(fposmod(r.heading.angle(),TAU)/TAU*256.0)%256)
	b.encode_u8(7,int(r.walking)|int(r.solid)<<1|int(r.get("seated",false))<<2|int(r.get("fallen",false))<<3|int(r.get("hurt",false))<<4|int(r.get("mending",false))<<5)
	return b

# Whether this row is due: it has changed lately, or its turn has come. was: the
# row as last told, and for how many rounds it has stood.
static func due(was: Array,row: PackedByteArray,number: int,round: int) -> bool:
	if was[0]==row:
		was[1] += 1
	else:
		was[0] = row
		was[1] = 0
	return was[1]<TWICE or (number+round)%STILL==0

static func block(key: Vector2i,people: Array,beasts: Array,folk: Array) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(7)
	b.encode_s16(0,key.x)
	b.encode_s16(2,key.y)
	b.encode_u8(4,people.size())
	b.encode_u8(5,beasts.size())
	b.encode_u8(6,folk.size())
	for row: PackedByteArray in people:
		b.append_array(row)
	for row: PackedByteArray in beasts:
		b.append_array(row)
	for row: PackedByteArray in folk:
		b.append_array(row)
	return b

# As many blocks as it takes.
static func blocks(key: Vector2i,people: Array,beasts: Array,folk: Array) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	if people.size()+beasts.size()+folk.size()<=24:
		if people or beasts or folk:
			out.append(block(key,people,beasts,folk))
		return out
	var lists := [people,beasts,folk]
	for which in 3:
		var part := []
		var size := 0
		for row: PackedByteArray in lists[which]:
			part.append(row)
			size += row.size()
			if size>=CHUNK or part.size()==255:
				out.append(block(key,part if which==0 else [],part if which==1 else [],part if which==2 else []))
				part = []
				size = 0
		if part:
			out.append(block(key,part if which==0 else [],part if which==1 else [],part if which==2 else []))
	return out

# What they look like changes with their record, with the mud on them, with a sword drawn
# or put away, and with what they do to show how they feel. And looked at once a second
# whatever happens.
static func freshen(g,round_: int):
	if g.changed or g.mood.news or (g.book.earth.mud>0)!=g.muddy or g.book.sheathed!=g.away or g.look.is_empty() or (g.number+round_)%20==0:
		g.muddy = g.book.earth.mud>0
		g.away = g.book.sheathed
		g.mood.news = false
		var look := look_of(g)
		if look!=g.look:
			g.look = look
			g.look_turn += 1
			g.sign = [g.number,g.look_turn,card(g)]

# Everything that moves, by squares, as of now.
static func board(world) -> Board:
	var out := Board.new()
	out.tick = world.tick
	out.round = world.tick/ROUND
	var news := {}                   # square -> [people, creatures, residents] that are due
	for g in world.people.values():
		if g.unseen:
			freshen(g,out.round) # for their own eyes (own_row)
			continue             # of a game master nobody sees, nobody is told (world.gd hide)
		var p: Vector2 = g.fight.motion.point
		var key := Vector2i((p/SQUARE).floor())
		var square: Square = out.squares.get(key)
		if square==null:
			square = Square.new()
			square.key = key
			out.squares[key] = square
			news[key] = [[],[],[]]
		var row := person_row(world,g,Vector2(key)*SQUARE)
		square.places.append(p)
		square.rows.append(row)
		square.weight += row.size()
		if due(g.told,row,g.number,out.round):
			news[key][0].append(row)
		if g.told_at!=Vector2.INF and g.told_at.distance_squared_to(p)>JUMP*JUMP:
			g.jumped = out.round
		g.told_at = p
		if g.jumped>out.round-TWICE:
			out.gone.append(g.number&0xFFFF)
		if g.fight.player.giving>0:
			out.givers.append(g)
		freshen(g,out.round)
		square.people.append(g.sign)
		square.roll += (g.number*8191+g.look_turn)*127+g.number
	for number in world.vanished.keys():
		if world.vanished[number]<out.round-TWICE:
			world.vanished.erase(number)
		else:
			out.gone.append(number&0xFFFF)
	var map = world.habitat.motion.map
	for i in world.habitat.roster.up:
		var s = world.habitat.actors[i]
		# Asleep is further from everybody than anybody is told of, unless they look
		# through a doorway.
		if s.asleep and map.beyond_seams(s.point,REACH-2).is_empty():
			continue
		# Not everybody who is near sees these: letter() tells each what they do.
		if (s.unseen or world.habitat.roster.sight.night) and Shun.is_one(s):
			if not s.unseen:
				out.dim.append(i)
			continue
		var key := Vector2i((s.point/SQUARE).floor())
		var square: Square = out.squares.get(key)
		if square==null:
			square = Square.new()
			square.key = key
			out.squares[key] = square
			news[key] = [[],[],[]]
		var row := beast_row(s,i,Vector2(key)*SQUARE)
		square.beast_places.append(s.point)
		square.beast_rows.append(row)
		if due(s.told,row,i,out.round):
			news[key][1].append(row)
	var ids := Protocol.resident_ids()
	for n in ids.size():
		var r: Dictionary = world.Residents.PEOPLE[ids[n]]
		if world.gathered==world.tick and not world.heeded.squares.has(Vector2i((r.place/world.heeded.width).floor())) and map.beyond_seams(r.place,REACH-2).is_empty():
			continue                 # nobody anywhere near, or beyond a doorway close by
		var key := Vector2i((r.place/SQUARE).floor())
		var square: Square = out.squares.get(key)
		if square==null:
			square = Square.new()
			square.key = key
			out.squares[key] = square
			news[key] = [[],[],[]]
		var row := folk_row(n,r,Vector2(key)*SQUARE)
		square.folk.append([r.place,row])
		if due(world.folk_told.get_or_add(n,[null,0]),row,n,out.round):
			news[key][2].append(row)
	for key: Vector2i in out.squares:
		var square: Square = out.squares[key]
		square.news = blocks(key,news[key][0],[],[])
		square.about = blocks(key,[],news[key][1],news[key][2])
		for b: PackedByteArray in square.about:
			square.about_size += b.size()
		var larger := Vector2i((Vector2(key)*SQUARE/WIDE).floor())
		var there = out.wide.get(larger)
		if there==null:
			out.wide[larger] = [square]
		else:
			there.append(square)
	out.shines = world.glass.present() and world.glass.busy()
	out.glow = world.sella_glow()
	out.piles = world.Vicinity.new(world.INTEREST)
	for n in world.drops:
		out.piles.add(world.drops[n].point,n)
	out.plain = tail(world,out,[{},{},[],0.0,[],0.0])
	return out

# What one client has been told so far. Only whoever composes for them looks at it.
class Reader:
	var seen_from := Vector2.INF     # where they saw it from the last time
	var fresh := -100                # since which round
	var knows := {}                  # whom they know -> in which clothes
	var met := {}                    # square -> its roll, when they last met everybody in it
	var strangers: Array[PackedByteArray] = []    # the cards of those they are to be introduced to

# What goes to one of them in this round, as far as the world has to say it.
class Letter:
	var reader: Reader
	var number := 0
	var eye := Vector2.ZERO
	var beyond := []                 # the same place seen from the far side of a doorway
	var asleep: Square               # and what sleeps there
	var dim: Square                  # and what of the dark they can see
	var afresh := false              # they have been somewhere else, as a small light (wisp.gd)
	var main := PackedByteArray()    # the main part, up to the blocks

static func letter(world,g,board: Board) -> Letter:
	var out := Letter.new()
	out.reader = g.reader
	out.number = g.number
	out.eye = g.eye()
	out.beyond = world.habitat.motion.map.beyond_seams(out.eye,world.DOORWAY)
	if out.beyond:
		out.asleep = asleep(world,out.beyond)
	if board.dim:
		out.dim = made_out(world,board,out.eye)
	out.afresh = g.afresh
	g.afresh = false
	out.main = main_part(world,g,board,out.beyond)
	return out

# Which squares may be in sight from anywhere in this one, nearest first, and how
# far off each lies: [square, ring]. The same for everybody who stands in it, so
# it is kept for the round.
static func around(board: Board,middle: Vector2i,kept: Dictionary) -> Array:
	var known = kept.get(middle)
	if known!=null:
		return known
	var out := []
	var steps := ceili(REACH/SQUARE)
	var low := Vector2i((Vector2(middle-Vector2i.ONE*steps)*SQUARE/WIDE).floor())
	var high := Vector2i((Vector2(middle+Vector2i.ONE*steps)*SQUARE/WIDE).floor())
	for x in range(low.x,high.x+1):
		for y in range(low.y,high.y+1):
			for square: Square in board.wide.get(Vector2i(x,y),[]):
				var off := square.key-middle
				var ring := maxi(absi(off.x),absi(off.y))
				if ring<=steps:
					out.append([square,mini(3,ring),off.length_squared()])
	if out.size()>1:
		out.sort_custom(func(a,b): return a[2]<b[2] if a[2]!=b[2] else a[0].key<b[0].key)
	kept[middle] = out
	return out

# What this traveller is told in this round: datagrams, the main one last. Whom
# they have yet to be introduced to is left in reader.strangers. kept: a
# dictionary for the round, of whoever composes.
static func compose(letter_: Letter,board: Board,kept: Dictionary) -> Array[PackedByteArray]:
	var reader := letter_.reader
	var centre := letter_.eye
	var limit := REACH*REACH
	var beyond := letter_.beyond
	# Whoever has just come, or come somewhere else, is told of everything.
	if letter_.afresh or not reader.seen_from.is_finite() or reader.seen_from.distance_squared_to(centre)>JUMP*JUMP:
		reader.fresh = board.round
	reader.seen_from = centre
	var all: bool = board.round-reader.fresh<TWICE
	var sights: Array[Square] = []
	var rings := PackedInt32Array()
	var weights := [0,0,0,0]
	var rest := 0
	var place := centre
	for turn in 1+beyond.size():
		if turn>0:
			place = beyond[turn-1]
		var middle := Vector2i((place/SQUARE).floor())
		for near: Array in around(board,middle,kept):
			var square: Square = near[0]
			var ring: int = near[1]
			if beyond and square in sights:
				continue
			if ring>1:
				# How near the nearest of it is, and how far the farthest.
				var low := Vector2(square.key)*SQUARE-place
				var x0 := maxf(0,maxf(low.x,-low.x-SQUARE))
				var y0 := maxf(0,maxf(low.y,-low.y-SQUARE))
				if x0*x0+y0*y0>limit:
					continue
				var x1 := maxf(-low.x,low.x+SQUARE)
				var y1 := maxf(-low.y,low.y+SQUARE)
				if x1*x1+y1*y1>limit:
					square = across(square,place,limit)
			if square.people and reader.met.get(square.key)!=square.roll:
				if square.roll:
					reader.met[square.key] = square.roll
				meet(reader,letter_.number,square.people)
			sights.append(square)
			rings.append(ring)
			weights[ring] += square.weight
			rest += square.about_size
	if letter_.asleep:
		sights.append(letter_.asleep)
		rings.append(0)
	if letter_.dim:
		sights.append(letter_.dim)
		rings.append(0)
		rest += letter_.dim.about_size
	var crowded := 0
	while crowded<PACES.size()-1:
		var p: Array = PACES[crowded]
		if weights[0]/p[0]+weights[1]/p[1]+weights[2]/p[2]+weights[3]/p[3]+rest<=BUDGET:
			break
		crowded += 1
	var paces: Array = PACES[crowded]
	var main := letter_.main
	main.encode_u8(6,crowded)
	var spare: Array[PackedByteArray] = []     # what did not fit into the main part
	for i in sights.size():
		var square := sights[i]
		var pace: int = paces[rings[i]]
		if square.weight>0:
			if pace==1 or all:
				for b: PackedByteArray in whole_of(square,kept)[0] if all else square.news:
					put(main,b,spare)
			else:
				# So that not all of a ring comes in the same round.
				var phase: int = square.key.x*7+square.key.y*13+board.round
				var whole: Array = whole_of(square,kept)[0]
				for k in whole.size():
					if posmod(phase+k,pace)==0:
						put(main,whole[k],spare)
		for b: PackedByteArray in whole_of(square,kept)[1] if all else square.about:
			put(main,b,spare)
	var parts: Array[PackedByteArray] = []
	if spare:
		var part := head(board,crowded)
		for b: PackedByteArray in spare:
			if part.size()+b.size()>Protocol.DATAGRAM:
				parts.append(part)
				part = head(board,crowded)
			part.append_array(b)
		parts.append(part)
	parts.append(main)
	if reader.met.size()>400:
		reader.met.clear()
	return parts

# All the people in a square, or all the rest: [blocks of the one, of the other].
static func whole_of(square: Square,kept: Dictionary) -> Array:
	if square.whole!=null:
		return [square.whole,square.about_whole]
	var known = kept.get(square)
	if known==null:
		known = [blocks(square.key,square.rows,[],[]),blocks(square.key,[],square.beast_rows,square.folk.map(func(f): return f[1]))]
		kept[square] = known
	return known

static func put(main: PackedByteArray,b: PackedByteArray,spare: Array[PackedByteArray]):
	if main.size()+b.size()<=Protocol.DATAGRAM:
		main.append_array(b)
	else:
		spare.append(b)

# A square that lies across the line: only those on this side of it. It has no
# roll, for who is on this side changes with whoever looks.
static func across(square: Square,place: Vector2,limit: float) -> Square:
	var out := Square.new()
	out.key = square.key
	for i in square.people.size():
		if square.places[i].distance_squared_to(place)<=limit:
			out.people.append(square.people[i])
			out.rows.append(square.rows[i])
			out.weight += square.rows[i].size()
	for i in square.beast_rows.size():
		if square.beast_places[i].distance_squared_to(place)<=limit:
			out.beast_rows.append(square.beast_rows[i])
	var folk := []
	for f in square.folk:
		if f[0].distance_squared_to(place)<=limit:
			folk.append(f[1])
	if out.people:
		out.news = blocks(out.key,out.rows,[],[])
	if out.beast_rows or folk:
		out.about = blocks(out.key,[],out.beast_rows,folk)
		for b: PackedByteArray in out.about:
			out.about_size += b.size()
	out.whole = out.news
	out.about_whole = out.about
	return out

# Whatever sleeps on the far side of a doorway is up for nobody, but to be seen.
static func asleep(world,beyond: Array) -> Square:
	var rows := {}
	for place: Vector2 in beyond:
		for i in world.habitat.abed(place,REACH):
			var s = world.habitat.actors[i]
			if not s.settled or s.unplaced:
				world.habitat.settle(s)
			if s.point.distance_squared_to(place)<=REACH*REACH:
				var key := Vector2i((s.point/SQUARE).floor())
				rows.get_or_add(key,[]).append(beast_row(s,i,Vector2(key)*SQUARE))
	var out := Square.new()
	for key in rows:
		out.about.append_array(blocks(key,[],rows[key],[]))
	out.whole = out.news
	out.about_whole = out.about
	return out

# What this one can make out in the dark (shun.gd).
static func made_out(world,board: Board,eye: Vector2) -> Square:
	var rows := {}
	for i in board.dim:
		var s = world.habitat.actors[i]
		if s.point.distance_squared_to(eye)<=REACH*REACH and Shun.shown(s,eye,world.habitat.roster.sight):
			var key := Vector2i((s.point/SQUARE).floor())
			rows.get_or_add(key,[]).append(beast_row(s,i,Vector2(key)*SQUARE))
	if not rows:
		return null
	var out := Square.new()
	for key in rows:
		out.about.append_array(blocks(key,[],rows[key],[]))
	for b: PackedByteArray in out.about:
		out.about_size += b.size()
	out.whole = out.news
	out.about_whole = out.about
	return out

# Introduce whoever they have not met, or not in these clothes.
static func meet(reader: Reader,me: int,people: Array):
	for other: Array in people:
		if reader.knows.get(other[0])!=other[1]:
			reader.knows[other[0]] = other[1]
			if other[0]!=me:
				reader.strangers.append(other[2])

# The introductions, reliably sent.
static func looks(cards: Array) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var b := PackedByteArray([Protocol.S_LOOKS])
	for card: PackedByteArray in cards:
		if b.size()+card.size()>Protocol.DATAGRAM:
			out.append(b)
			b = PackedByteArray([Protocol.S_LOOKS])
		b.append_array(card)
	out.append(b)
	return out

# Rounds that may go by, at that pace, before something is told of again.
static func patience(pace: int) -> int:
	return maxi(STILL,PACES[mini(pace,PACES.size()-1)][3])

static func head(board: Board,pace: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(7)
	b.encode_u8(0,Protocol.S_PICTURE)
	b.encode_u32(1,board.tick)
	b.encode_u8(5,0)
	b.encode_u8(6,pace)
	return b

static func main_part(world,g,board: Board,beyond: Array) -> PackedByteArray:
	var row := own_row(world,g)
	var b := PackedByteArray()
	b.resize(10)
	b.encode_u8(0,Protocol.S_PICTURE)
	b.encode_u32(1,board.tick)
	b.encode_u8(5,1)
	b.encode_u8(6,0)                 # how crowded, which compose finds out
	b.encode_u16(7,g.number&0xFFFF)
	b.encode_u8(9,row.size())
	b.append_array(row)
	b.append(0)
	if board.givers:
		var me: int = g.fight.get_instance_id()
		var count_at := b.size()-1
		for giver in board.givers:
			if giver.fight.player.given_to==me:
				b.append(giver.number&255)
				b.append(giver.number>>8&255)
				b[count_at] += 1
	var extras := []
	if board.shines or world.pool.eggs>0 or world.adrift or world.strays.out or world.beckon and world.beckon.seen(g.eye(),world.reach_of(g)) or world.sunfire.high>0 or world.upper.told(g.eye())>0 or world.drops and (beyond or board.piles.at(g.eye())):
		extras = world.extras(g,board.piles)
	b.append_array(tail(world,board,extras) if extras else board.plain)
	return b

# The same bytes as Protocol.put_row of world.row_of (tests/picture.gd), without
# going through forty values first. g.look is as of this round (board).
static func own_row(world,g) -> PackedByteArray:
	var f = g.fight
	var p = f.player
	var bow = f.archery
	var look: PackedByteArray = g.look
	var b := PackedByteArray()
	b.resize(86)
	b.encode_float(0,f.motion.point.x)
	b.encode_float(4,f.motion.point.y)
	b.encode_float(8,f.motion.velocity.x)
	b.encode_float(12,f.motion.velocity.y)
	b.encode_float(16,p.facing.x)
	b.encode_float(20,p.facing.y)
	b.encode_float(24,p.health)
	b.encode_float(28,p.balance)
	b.encode_float(32,p.cooldown)
	b.encode_float(36,p.swing_direction.x)
	b.encode_float(40,p.swing_direction.y)
	b.encode_float(44,p.flash)
	b.encode_float(48,p.spirit)
	b.encode_float(52,p.vitality)
	b.encode_float(56,p.fall)
	b.encode_float(60,p.mending)
	var marks := look[9]
	var lit: Array = Moonlight.shown(g.book,world.pool.climbed(g.who)) if g.book.moon.on or g.book.moon.left>0 or world.pool.bathing else []
	var giving: bool = p.giving>0
	b.encode_u8(64,int(p.exhausted)|int(g.tending)<<1|int(g.book.stone)<<2|int(f.care.self_active)<<3|(marks&1)<<4|int(bow.bow)<<5|(marks>>1&1)<<7)
	b.encode_u8(65,look[0]|(128 if lit else 0))
	b.encode_u8(66,look[1]|(128 if giving else 0))
	b.encode_u8(67,look[2]|(marks>>2&1)<<7)
	b.encode_u8(68,look[3])
	b.encode_u8(69,look[4]|(marks>>3&1)<<7)
	var low: bool = g.book.stone and p.ember<1.0
	b.encode_u8(70,look[5]|(128 if low else 0))
	b.encode_u8(71,look[10])
	b.encode_u32(72,g.simulated)
	b.encode_u32(76,f.engaged.id if f.engaged and world.place_of(f.engaged)>=0 else 0)
	var guised := marks&16!=0
	b.encode_u8(80,look[8]|(128 if guised else 0))
	b.encode_s8(81,f.motion.storey)
	b.encode_u8(82,look[6]|(marks>>5&1)<<7)
	b.encode_u8(83,look[7]|(marks>>6&1)<<7)
	var drawn: float = bow.shown() if bow.bow else -1.0
	b.encode_u8(84,0 if drawn<0 else 1+roundi(clampf(drawn,0,1)*254))
	b.encode_u8(85,clampi(bow.arrows,0,255))
	# One's own shot is not told: they have seen it (world.gd row_of).
	if guised:
		b.append_array(look.slice(11,11+Protocol.Guise.FIELDS.size()))
	if lit:
		b.append(ceili(clampf(lit[0],0,1)*255))
		b.append(roundi(clampf(lit[1],0,15.875)*8)|(128 if lit[2] else 0))
	if giving:
		b.append(p.beats)
	if low:
		b.append(floori(clampf(p.ember,0,1)*255))
	if Protocol.TORCH in [g.book.worn.Left,g.book.worn.Right]:
		b.append(look[-1])
	b.append(Loan.shown(g.book)|Tools.place(p.tool)<<3)
	return b

# What there is besides, the same for most. extras: piles, finds, glass, eggs,
# lights and the company's fire, as in the frame that world.gd snapshot makes.
static func tail(world,board: Board,extras: Array) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_float(board.glow)
	s.put_u8(mini(255,board.gone.size()))
	for i in mini(255,board.gone.size()):
		s.put_u16(board.gone[i])
	s.put_u8(int(world.lagoon.open))
	s.put_float(world.clock.hour)
	s.put_float(world.clock.moon)
	Protocol.put_piles(s,extras[0])
	Protocol.put_finds(s,extras[1])
	Protocol.put_glass(s,extras[2],extras[3],extras[5])
	s.put_u8(mini(63,extras[4].size()))
	if extras[4]:
		Protocol.put_lights(s,extras[4].slice(0,63),[])
	return s.data_array
