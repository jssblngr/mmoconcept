extends RefCounted

# What somebody would like for their supper (0.121, data/supper.json): a fish, and a
# particular one. They say so in passing, to whoever comes by first thing.
#
# Nobody is given a task. Whoever has such a fish on them can hand it over, whether they
# had heard of it or not, and is thanked, and that is all there is to it: no glints, nothing
# learned, and it warms no coal (coal.gd counts only what people are missing).
#
# The same for everybody on a day of the world, worked out from the day alone (needs.gd). That
# they have heard it, and that they have brought it, is among what they have been asked for
# today, and is over when the day is.

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const KEY := "supper "          # before who would like it, among what they have been asked
const GIVE := "supper give"
const DONE := " done"
static var DATA: Dictionary = Content.data("supper")

static func ours(key: String) -> bool:
	return key.begins_with(KEY)

# One from each table on this day, and each of them in turn before anybody comes round again.
static func drawn(tables: Array,day: int,salt: int) -> Dictionary:
	var out := {}
	for t in tables.size():
		var rows: Array = tables[t]
		var order := range(rows.size())
		var round_ := floori(float(day)/rows.size())
		order.sort_custom(func(a,b): return Needs.lot(round_*512+a+salt+t*64)<Needs.lot(round_*512+b+salt+t*64))
		var row: Dictionary = rows[order[posmod(day,rows.size())]]
		out[row.who] = row
	return out

# Who would like what: id -> row.
static func today(day: int) -> Dictionary:
	return drawn(DATA.tables,day,7)

static func heard(book,id: String,day: int) -> bool:
	return book.errands.asked.get(KEY+id,-1) in [day,Needs.HERE]

static func brought(book,id: String,day: int) -> bool:
	return book.errands.asked.get(KEY+id+DONE,-1) in [day,Needs.HERE]

# The first thing they say to somebody that day.
static func on_their_mind(book,id: String,day: int) -> String:
	var row: Dictionary = today(day).get(id,{})
	if row.is_empty() or heard(book,id,day) or brought(book,id,day):
		return ""
	book.errands.asked[KEY+id] = day
	return row.says

static func offers(book,id: String,day: int) -> Array:
	var row: Dictionary = today(day).get(id,{})
	return [] if row.is_empty() or brought(book,id,day) or book.bag.get(row.fish,0)<=0 else [[GIVE,row.give]]

static func answer(book,id: String,day: int) -> Dictionary:
	if offers(book,id,day).is_empty():
		return {}
	var row: Dictionary = today(day)[id]
	book.spend(row.fish,1)
	book.errands.asked[KEY+id+DONE] = day
	return {"message":row.thanks,"review":""}

# Whom they have heard say so and haven't brought any: [[id, row]].
static func wanted(book,day: int) -> Array:
	var all := today(day)
	return all.keys().filter(func(id): return heard(book,id,day) and not brought(book,id,day)).map(func(id): return [id,all[id]])
