extends RefCounted

# Shared wire contract between client and dedicated server.
# Clients are untrusted: everything they send is small, typed and bounded.
# The server is trusted by its pinned DTLS certificate, so its replies use
# Godot Variant encoding (objects are never decoded) except for snapshots,
# which are packed by hand to stay well under one ENet fragment.

const PROTOCOL := 23
const DEFAULT_PORT := 32732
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
# account's own friends list, away or not. Never a place, Health or path.
const S_ROSTER := 106
const S_NOTICE := 107
const S_ENTERED := 108
# A resident speaking aloud nearby (0.43): [resident id, line].
const S_MURMUR := 109

const CH_RELIABLE := 0
const CH_STEER := 1
const CH_SNAPSHOT := 2

# Client and server must hold the same workshop tiles (world/baked). The
# hello carries this digest and the server refuses a different one.
static func map_digest() -> String:
	return preload("res://world/map.gd").shared().digest

static func version() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version",""))
	return v if v else "0.39.0"

# Godot's PEM export ends in a NUL byte. Keep pins and comparisons clean.
static func clean_pem(text: String) -> String:
	return text.replace(char(0xFFFD),"").strip_edges()

static func pem(cert: X509Certificate) -> String:
	return clean_pem(cert.save_to_string())

# Item and profession tables for packed rows. Append only.
const BODIES: Array = preload("res://wardrobe.gd").BODIES
const STRINGS := ["","flax","white","rust","slate","oat","hide","surf","ember","fern","dusk","tide","crown","npc","Traveller","Fighter","Healer","torch"]

static func steer_bytes(seq: int,heading: Vector2,active: bool) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(14)
	b.encode_u8(0,C_STEER)
	b.encode_u32(1,seq)
	b.encode_float(5,heading.x)
	b.encode_float(9,heading.y)
	b.encode_u8(13,1 if active else 0)
	return b

# Returns [seq, heading, active] or [] when malformed.
static func read_steer(b: PackedByteArray) -> Array:
	if b.size()!=14:
		return []
	var heading := Vector2(b.decode_float(5),b.decode_float(9))
	if not heading.is_finite() or heading.length_squared()>1.001 or b[13]>1:
		return []
	return [b.decode_u32(1),heading,b[13]==1]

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
# u16 creatures { u32 creature id, BEAST × f32 }, u8 piles { u32 serial, 2 × f32 },
# the lagoon, f32 hour, f32 moon, u8 residents { u8 index, 2 × f32, u8 heading, u8 flags },
# u8 finds { u32 serial of its pile, u8 item, u8 state, u8 seconds, u8 hands } (0.49.1, server/draw.gd).
# A row keeps the 29-field array contract used by Prediction and Companion.
# The body is one u8 index into Wardrobe.BODIES, followed by a signed storey
# byte and what is in the left and right hands (0.46). Creatures
# travel by their stable id (encounter.gd), never by their place in the
# roster; roster is the server's creature list, to look the ids up.
# Floats per creature: Encounter.Creature.WIDTH (the last is its variant).
const BEAST := 10

