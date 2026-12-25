extends RefCounted

# All the ways into the server (server/door.gd), as the host sees them: one place
# to send by and to hear from. Everybody has a number while they are connected,
# which says by which door they came.
#
# The first door is on the port that players know. When there are more, whoever
# knocks there is shown to the one with the fewest people, on one of the ports
# after it, before they sign in (Protocol "door").
const Door = preload("res://server/door.gd")
const Protocol = preload("res://protocol.gd")
const Picture = preload("res://picture.gd")
const A_DOOR := 100          # people a door is meant for

signal knocked(number: int,address: String)
signal asked(number: int,data: PackedByteArray)     # something about signing in
signal entered(number: int)
signal left(number: int)
signal turned_away(number: int)                     # gone before they had signed in
signal said(number: int,bytes: PackedByteArray)
signal steered(number: int,steers: Array)
signal struck(number: int)

var doors: Array[Door] = []
var open := {}               # number -> address, until they are gone or sent away
var inside := {}             # number -> true, once they have signed in
var delays := {}             # number -> seconds there and back
var load := []               # how many are connected by each door
var orders := []             # for each door, until pass_on

static func wanted(people: int) -> int:
	return clampi(ceili(people/float(A_DOOR)),1,Protocol.MOST_DOORS)

# What went wrong, or nothing. pair is read afresh for each door, so that no two
# threads ever use the same key.
func begin(many: int,address: String,port: int,most: int,pair: Callable) -> String:
	for i in many:
		var door := Door.new()
		var identity: Array = pair.call()
		door.index = i
		# Anybody may knock at the first, on their way to another.
		var problem := door.open(address,port+i,most if i==0 else ceili(most/float(many))+A_DOOR/2,identity[0],identity[1])
		if problem:
			for other in doors:
				other._host.destroy()
			doors.clear()
			return problem
		doors.append(door)
		load.append(0)
		orders.append([])
	for door in doors:
		door.start()
	return ""

# Where whoever is at this door had better go: a port, or 0 to stay.
func better(number: int) -> int:
	if doors.size()<2:
		return 0
	var here := number%Protocol.MOST_DOORS
	var best := here
	for i in doors.size():
		if load[i]+(0 if i==here else 1)<load[best]:
			best = i
	return 0 if best==here else doors[best].port

func hear():
	for i in doors.size():
		var got := doors[i].collect()
		for what: Array in got[0]:
			var number = what[1]
			match what[0]:
				"knock":
					open[number] = what[2]
					load[i] += 1
					knocked.emit(number,what[2])
				"auth":
					if open.has(number):
						asked.emit(number,what[2])
				"in":
					if open.has(number):
						inside[number] = true
						entered.emit(number)
				"said":
					if open.has(number):
						said.emit(number,what[2])
				"strike":
					struck.emit(number)
				"out","turned away":
					load[i] -= 1
					open.erase(number)
					inside.erase(number)
					delays.erase(number)
					if what[0]=="out":
						left.emit(number)
					else:
						turned_away.emit(number)
				"delays":
					delays.merge(number,true)
		for number: int in got[1]:
			if open.has(number):
				steered.emit(number,got[1][number])

func _order(number: int,what: Array):
	orders[number%Protocol.MOST_DOORS].append(what)

# Whatever the host has to say this tick goes out together.
func pass_on():
	for i in doors.size():
		if orders[i]:
			doors[i].order(orders[i])
			orders[i] = []

func reachable(number: int) -> bool:
	return open.has(number) and inside.has(number)

func send(number: int,bytes: PackedByteArray,channel:=Protocol.CH_RELIABLE,reliable:=true):
	if reachable(number):
		_order(number,["send",number,bytes,channel+Door.OWN_CHANNELS if channel>0 else 0 if reliable else 1,Door.RELIABLE if reliable else Door.UNRELIABLE])

func reply(number: int,data: PackedByteArray):
	if open.has(number):
		_order(number,["auth",number,data])

func let_in(number: int):
	if open.has(number):
		_order(number,["let in",number])

func send_away(number: int):
	if open.has(number):
		_order(number,["send away",number])
		open.erase(number)

# One round for everybody: letters is number -> Picture.Letter.
func tell(board: Picture.Board,letters: Dictionary):
	var by := []
	for i in doors.size():
		by.append([])
	for number: int in letters:
		by[number%Protocol.MOST_DOORS].append([number,letters[number]])
	for i in doors.size():
		if by[i]:
			orders[i].append(["round",board,by[i]])

# Hundredths of a processor core each door has used since this was last asked, and how many
# rounds were skipped for want of time.
var _asked := 0
func effort() -> Array:
	var now := Time.get_ticks_usec()
	var out := []
	var skipped := 0
	for door in doors:
		var e := door.effort()
		out.append(100.0*e[0]/maxi(1,now-_asked))
		skipped += e[1]
	_asked = now
	return [out,skipped]

func close():
	pass_on()
	for door in doors:
		door.close()
