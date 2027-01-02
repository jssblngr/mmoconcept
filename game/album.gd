extends RefCounted

# What a client has been told of whoever and whatever is about, and still holds
# true (picture.gd, which also says how it is written). Gives the same frame as
# protocol.gd decode_snapshot, whatever came in this round and whatever before:
# a sixteenth thing in it says who was told of since the last one, and every how
# many rounds they are told of just now.
const Picture = preload("res://picture.gd")
const Protocol = preload("res://protocol.gd")

var looks := {}                  # number -> [name, a row with only the look filled in]
var people := {}                 # number -> [tick, row]
var folk := {}                   # index -> [tick, row]
var beasts := PackedFloat32Array()
var present := PackedByteArray()
var shown := {}                  # place in the roster -> tick
var fresh := {}                  # names told of since the last frame -> every how many rounds
var newest := -1
var own := -1                    # this client's traveller's number
var middle := Vector2i.ZERO      # the square this client's traveller is in
var paces: Array = Picture.PACES[0]

func clear():
	looks.clear()
	people.clear()
	folk.clear()
	shown.clear()
	fresh.clear()
	present.fill(0)
	newest = -1

# Whose number that is, "" for nobody one knows of.
func called(number: int,who: String) -> String:
	return who if number==own and number>=0 else looks[number][0] if looks.has(number) else ""

# And the number of somebody by name, or -1.
func number_of(who: String) -> int:
	for number in looks:
		if looks[number][0]==who and people.has(number):
			return number
	return -1

func learn(bytes: PackedByteArray):
	var s := StreamPeerBuffer.new()
	s.data_array = bytes
	s.get_u8()
	while s.get_available_bytes()>4:
		var number := s.get_u16()
		var who: String = s.get_data(s.get_u8())[1].get_string_from_utf8()
		looks[number] = [who,read_look(s)]
		# Changed clothes show at once, though they stand still.
		if people.has(number):
			var row: Array = people[number][1].duplicate()
			put_on(row,looks[number][1])
			people[number][1] = row
			fresh[who] = 1

# Any part. Nothing, or the frame when it was the main one. places: where each
# creature stands in this client's roster, by id. who: whose client this is.
func take(bytes: PackedByteArray,places: Dictionary,who: String) -> Array:
	var count := places.size()
	var s := StreamPeerBuffer.new()
	s.data_array = bytes
	s.get_u8()
	var tick := s.get_u32()
	if tick<newest:
		return []
	if present.size()!=count:
		present.resize(count)
		present.fill(0)
		beasts.resize(count*Protocol.BEAST)
		shown.clear()
	var main := s.get_u8()&1!=0
	var crowded := s.get_u8()
	var patience := Picture.patience(crowded)*Picture.ROUND*3
	paces = Picture.PACES[mini(crowded,Picture.PACES.size()-1)]
	var mine := -1
	var row := []
	var to_me := []
	var frame := []
	if main:
		newest = tick
		mine = s.get_u16()
		own = mine
		s.get_u8()
		row = Protocol.get_row(s,places)
		middle = Vector2i((row[0]/Picture.SQUARE).floor())
		for i in s.get_u8():
			to_me.append(s.get_u16())
		var glow := s.get_float()
		for i in s.get_u8():
			var number := s.get_u16()
			if people.has(number) and people[number][0]<tick:
				people.erase(number)
		var way := s.get_u8()==1
		var hour := s.get_float()
		var moon := s.get_float()
		var piles := Protocol.get_piles(s)
		var finds := Protocol.get_finds(s,piles)
		var glass := Protocol.get_glass(s)
		var lights := {}
		if s.get_u8()>0:
			lights = {"lights":Protocol.get_light_rows(s,s.get_u8())}
		if glass[2]>0:
			lights.hearth = glass[2]
		frame = [tick,{},beasts,piles,glow,present,way,hour,[],moon,finds,[],glass[0],glass[1],lights,{}]
	while s.get_available_bytes()>=7:
		read_block(s,tick,mine)
	if not main:
		return []
	frame[1][who] = row
	for number in people.keys():
		if people[number][0]<tick-patience or number==mine:
			people.erase(number)
			continue
		var there: Array = people[number][1]
		if looks.has(number):
			frame[1][looks[number][0]] = there
		if there[37]>0 or number in to_me:
			there[37] = 2 if number in to_me else 1 if there[37]>0 else 0
	for n in folk.keys():
		if folk[n][0]<tick-patience:
			folk.erase(n)
		else:
			frame[8].append(folk[n][1])
	for place in shown.keys():
		if shown[place]<tick-patience:
			shown.erase(place)
			present[place] = 0
	frame[11] = shown.keys()
	frame[11].sort()
	frame[15] = fresh
	fresh = {}
	return frame

