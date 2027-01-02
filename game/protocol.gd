extends RefCounted

# Shared wire contract between client and dedicated server.
# Clients are untrusted: everything they send is small, typed and bounded.
# The server is trusted by its pinned DTLS certificate, so its replies use
# Godot Variant encoding (objects are never decoded) except for snapshots,
# which are packed by hand to stay well under one ENet fragment.

const PROTOCOL := 112
const DEFAULT_PORT := 32732
# A server for many has more than one way in, on the ports after its first
# (server/doors.gd). "door" in the welcome is the port of another where there is
# more room: come in there, and say in the hello that you were sent.
const MOST_DOORS := 16
const CERT_NAME := "kettlewick-server"
const MAX_AUTH_BYTES := 2048
const MAX_CLIENT_BYTES := 1024

# Client to server. The first byte of every packet selects the message.
const C_STEER := 1
const C_JSON := 2
# Server to client.
const S_SNAPSHOT := 101
const S_RECORD := 102
const S_HEAR := 103
const S_CHARACTERS := 104
const S_CLOSE := 105
# {names, out, in, friends}: who is online, shares each way, and (0.47) the
# account's own friends list, away or not. Never a place, Health or path. On coming
# in and when asked. In between S_CAME and S_SHARES say what has changed.
const S_ROSTER := 106
const S_NOTICE := 107
const S_ENTERED := 108
# A resident speaking aloud nearby (0.43): [resident id, line].
const S_MURMUR := 109
# What is being done nearby (making/hands.gd): works in sight and one's own.
const S_WORK := 110
# This traveller is still at sea (0.58): {name, voyage, hour, moon}. The passage is
# played on their own machine; "passage" messages say how far they are and "land"
# ends it. The hour is the world's, which is what they wake to in port.
const S_VOYAGE := 111
# The weather (0.59): the bytes of weather.gd pack(), as they are. The same for
# everyone, every couple of seconds. Clients draw it and walk by it, and never
# work any of it out.
const S_WEATHER := 112
# Paths trodden in the snow about this traveller (0.59): the bytes of trails.gd
# pack(), only what has changed since they were last told.
const S_TRAILS := 113
# The bytes of new_stars.gd pack(), all of them, on arrival and when they change.
# Places and times: never add anything that says more.
const S_SKY := 114
# What is about and moves (picture.gd), and who and in what clothes (its looks).
# S_SNAPSHOT is left to whoever is a small light (wisp.gd).
const S_PICTURE := 115
const S_LOOKS := 116
# [came, went]: names, everybody's in half a second (0.87).
const S_CAME := 117
# [out, in]: this traveller's own shares, whenever they change (0.87).
const S_SHARES := 118
# Where somebody was dragged, as far as it shows from here: the bytes of furrows.gd
# pack(), all of them, twice a second while there are any, and once with none.
const S_FURROWS := 119
# Whoever walks with this traveller and does as they are told, whenever anything about
# it changes (0.102, server/lucid.gd told, client orders.gd): for each [the name they go
# by here, what they are called, their order, seconds they are still led, seconds until
# they can be led again, the orders they know, seconds until they go because the friend is
# awake or -1, and how many there were of those to begin with (0.104)].
const S_ORDERS := 120
# Which of their friends lie fallow (fallow.gd), and how many travellers in all: as somebody
# comes in, and as it changes (0.105).
const S_FALLOW := 121
# To a game master only: that they are one, and what they have switched on (0.110,
# server/gm.gd state). {} once they are one no more. Nobody else is ever sent it.
const S_GM := 122

const CH_RELIABLE := 0
const CH_STEER := 1
const CH_SNAPSHOT := 2
const CH_WORK := 3

# The most one message may hold and still go out as a single datagram. ENet cuts
# an unreliable message above 1363 bytes in two (its MTU is 1392 before DTLS, less
# its own headers and a byte of Godot's), and it is lost if either half is. This
# stays a little below. Godot sends each message off by itself, so no two ever
# share a datagram, however small. tests/hands.gd measures both.
const DATAGRAM := 1350
# A game master sends everybody near them somewhere (server/gm.gd near): who that is in
# what they ask for, and how near, in metres.
const NEAR_ME := "*"
const NEAR := 15.0
# How long a game master can have somebody shut in the gaol (server/gaol.gd), in minutes.
# For longer there is the host's own console.
const GAOL := [30,120,1440]

# Client and server must hold the same workshop tiles (world/baked). The
# hello carries this digest and the server refuses a different one.
static func map_digest() -> String:
	return preload("res://world/map.gd").shared().digest

static func version() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version",""))
	return v if v else "0.39.0"

# Whether a game of that version and this one may play together. The last number is for what
# only one side needs to know of, so a phone that waits for Apple isn't shut out by it. What
# both have to agree on raises PROTOCOL, and that takes a new middle number (tools/release.py
# sees to it).
static func together(theirs: String) -> bool:
	var a := theirs.split(".")
	var b := version().split(".")
	return a.size()==3 and b.size()==3 and a[0]==b[0] and a[1]==b[1] and a[2].is_valid_int()