static func encode_snapshot(frame: Array,roster: Array) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u8(S_SNAPSHOT)
	s.put_u32(frame[0])
	s.put_float(frame[4])
	s.put_u8(frame[1].size())
	for who in frame[1]:
		var name_bytes: PackedByteArray = who.to_utf8_buffer()
		s.put_u8(name_bytes.size())
		s.put_data(name_bytes)
		put_row(s,frame[1][who],roster)
	var present: PackedByteArray = frame[5] if frame.size()>5 else PackedByteArray()
	var beasts: PackedFloat32Array = frame[2]
	var count := beasts.size()/BEAST
	var shown := []
	for i in count:
		if present.is_empty() or present[i]:
			shown.append(i)
	s.put_u16(shown.size())
	for i in shown:
		s.put_u32(roster[i].id)
		for k in BEAST:
			s.put_float(beasts[i*BEAST+k])
	s.put_u8(frame[3].size())
	for n in frame[3]:
		s.put_u32(n)
		s.put_float(frame[3][n].x)
		s.put_float(frame[3][n].y)
	# The lagoon (0.40): pressed stones and spring, water level, open, set.
	var site: Array = frame[6] if frame.size()>6 else []
	s.put_u8(1 if site.size()==4 else 0)
	if site.size()==4:
		s.put_u8(int(site[0]))
		s.put_float(site[1])
		s.put_u8(int(site[2])|int(site[3])<<1)
	# The hour, the moon's age in days (0.46), and the residents near enough to see (0.43): their place in
	# the sorted list of ids, where they are, which way they face, and
	# whether they walk or stand in the way.
	var folk: Array = frame[8] if frame.size()>8 else []
	var ids := resident_ids()
	s.put_float(frame[7] if frame.size()>7 else 16.0)
	s.put_float(frame[9] if frame.size()>9 else 14.0)
	s.put_u8(folk.size())
	for r in folk:
		s.put_u8(ids.find(r[0]))
		s.put_float(r[1].x)
		s.put_float(r[1].y)
		s.put_u8(roundi(fposmod(r[2].angle(),TAU)/TAU*256.0)%256)
		s.put_u8(int(r[3])|int(r[4])<<1)
	var finds: Dictionary = frame[10] if frame.size()>10 else {}
	s.put_u8(finds.size())
	for n in finds:
		s.put_u32(n)
		s.put_u8(item_ids().find(finds[n][0]))
		for k in [1,2,3]:
			s.put_u8(finds[n][k])
	return s.data_array

# Both sides hold the same residents.json (their versions match).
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
	for i in s.get_u16():
		var index: int = places.get(s.get_u32(),-1)
		for k in BEAST:
			var value := s.get_float()
			if index>=0:
				beasts[index*BEAST+k] = value
		if index>=0:
			present[index] = 1
	var piles := {}
	for i in s.get_u8():
		var n := s.get_u32()
		piles[n] = Vector2(s.get_float(),s.get_float())
	var site := []
	if s.get_u8()==1:
		var held := s.get_u8()
		var level := s.get_float()
		var flags := s.get_u8()
		site = [held,level,flags&1!=0,flags&2!=0]
	var hour := s.get_float()
	var moon := s.get_float()
	var folk := []
	var ids := resident_ids()
	for i in s.get_u8():
		var n := s.get_u8()
		var at := Vector2(s.get_float(),s.get_float())
		var look := Vector2.from_angle(s.get_u8()/256.0*TAU)
		var marks := s.get_u8()
		if n<ids.size():
			folk.append([ids[n],at,look,marks&1!=0,marks&2!=0])
	var finds := {}
	for i in s.get_u8():
		var n := s.get_u32()
		var item := s.get_u8()
		var told := [s.get_u8(),s.get_u8(),s.get_u8()]
		if item<item_ids().size() and piles.has(n):
			finds[n] = [item_ids()[item]]+told
	if s.get_position()!=s.get_size():
		return []
	return [tick,players,beasts,piles,glow,present,site,hour,folk,moon,finds]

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
	var flags := int(row[8])|int(row[13])<<1|int(row[16])<<2|int(row[18])<<3|int(row[24])<<4
	s.put_u8(flags)
	for k in [9,10,15,21,22,23]:
		s.put_u8(token(row[k]))
	s.put_u32(row[11])
	# The creature this traveller is engaged with, by id; 0 for none.
	s.put_u32(roster[row[12]].id if row[12]>=0 and row[12]<roster.size() else 0)
	s.put_u8(maxi(0,BODIES.find(row[25])))
	s.put_8(row[26])
	s.put_u8(token(row[27]))
	s.put_u8(token(row[28]))

static func get_row(s: StreamPeerBuffer,places: Dictionary) -> Array:
	var row := []
	row.resize(29)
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
	for k in [9,10,15,21,22,23]:
		var n := s.get_u8()
		row[k] = STRINGS[n] if n<STRINGS.size() else ""
	row[11] = s.get_u32()
	row[12] = places.get(s.get_u32(),-1)
	var body := s.get_u8()
	row[25] = BODIES[body] if body<BODIES.size() else "human"
	row[26] = s.get_8()
	for k in [27,28]:
		var n := s.get_u8()
		row[k] = STRINGS[n] if n<STRINGS.size() else ""
	return row