func read_block(s: StreamPeerBuffer,tick: int,mine: int):
	var key := Vector2i(s.get_16(),0)
	key.y = s.get_16()
	var base := Vector2(key)*Picture.SQUARE
	# As the server reckons it. Beyond a doorway nothing is told less often.
	var ring := maxi(absi(key.x-middle.x),absi(key.y-middle.y))
	var every: int = paces[mini(ring,3)] if ring<=4 else 1
	var many := s.get_u8()
	var creatures := s.get_u8()
	var residents := s.get_u8()
	for i in many:
		var number := s.get_u16()
		var row := read_person(s,base)
		if number==mine:
			continue
		var look = looks.get(number)
		if look:
			put_on(row,look[1])
			fresh[look[0]] = every
			people[number] = [tick,row]
	for i in creatures:
		var place := s.get_u16()
		var at := base+Vector2(s.get_u16(),s.get_u16())/Picture.GRAIN
		var facing := Picture.way_of(s.get_u16())
		var marks := s.get_u8()
		var kind := s.get_u8()
		var n := place*Protocol.BEAST
		var known := place<present.size()
		if known:
			beasts[n] = at.x
			beasts[n+1] = at.y
			beasts[n+2] = facing.x
			beasts[n+3] = facing.y
			beasts[n+4] = marks&1
			beasts[n+5] = Protocol.BEARINGS[marks>>1&3]
			beasts[n+9] = kind&15
			beasts[n+10] = kind>>4
			present[place] = 1
			shown[place] = tick
		for timer in 3:
			var left := s.get_half() if marks&(8<<timer) else 0.0
			if known:
				beasts[n+6+timer] = left
	for i in residents:
		var n := s.get_u16()
		var at := base+Vector2(s.get_u16(),s.get_u16())/Picture.GRAIN
		var facing := Vector2.from_angle(s.get_u8()/256.0*TAU)
		var marks := s.get_u8()
		var ids := Protocol.resident_ids()
		if n<ids.size():
			folk[n] = [tick,[ids[n],at,facing,marks&1!=0,marks&2!=0,marks&4!=0,marks&8!=0,marks&16!=0,marks&32!=0]]

static func read_person(s: StreamPeerBuffer,base: Vector2) -> Array:
	var row := []
	row.resize(48)
	row[0] = base+Vector2(s.get_u16(),s.get_u16())/Picture.GRAIN
	row[1] = Vector2.ZERO
	row[2] = Picture.way_of(s.get_u16())
	var marks := s.get_u8()
	row[3] = 100.0
	row[4] = 100.0
	row[14] = 100.0
	row[17] = 100.0
	row[19] = 0.0
	row[8] = false
	if marks&Picture.BODY:
		row[3] = s.get_u8()/2.55
		row[4] = s.get_u8()/2.55
		row[14] = s.get_u8()/2.55
		var state := s.get_u8()
		row[19] = float(state&15)
		row[8] = state&16!=0
	row[5] = 0.0
	row[6] = Vector2.ZERO
	row[7] = 0.0
	if marks&Picture.BLOW:
		row[5] = s.get_half()
		row[6] = Picture.way_of(s.get_u16())
		row[7] = s.get_half()
	row[20] = 0.0
	row[37] = 0
	row[38] = 0
	row[18] = false
	row[13] = false
	row[45] = 0
	if marks&Picture.CARE:
		row[20] = s.get_half()
		var doing := s.get_u8()
		row[37] = doing&1
		row[18] = doing&2!=0
		row[13] = doing&4!=0
		row[45] = doing>>3&7
		row[38] = s.get_u8()
	row[29] = false
	row[30] = -1.0
	row[31] = 0
	row[32] = []
	row[46] = 0
	if marks&Picture.BOW:
		var drawn := s.get_u8()
		row[30] = (drawn-1)/254.0 if drawn else -1.0
		var has := s.get_u8()
		row[31] = has&1
		row[29] = has&4!=0
		row[46] = has>>3&31
		if has&2:
			row[32] = [s.get_u8(),Vector2(s.get_float(),s.get_float()),Picture.way_of(s.get_u16()),s.get_u16()/1000.0]
	row[36] = []
	if marks&Picture.MOON:
		var level := s.get_u8()/255.0
		var reach := s.get_u8()
		row[36] = [level,(reach&127)*.125,reach&128!=0]
		row[1] = Vector2(s.get_half(),s.get_half())
	row[26] = s.get_8() if marks&Picture.FLOOR else 0
	row[16] = marks&Picture.STONE!=0
	row[40] = s.get_u8()/255.0 if marks&Picture.LOW else 1.0
	row[11] = 0
	row[12] = -1
	return row

static func read_look(s: StreamPeerBuffer) -> Array:
	var row := []
	row.resize(48)
	for k in [9,10,15,21,22,23,27,28]:
		var n := s.get_u8()
		row[k] = Protocol.STRINGS[n] if n<Protocol.STRINGS.size() else ""
	var body := s.get_u8()
	row[41] = body&64!=0
	body &= 63
	row[25] = Protocol.BODIES[body] if body<Protocol.BODIES.size() else Protocol.BODIES[0]
	var marks := s.get_u8()
	row[24] = marks&1!=0
	row[33] = marks>>1&1|(marks>>5&3)<<1
	row[35] = marks&4!=0
	row[39] = marks&8!=0
	var gloves := s.get_u8()
	row[42] = gloves&128!=0
	gloves &= 127
	row[43] = Protocol.STRINGS[gloves] if gloves<Protocol.STRINGS.size() else ""
	row[34] = Protocol.Guise.PLAIN
	if marks&16:
		var numbers := []
		for i in Protocol.Guise.FIELDS.size():
			numbers.append(s.get_u8())
		row[34] = Protocol.Guise.tidy(row[25],numbers)
	row[47] = [s.get_u8(),s.get_u8(),s.get_u8(),s.get_u16()] if marks&128 else []
	row[44] = Protocol.torch_from(s.get_u8()) if Protocol.TORCH in [row[27],row[28]] else 0.0
	return row

const LOOK := [9,10,15,21,22,23,24,25,27,28,33,34,35,39,41,42,43,44,47]
static func put_on(row: Array,look: Array):
	for k in LOOK:
		row[k] = look[k]