# People and things go over the wire as places in a list (resident_ids, item_ids). So two
# versions that aren't the same may only play together if their lists are.
static func lists() -> String:
	return (",".join(resident_ids())+"/"+",".join(item_ids())).sha256_text().left(16)

# Godot's PEM export ends in a NUL byte. Keep pins and comparisons clean.
static func clean_pem(text: String) -> String:
	return text.replace(char(0xFFFD),"").strip_edges()

static func pem(cert: X509Certificate) -> String:
	return clean_pem(cert.save_to_string())

# Item and profession tables for packed rows. Append only.
const BODIES: Array = preload("res://wardrobe.gd").BODIES
const Guise = preload("res://guise.gd")
# Whatever else can be worn for all to see comes after these, in the order of data/items.json.
const Torch = preload("res://torch.gd")
const TORCH := Torch.ITEM
static var STRINGS: Array = CODES+Wearables.ITEMS.keys().filter(func(id): return Wearables.SEEN.has(Wearables.ITEMS[id].slot) and id not in CODES)
const Wearables = preload("res://wardrobe.gd")
const CODES := ["","flax","white","rust","slate","oat","hide","surf","ember","fern","dusk","tide","crown","npc","Traveller","Fighter","Healer","torch"]

# While the right button or Space is held (archery.gd) the heading is where the
# cursor is, and pull how far off, 0 to 1. let_go counts the times the string
# was let go, so that a shot is never lost with the one packet that told of it.
# leads: it is not they who go there but the lucid they lead (server/lucid.gd). They
# stand still themselves, and nobody aims meanwhile.
static func steer_bytes(seq: int,heading: Vector2,active: bool,aiming:=false,pull:=0.0,let_go:=0,leads:=false) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(16)
	b.encode_u8(0,C_STEER)
	b.encode_u32(1,seq)
	b.encode_float(5,heading.x)
	b.encode_float(9,heading.y)
	b.encode_u8(13,int(active)|(4 if leads else int(aiming)<<1))
	b.encode_u8(14,roundi(clampf(pull,0,1)*255))
	b.encode_u8(15,let_go&255)
	return b

# Returns [seq, heading, active, [aiming, pull, times let go], leads] or [] when
# malformed.
static func read_steer(b: PackedByteArray) -> Array:
	if b.size()!=16:
		return []
	var heading := Vector2(b.decode_float(5),b.decode_float(9))
	if not heading.is_finite() or heading.length_squared()>1.001 or b[13]>5:
		return []
	return [b.decode_u32(1),heading,b[13]&1!=0,[b[13]&2!=0,b[14]/255.0,int(b[15])],b[13]&4!=0]

static func json_bytes(message: Array) -> PackedByteArray:
	var b := PackedByteArray([C_JSON])
	b.append_array(JSON.stringify(message).to_utf8_buffer())
	return b

# A JSON array whose first element names the operation, or [] when malformed.
static func read_json(b: PackedByteArray,limit:=MAX_CLIENT_BYTES) -> Array:
	if b.size()<3 or b.size()>limit:
		return []
	var parser := JSON.new()
	var body := b.slice(1)
	if not utf8_ok(body) or parser.parse(body.get_string_from_utf8())!=OK:
		return []
	var data = parser.data
	if not data is Array or data.is_empty() or not data[0] is String or data.size()>6:
		return []
	for value in data:
		if not (value is String or value is float or value is bool):
			return []
		if value is String and value.length()>200:
			return []
	return data

static func auth_bytes(message: Dictionary) -> PackedByteArray:
	return JSON.stringify(message).to_utf8_buffer()

# Strict UTF-8 check, so hostile bytes are refused without engine log noise.
static func utf8_ok(b: PackedByteArray) -> bool:
	var i := 0
	var n := b.size()
	while i<n:
		var c := b[i]
		var extra := 0
		var low := 0
		if c<0x80:
			i += 1
			continue
		elif c>=0xC2 and c<=0xDF:
			extra = 1; low = 0x80
		elif c>=0xE0 and c<=0xEF:
			extra = 2; low = 0x800
		elif c>=0xF0 and c<=0xF4:
			extra = 3; low = 0x10000
		else:
			return false
		if i+extra>=n:
			return false
		var code := c&(0x3F>>extra)
		for k in range(1,extra+1):
			if b[i+k]&0xC0!=0x80:
				return false
			code = (code<<6)|(b[i+k]&0x3F)
		if code<low or code>0x10FFFF or (code>=0xD800 and code<=0xDFFF):
			return false
		i += extra+1
	return true

static func read_auth(b: PackedByteArray) -> Dictionary:
	if b.size()<2 or b.size()>MAX_AUTH_BYTES or b[0]!=0x7B or not utf8_ok(b):
		return {}
	var parser := JSON.new()
	if parser.parse(b.get_string_from_utf8())!=OK or not parser.data is Dictionary:
		return {}
	for key in parser.data:
		var value = parser.data[key]
		if not key is String or not (value is String or value is float or value is bool):
			return {}
		if value is String and value.length()>1600:
			return {}
	return parser.data

