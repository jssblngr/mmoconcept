extends RefCounted

# What a painted traveller may choose about themselves besides their body: skin,
# hair and the shape of their face. Only names and colours, so the server can
# check a choice without loading a figure. painted.gd lays the shades on and
# face_shapes.gd shapes the faces. Cosmetic only: never read for play.
#
# Append only: snapshots send a place in these lists, sixteen of each at most.
# "" is the way they were painted, and is always allowed.
const PARTS := ["Skin","Hair","Face"]
# The shades are mixed for the paintings, which hold colour darker than a plain
# swatch.
const SKINS := {
	"people": {"Porcelain": "bd917a", "Fair": "b07d63", "Honey": "9e6b47", "Tan": "8c593b", "Umber": "754a30", "Deep": "5e3b28", "Night": "4a3024"},
	"thoom": {"Fern": "85914d", "Moss": "6b7847", "River": "618780", "Clay": "9e6b4d", "Slate": "758087", "Gold": "ad8a45"},
	"fen": {"Sand": "9e7a57", "Ginger": "94542b", "Russet": "6b3b26", "Smoke": "6b6663", "Soot": "403b3b", "Snow": "aea396"},
}
const HAIRS := {
	"people": {"Raven": "262121", "Umber": "402e24", "Chestnut": "5c3b26", "Copper": "804a2b", "Honey": "876640", "Flax": "9e825c", "Ash": "787069", "Silver": "9e9691"},
	"thoom": {"Coral": "ad6659", "Amber": "a37538", "Teal": "477d78", "Violet": "78578c", "Moss": "6b7842"},
	"fen": {},
}
const FACES := {
	"people": ["Slim","Broad","Round","Sharp","Strong"],
	"thoom": ["Slim","Broad","Long","Short","Strong"],
	"fen": ["Slim","Broad","Long","Short","Strong"],
}
# Thoom men have no crest.
const BARE := ["thoom_m"]

# Whose lists a body chooses from. Nobody's, for the hooded traveller.
static func kind(body: String) -> String:
	var race := body.get_slice("_",0)
	return race if race in ["thoom","fen"] else "people" if race in ["human","elf","dwarf","halfling","zo"] else ""

static func shades(body: String,part: String) -> Dictionary:
	var lists: Dictionary = HAIRS if part=="Hair" else SKINS
	return {} if part=="Hair" and body in BARE else lists.get(kind(body),{})

static func choices(body: String,part: String) -> Array:
	return FACES.get(kind(body),[]) if part=="Face" else shades(body,part).keys()

static func allowed(body: String,part,choice) -> bool:
	return part is String and choice is String and part in PARTS and (choice=="" or choice in choices(body,part))

# A save's or a server's word for somebody's look, with whatever does not suit
# their body left out.
static func read(told,body: String) -> Dictionary:
	var out := {}
	if told is Dictionary:
		for part in PARTS:
			var choice = told.get(part,"")
			if choice and allowed(body,part,choice):
				out[part] = choice
	return out

# Two bytes for a snapshot: whether the gear shows, then a place in each list.
static func pack(body: String,geared: bool,look: Dictionary) -> int:
	var out := int(geared)
	for i in PARTS.size():
		out |= (choices(body,PARTS[i]).find(look.get(PARTS[i],""))+1&15)<<1+4*i
	return out

# {"geared", "look"} from those two bytes. Places past a list are left out.
static func unpack(body: String,bits: int) -> Dictionary:
	var look := {}
	for i in PARTS.size():
		var names := choices(body,PARTS[i])
		var place := bits>>1+4*i&15
		if place>0 and place<=names.size():
			look[PARTS[i]] = names[place-1]
	return {"geared":bits&1!=0,"look":look}
