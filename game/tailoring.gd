extends RefCounted

# Dye colours by item id. character.gd paints them into each garment's colour slot,
# so one cut serves every dye on every body.
const DYES := {
	"flax":Color("216267"), "rust":Color("c8391e"), "white":Color("fffef9"),
	"slate":Color("423939"), "oat":Color("edac48"),
	"hide":Color("673720"), "surf":Color("2966b5")
}