static func message(kind: int,payload) -> PackedByteArray:
	var b := PackedByteArray([kind])
	b.append_array(var_to_bytes(payload))
	return b

static func read_message(b: PackedByteArray):
	if b.size()<2:
		return null
	return bytes_to_var(b.slice(1))

static func token(code: String) -> int:
	return maxi(0,STRINGS.find(code))

# Snapshot layout, little endian:
# u8 kind, u32 tick, f32 sella glow, u8 players { u8 name length, name, row },
# u16 creatures { u32 creature id, 21 bytes (put_beast) }, u8 piles { u32 serial, 2 × f32 },
# u8 whether there is a way over the lagoon (lagoon.gd), f32 hour, f32 moon, u8 residents { u8 index, 2 × f32, u8 heading, u8 flags },
# u8 finds { u32 serial of its pile, u8 item, u8 state, u8 seconds, u8 hands } (0.49.1, server/draw.gd),
# u8 whether the lighthouse's glass is at work, and if so { u8 strength, u16 glass, u16 gleam,
# u16 how far the light has crept, u8 heat, u8 flash } (0.62, sunglass.gd state). The
# second bit of that u8 says that a u8 follows, how bright the eggs in the pool on
# the hill are (moonpool.gd), and the third for the company's fire (sunfire.gd). A row whose first name has its highest bit set ends in
# { u8 how far up them the Moon's light stands, u8 how far it reaches in 10 cm }.
# A row keeps the 37-field array contract used by Prediction and Companion.
# The body is one u8 index into Wardrobe.BODIES, followed by a signed storey
# byte and what is in the left and right hands (0.46), then (0.57) how far a
# bow is drawn, the arrows left, and for a moment after a shot where it left
# from, which way and how far it was sent. Which weapon
# they carry (0.83) is a bit of the flags and the highest bit of each hand. A Healer giving
# their own Health (0.68) has one more byte at the very end, the count of
# heartbeats it has taken. Creatures
# travel by their stable id (encounter.gd), never by their place in the
# roster; roster is the server's creature list, to look the ids up.
# Last, and only when somebody near is a small light (wisp.gd) or the viewer is
# one: u8 lights { u8 number, 3 bytes: where, seen from the viewer }, and for
# whoever is one { 2 x f32 where they lie, i8 storey, 7 bytes: the squares they
# know round about, u32 which hidden places they have found, u8 settlements they have been to { u8 which, u8 direction, u8 brightness } }. Nothing in it says whose a light is.
# Numbers per creature: Encounter.Creature.WIDTH (the last two are its variant and pose).
const BEAST := 11

# packed: what has been written for somebody else already in this round of
# sending (world.gd Look). The bytes come out the same with it or without.
static func encode_snapshot(frame: Array,roster: Array,packed := {}) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u8(S_SNAPSHOT)
	s.put_u32(frame[0])
	s.put_float(frame[4])
	s.put_u8(frame[1].size())
	var players: Dictionary = frame[1]
	var written: Dictionary = packed.get("rows",{})
	for who in players:
		var row: Array = players[who]
		var ready = written.get(who)
		if ready and is_same(ready[0],row):
			s.put_data(ready[1])
			continue
		var from := s.get_position()
		var name_bytes: PackedByteArray = who.to_utf8_buffer()
		s.put_u8(name_bytes.size())
		s.put_data(name_bytes)
		put_row(s,row,roster)
		if packed:
			written[who] = [row,s.data_array.slice(from)]
	var present: PackedByteArray = frame[5] if frame.size()>5 else PackedByteArray()
	var beasts: PackedFloat32Array = frame[2]
	var count := beasts.size()/BEAST
	var shown: Array = frame[11] if frame.size()>11 else []
	if frame.size()<=11:
		for i in count:
			if present.is_empty() or present[i]:
				shown.append(i)
	s.put_u16(shown.size())
	for i in shown:
		if packed:
			var beast = packed.beasts.get(i)
			if beast==null:
				var apart := StreamPeerBuffer.new()
				var fields := PackedFloat32Array()
				fields.resize(BEAST)
				roster[i].pack_into(fields,0)
				apart.put_u32(roster[i].id)
				put_beast(apart,fields,0)
				beast = apart.data_array
				packed.beasts[i] = beast
			s.put_data(beast)
			continue
		s.put_u32(roster[i].id)
		put_beast(s,beasts,i*BEAST)
	put_piles(s,frame[3])
	s.put_u8(int(frame.size()>6 and frame[6]))
	# The hour, the moon's age in days (0.46), and the residents near enough to see (0.43): their place in
	# the sorted list of ids, where they are, which way they face, and
	# whether they walk, stand in the way, sit, lie fallen, are hurt or are being
	# mended (the last three only for Barrow, coach.gd).
	var folk: Array = frame[8] if frame.size()>8 else []
	var ids := resident_ids()
	s.put_float(frame[7] if frame.size()>7 else 16.0)
	s.put_float(frame[9] if frame.size()>9 else 14.0)
	s.put_u8(folk.size())
	for r in folk:
		var known = packed.folk.get(r[0]) if packed else null
		if known:
			s.put_data(known)
			continue
		var began := s.get_position()
		s.put_u16(ids.find(r[0]))
		s.put_float(r[1].x)
		s.put_float(r[1].y)
		s.put_u8(roundi(fposmod(r[2].angle(),TAU)/TAU*256.0)%256)
		var marks := int(r[3])
		for k in range(4,r.size()):
			marks |= int(r[k])<<(k-3)
		s.put_u8(marks)
		if packed:
			packed.folk[r[0]] = s.data_array.slice(began)
	put_finds(s,frame[10] if frame.size()>10 else {})
	var wisps: Dictionary = frame[14] if frame.size()>14 else {}
	put_glass(s,frame[12] if frame.size()>12 else [],frame[13] if frame.size()>13 else 0.0,wisps.get("hearth",0.0))
	if wisps.get("lights",[]) or wisps.has("own"):
		put_lights(s,wisps.lights,wisps.get("own",[]))
	return s.data_array

# Parts of it that picture.gd sends as well.
static func put_piles(s: StreamPeerBuffer,piles: Dictionary):
	s.put_u8(piles.size())
	for n in piles:
		s.put_u32(n)
		s.put_float(piles[n].x)
		s.put_float(piles[n].y)

static func get_piles(s: StreamPeerBuffer) -> Dictionary:
	var piles := {}
	for i in s.get_u8():
		var n := s.get_u32()
		piles[n] = Vector2(s.get_float(),s.get_float())
	return piles

static func put_finds(s: StreamPeerBuffer,finds: Dictionary):
	s.put_u8(finds.size())
	for n in finds:
		s.put_u32(n)
		s.put_u8(item_ids().find(finds[n][0]))
		for k in [1,2,3]:
			s.put_u8(finds[n][k])

static func get_finds(s: StreamPeerBuffer,piles: Dictionary) -> Dictionary:
	var finds := {}
	for i in s.get_u8():
		var n := s.get_u32()
		var item := s.get_u8()
		var told := [s.get_u8(),s.get_u8(),s.get_u8()]
		if item<item_ids().size() and piles.has(n):
			finds[n] = [item_ids()[item]]+told
	return finds

static func put_glass(s: StreamPeerBuffer,glass: Array,eggs: float,hearth:=0.0):
	s.put_u8(int(glass.size()==6)|int(eggs>0)<<1|int(hearth>0)<<2)
	if glass.size()==6:
		s.put_u8(roundi(clampf(glass[0],0,1)*255))
		s.put_u16(roundi(fposmod(glass[1],360.0)*100))
		s.put_u16(65535 if glass[2]<0 else roundi(fposmod(glass[2],360.0)*100))
		s.put_u16(roundi(fposmod(glass[3],1.0)*65535))
		s.put_u8(roundi(clampf(glass[4],0,1)*255))
		s.put_u8(roundi(clampf(glass[5],0,1)*255))
	if eggs>0:
		s.put_u8(ceili(clampf(eggs,0,1)*255))
	if hearth>0:
		s.put_u8(ceili(clampf(hearth,0,1)*255))

# [the glass, the eggs, the company's fire]
static func get_glass(s: StreamPeerBuffer) -> Array:
	var glass := []
	var lit := s.get_u8()
	if lit&1:
		glass = [s.get_u8()/255.0,s.get_u16()/100.0]
		var gleam := s.get_u16()
		glass.append_array([-1.0 if gleam==65535 else gleam/100.0,s.get_u16()/65535.0,s.get_u8()/255.0,s.get_u8()/255.0])
	return [glass,s.get_u8()/255.0 if lit&2 else 0.0,s.get_u8()/255.0 if lit&4 else 0.0]

# Where a light is, to a fortieth of a metre: twelve bits each way from the
# viewer, whose own row says where that is.
const GRAIN := .025
static func put_lights(s: StreamPeerBuffer,lights: Array,own: Array):
	lights = lights.slice(0,255)
	s.put_u8(lights.size())
	for l in lights:
		var e := clampi(roundi(l[1].x/GRAIN)+2048,0,4095)
		var n := clampi(roundi(l[1].y/GRAIN)+2048,0,4095)
		s.put_u8(l[0])
		s.put_u8(e&255)
		s.put_u8(e>>8|(n&15)<<4)
		s.put_u8(n>>4)
	if own:
		s.put_float(own[0].x)
		s.put_float(own[0].y)
		s.put_8(own[1])
		s.put_data(own[2])
		s.put_u32(own[4])
		s.put_u8(own[3].size())
		for glow in own[3]:
			s.put_u8(glow[0])
			s.put_u8(roundi(fposmod(glow[1].angle(),TAU)/TAU*256.0)%256)
			s.put_u8(roundi(clampf(glow[2],0,1)*255))

static func get_light_rows(s: StreamPeerBuffer,count: int) -> Array:
	var lights := []
	for i in count:
		var n := s.get_u8()
		var a := s.get_u8()
		var b := s.get_u8()
		var c := s.get_u8()
		lights.append([n,Vector2((a|(b&15)<<8)-2048,(b>>4|c<<4)-2048)*GRAIN])
	return lights

static func get_lights(s: StreamPeerBuffer) -> Dictionary:
	if s.get_available_bytes()<1:
		return {}
	var count := s.get_u8()
	if s.get_available_bytes()<maxi(count*4,1):
		return {"cut":true}
	var out := {"lights":get_light_rows(s,count)}
	if s.get_available_bytes()>0:
		if s.get_available_bytes()<21:
			return {"cut":true}
		out.own = [Vector2(s.get_float(),s.get_float()),s.get_8(),s.get_data(7)[1],[],s.get_u32()]
		var glowing := s.get_u8()
		if s.get_available_bytes()!=glowing*3:
			return {"cut":true}
		for i in glowing:
			out.own[3].append([s.get_u8(),Vector2.from_angle(s.get_u8()/256.0*TAU),s.get_u8()/255.0])
	return out

# One creature in 21 bytes instead of 44 (0.56): more of them live near any
# one place now, and a busy moment still has to fit one datagram. Where it is
# stays exact. Which way it faces and its short timers are halves, which are
# good to a thousandth. What it is about is one of four words (encounter.gd
# Creature.pack_into).
const BEARINGS := [0.0,.25,.5,1.0]
static func put_beast(s: StreamPeerBuffer,from: PackedFloat32Array,at: int):
	s.put_float(from[at])
	s.put_float(from[at+1])
	s.put_half(from[at+2])
	s.put_half(from[at+3])
	s.put_u8(int(from[at+4]>0)|BEARINGS.find(from[at+5])<<1)
	s.put_half(from[at+6])
	s.put_half(from[at+7])
	s.put_half(clampf(from[at+8],-60000.0,60000.0))
	s.put_u8(int(from[at+9]))
	s.put_u8(int(from[at+10]))

static func get_beast(s: StreamPeerBuffer) -> Array:
	var out := [s.get_float(),s.get_float(),s.get_half(),s.get_half()]
	var marks := s.get_u8()
	out.append(float(marks&1))
	out.append(BEARINGS[marks>>1&3])
	out.append_array([s.get_half(),s.get_half(),s.get_half(),float(s.get_u8()),float(s.get_u8())])
	return out

# Both sides hold the same people and things (host.gd asks for lists() where versions differ).
static var _ids: Array = []
static func resident_ids() -> Array:
	if _ids.is_empty():
		_ids = preload("res://residents.gd").PEOPLE.keys()
		_ids.sort()
	return _ids

static var _items: Array = []
static func item_ids() -> Array:
	if _items.is_empty():
		_items = preload("res://wardrobe.gd").ITEMS.keys()
		_items.sort()
	return _items

# roster is the client's own creature list (or its id -> place lookup from
# Encounter.index_of_ids). An id it does not know is skipped.
static func decode_snapshot(bytes: PackedByteArray,roster) -> Array:
	var places: Dictionary = roster if roster is Dictionary else load("res://encounter.gd").index_of_ids(roster)
	var count: int = places.size()
	var s := StreamPeerBuffer.new()
	s.data_array = bytes
	if s.get_u8()!=S_SNAPSHOT:
		return []
	var tick := s.get_u32()
	var glow := s.get_float()
	var players := {}
	for i in s.get_u8():
		var who := s.get_data(s.get_u8())[1].get_string_from_utf8() as String
		players[who] = get_row(s,places)
	var beasts := PackedFloat32Array()
	beasts.resize(count*BEAST)
	var present := PackedByteArray()
	present.resize(count)
	var shown := []
	for i in s.get_u16():
		var index: int = places.get(s.get_u32(),-1)
		var row := get_beast(s)
		if index>=0:
			for k in BEAST:
				beasts[index*BEAST+k] = row[k]
			present[index] = 1
			shown.append(index)
	var piles := get_piles(s)
	var way := s.get_u8()==1
	var hour := s.get_float()
	var moon := s.get_float()
	var folk := []
	var ids := resident_ids()
	for i in s.get_u8():
		var n := s.get_u16()
		var at := Vector2(s.get_float(),s.get_float())
		var look := Vector2.from_angle(s.get_u8()/256.0*TAU)
		var marks := s.get_u8()
		if n<ids.size():
			folk.append([ids[n],at,look,marks&1!=0,marks&2!=0,marks&4!=0,marks&8!=0,marks&16!=0,marks&32!=0])
	var finds := get_finds(s,piles)
	var glass := get_glass(s)
	var wisps := get_lights(s)
	if s.get_position()!=s.get_size() or wisps.has("cut"):
		return []
	if glass[2]>0:
		wisps.hearth = glass[2]
	return [tick,players,beasts,piles,glow,present,way,hour,folk,moon,finds,shown,glass[0],glass[1],wisps]

static func put_row(s: StreamPeerBuffer,row: Array,roster: Array):
	for v in [row[0],row[1],row[2]]:
		s.put_float(v.x)
		s.put_float(v.y)
	for k in [3,4,5]:
		s.put_float(row[k])
	s.put_float(row[6].x)
	s.put_float(row[6].y)
	for k in [7,14,17,19,20]:
		s.put_float(row[k])
	# Which weapon (weapons.gd OWNED): this bit, and the highest of what is in each hand.
	var arm: int = row[33] if row.size()>33 else 0
	var flags := int(row[8])|int(row[13])<<1|int(row[16])<<2|int(row[18])<<3|int(row[24])<<4|int(row[29])<<5|int(not row[32].is_empty())<<6|(arm&1)<<7
	s.put_u8(flags)
	var moonlit: bool = row.size()>36 and not row[36].is_empty()
	# The highest bit of what they are says that a Healer's ember is dark (0.62).
	# The same bit of what's on their head says that a Healer is giving their own
	# Health, and of their shirt that it is to whoever is told (0.68).
	# That of their pants says they are muddy (earth.gd), and of their boots that the
	# ember in their hand burns lower than it could (coal.gd).
	var low: bool = row.size()>40 and row[16] and row[40]<1.0
	var giving: int = row[37] if row.size()>38 else 0
	for k in [9,10,15,21,22,23]:
		s.put_u8(token(row[k])|(128 if k==15 and row.size()>35 and row[35] or k==9 and moonlit or k==10 and giving>0 or k==21 and giving>1 or k==22 and row.size()>39 and row[39] or k==23 and low else 0))
	# Their gloves, and in the highest bit that what hangs at their hip is away.
	s.put_u8(token(row[43] if row.size()>43 else "")|(128 if row.size()>42 and row[42] else 0))
	s.put_u32(row[11])
	# The creature this traveller is engaged with, by id; 0 for none.
	s.put_u32(roster[row[12]].id if row[12]>=0 and row[12]<roster.size() else 0)
	# A traveller in colours of their own (0.60) has ten numbers after the row.
	var guised: bool = row.size()>34 and row[34]!=Guise.PLAIN
	# The bit below that one says that they show the clothes they wear, and not
	# their people's outfit.
	s.put_u8(maxi(0,BODIES.find(row[25]))|(64 if row.size()>41 and row[41] else 0)|(128 if guised else 0))
	s.put_8(row[26])
	s.put_u8(token(row[27])|(arm>>1&1)<<7)
	s.put_u8(token(row[28])|(arm>>2&1)<<7)
	s.put_u8(0 if row[30]<0 else 1+roundi(clampf(row[30],0,1)*254))
	s.put_u8(clampi(row[31],0,255))
	if row[32]:
		var shot: Array = row[32]
		s.put_u8(shot[0])
		s.put_float(shot[1].x)
		s.put_float(shot[1].y)
		s.put_u16(roundi(fposmod(shot[2].angle(),TAU)/TAU*65536.0)%65536)
		s.put_u16(roundi(shot[3]*1000))
	if guised:
		for n in row[34]:
			s.put_u8(n)
	if moonlit:
		s.put_u8(ceili(clampf(row[36][0],0,1)*255))
		# Its highest bit says that it is their own (lagoon.gd).
		s.put_u8(roundi(clampf(row[36][1],0,15.875)*8)|(128 if row[36].size()>2 and row[36][2] else 0))
	if giving>0:
		s.put_u8(row[38])
	if low:
		s.put_u8(floori(clampf(row[40],0,1)*255))
	# With a torch in either hand, how much it still gives (torch.gd).
	if TORCH in [row[27],row[28]]:
		s.put_u8(torch_byte(row[44] if row.size()>44 else 1.0))
	# Last, what they have borrowed, and whether they go on mending (loan.gd shown), with
	# what is in both their hands in place of a weapon (tools.gd place). Its highest bit says
	# that they have shown how they feel: what they go on with, the last they did, how many
	# that makes and the number of whoever it was for (emotes.gd).
	var mood: Array = row[47] if row.size()>47 else []
	s.put_u8((row[45] if row.size()>45 else 0)|(row[46] if row.size()>46 else 0)<<3|(128 if mood else 0))
	if mood:
		for i in 3:
			s.put_u8(mood[i])
		s.put_u16(mood[3])

static func get_row(s: StreamPeerBuffer,places: Dictionary) -> Array:
	var row := []
	row.resize(48)
	row[0] = Vector2(s.get_float(),s.get_float())
	row[1] = Vector2(s.get_float(),s.get_float())
	row[2] = Vector2(s.get_float(),s.get_float())
	for k in [3,4,5]:
		row[k] = s.get_float()
	row[6] = Vector2(s.get_float(),s.get_float())
	for k in [7,14,17,19,20]:
		row[k] = s.get_float()
	var flags := s.get_u8()
	row[8] = flags&1!=0
	row[13] = flags&2!=0
	row[16] = flags&4!=0
	row[18] = flags&8!=0
	row[24] = flags&16!=0
	row[29] = flags&32!=0
	row[33] = flags>>7&1
	var moonlit := false
	var low := false
	row[37] = 0
	row[38] = 0
	row[39] = false
	for k in [9,10,15,21,22,23]:
		var n := s.get_u8()
		if k==9:
			moonlit = n&128!=0
		elif k==15:
			row[35] = n&128!=0
		elif k in [10,21] and n&128:
			row[37] = 1 if k==10 else 2
		elif k==22:
			row[39] = n&128!=0
		elif k==23:
			low = n&128!=0
		n &= 127
		row[k] = STRINGS[n] if n<STRINGS.size() else ""
	var gloves := s.get_u8()
	row[42] = gloves&128!=0
	gloves &= 127
	row[43] = STRINGS[gloves] if gloves<STRINGS.size() else ""
	row[11] = s.get_u32()
	row[12] = places.get(s.get_u32(),-1)
	var body := s.get_u8()
	var guised := body&128!=0
	row[41] = body&64!=0
	body &= 63
	row[25] = BODIES[body] if body<BODIES.size() else BODIES[0]
	row[26] = s.get_8()
	for k in [27,28]:
		var n := s.get_u8()
		row[33] |= (n>>7)<<(k-26)
		n &= 127
		row[k] = STRINGS[n] if n<STRINGS.size() else ""
	var draw := s.get_u8()
	row[30] = (draw-1)/254.0 if draw else -1.0
	row[31] = s.get_u8()
	row[32] = []
	if flags&64:
		row[32] = [s.get_u8(),Vector2(s.get_float(),s.get_float()),Vector2.from_angle(s.get_u16()/65536.0*TAU),s.get_u16()/1000.0]
	row[34] = Guise.PLAIN
	if guised:
		row[34] = Guise.tidy(row[25],range(Guise.FIELDS.size()).map(func(_n): return s.get_u8()))
	row[36] = []
	if moonlit:
		var level := s.get_u8()/255.0
		var reach := s.get_u8()
		row[36] = [level,(reach&127)*.125,reach&128!=0]
	if row[37]:
		row[38] = s.get_u8()
	row[40] = s.get_u8()/255.0 if low else 1.0
	row[44] = torch_from(s.get_u8()) if TORCH in [row[27],row[28]] else 0.0
	var last := s.get_u8()
	row[45] = last&7
	row[46] = last>>3&15
	row[47] = [s.get_u8(),s.get_u8(),s.get_u8(),s.get_u16()] if last&128 else []
	return row

static func torch_byte(gives: float) -> int:
	return clampi(roundi(Torch.plain(gives)*Torch.STEPS),1,int(Torch.STEPS))|(128 if gives>=Torch.HERS else 0)

# Its highest bit says that it burns with the Sun's fire.
static func torch_from(b: int) -> float:
	return Torch.told((b&127)/Torch.STEPS,b&128!=0)

# ---------------------------------------------------------------- weather

static func weather_bytes(weather) -> PackedByteArray:
	return PackedByteArray([S_WEATHER])+weather.pack()

static func read_weather(bytes: PackedByteArray,weather) -> bool:
	return bytes.size()>0 and bytes[0]==S_WEATHER and weather.take(bytes.slice(1))

static func sky_bytes(weather) -> PackedByteArray:
	return PackedByteArray([S_SKY])+weather.new_stars.pack(weather.day)

# ---------------------------------------------------------------- works

# S_WORK layout, little endian, ten a second to whoever has a work in sight:
# u8 kind, u32 tick, i16 the work this is about (or -1), u8 whether they are at
# it, u8 length and the words for E, 2 x f32 tow, mine, u8 works, then for each
# work_block: i16 its place in Hands.listed(), u8 shapes { u32 from tick,
# u8 circles { 3 x i16 centimetres: east and north of the work, radius } },
# u8 people { u8 length, name, pose }, shown. Last, a u8 that says it is whole.
# mine, pose and shown are lists, packed by put_value.

const WHOLE := 0x2E

static func work_head(tick: int,about: int,at_it: bool,words: String,tow: Vector2,mine: Array) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u8(S_WORK)
	s.put_u32(tick)
	s.put_16(about)
	s.put_u8(int(at_it))
	put_text(s,words)
	s.put_float(tow.x)
	s.put_float(tow.y)
	put_value(s,mine)
	return s.data_array

static func work_block(place: int,at: Vector2,shapes: Array,people: Array,shown: Array) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_16(place)
	s.put_u8(shapes.size())
	for shape in shapes:
		s.put_u32(shape[0])
		s.put_u8(shape[1].size())
		for o: Vector3 in shape[1]:
			s.put_16(roundi((o.x-at.x)*100))
			s.put_16(roundi((o.y-at.y)*100))
			s.put_16(roundi(o.z*100))
	s.put_u8(people.size())
	for person in people:
		put_text(s,person[0])
		put_value(s,person[1])
	put_value(s,shown)
	return s.data_array

# spots: where each work is, as Hands.listed() orders them. Empty when the
# message is not whole.
static func decode_work(bytes: PackedByteArray,spots: Array) -> Dictionary:
	var s := StreamPeerBuffer.new()
	s.data_array = bytes
	if s.get_u8()!=S_WORK:
		return {}
	var out := {"tick":s.get_u32(),"about":s.get_16(),"at_it":s.get_u8()==1,"words":get_text(s),
		"tow":Vector2(s.get_float(),s.get_float()),"mine":get_value(s),"works":[]}
	for i in s.get_u8():
		var place := s.get_16()
		if place<0 or place>=spots.size():
			return {}
		var at: Vector2 = spots[place]
		var shapes := []
		for j in s.get_u8():
			var from := s.get_u32()
			var circles := []
			for k in s.get_u8():
				var x := s.get_16()
				var n := s.get_16()
				circles.append(Vector3(at.x+x*.01,at.y+n*.01,s.get_16()*.01))
			shapes.append([from,circles])
		var people := []
		for j in s.get_u8():
			var who := get_text(s)
			people.append([who,get_value(s)])
		out.works.append({"place":place,"shapes":shapes,"people":people,"shown":get_value(s)})
	if s.get_u8()!=WHOLE or s.get_position()!=s.get_size() or not out.mine is Array or out.works.any(func(w): return not w.shown is Array):
		return {}
	return out

static func put_text(s: StreamPeerBuffer,text: String):
	var bytes := text.to_utf8_buffer()
	while bytes.size()>255:
		text = text.left(-1)
		bytes = text.to_utf8_buffer()
	s.put_u8(bytes.size())
	s.put_data(bytes)

static func get_text(s: StreamPeerBuffer) -> String:
	var length := s.get_u8()
	return s.get_data(length)[1].get_string_from_utf8() if length>0 and length<=s.get_available_bytes() else ""

# What a work may put in shown, mine and pose, a byte for the kind and then
# as little as holds it. Floats keep 32 bits.
const V_NULL := 0
const V_FALSE := 1
const V_TRUE := 2
const V_BYTE := 3
const V_SHORT := 4
const V_INT := 5
const V_FLOAT := 6
const V_FLAT := 7
const V_VECTOR := 8
const V_TEXT := 9
const V_LIST := 10
const V_FLOATS := 11

static func put_value(s: StreamPeerBuffer,value):
	match typeof(value):
		TYPE_NIL:
			s.put_u8(V_NULL)
		TYPE_BOOL:
			s.put_u8(V_TRUE if value else V_FALSE)
		TYPE_INT:
			if value>=0 and value<256:
				s.put_u8(V_BYTE)
				s.put_u8(value)
			elif value>=-32768 and value<32768:
				s.put_u8(V_SHORT)
				s.put_16(value)
			else:
				s.put_u8(V_INT)
				s.put_64(value)
		TYPE_FLOAT:
			s.put_u8(V_FLOAT)
			s.put_float(value)
		TYPE_VECTOR2:
			s.put_u8(V_FLAT)
			s.put_float(value.x)
			s.put_float(value.y)
		TYPE_VECTOR3:
			s.put_u8(V_VECTOR)
			for k in 3:
				s.put_float(value[k])
		TYPE_STRING, TYPE_STRING_NAME:
			s.put_u8(V_TEXT)
			put_text(s,value)
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			s.put_u8(V_FLOATS)
			s.put_u16(value.size())
			for v in value:
				s.put_float(v)
		TYPE_ARRAY:
			s.put_u8(V_LIST)
			s.put_u16(value.size())
			for v in value:
				put_value(s,v)
		_:
			push_error("A work cannot send %s. Use numbers, words, vectors and lists of them." % type_string(typeof(value)))
			s.put_u8(V_NULL)

static func get_value(s: StreamPeerBuffer,depth:=0):
	if s.get_available_bytes()<1 or depth>8:
		return null
	match s.get_u8():
		V_FALSE: return false
		V_TRUE: return true
		V_BYTE: return s.get_u8()
		V_SHORT: return s.get_16()
		V_INT: return s.get_64()
		V_FLOAT: return s.get_float()
		V_FLAT: return Vector2(s.get_float(),s.get_float())
		V_VECTOR: return Vector3(s.get_float(),s.get_float(),s.get_float())
		V_TEXT: return get_text(s)
		V_FLOATS:
			var out := PackedFloat32Array()
			for i in mini(s.get_u16(),s.get_available_bytes()/4):
				out.append(s.get_float())
			return out
		V_LIST:
			var out := []
			for i in mini(s.get_u16(),s.get_available_bytes()):
				out.append(get_value(s,depth+1))
			return out
	return null
