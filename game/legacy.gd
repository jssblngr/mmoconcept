extends RefCounted

# The retired code-built map's fixed places and rules (Kettlewick, the
# headland road, Gullcross and the eastern walk). They apply only while no
# workshop tile has a font marker, so the old map keeps playing exactly as
# before until the tile world replaces it. Removed with the old map.

const FONT := Vector2(47.8,22)
const START := Vector2(50,22)
const SOUTH := -144.0
# How far the two bristlebacks near the old town roam on patrol.
const TOWN_REACH := 2.75
# The malt house yard where the rats forage.
const YARD := Rect2(54,20.15,5,4.35)

# Where a fresh online traveller appears, in a row west of the font.
static func guest(i: int) -> Vector2:
	return Vector2(31+i%5*1.35,20.7)

# The channel north of the arch is solid except on the deck.
static func channel(p: Vector2) -> bool:
	return absf(p.y-55)<4.3 and absf(p.x-50)>1.23

# Bristleback dens keep off the road through the arch.
static func on_road(p: Vector2) -> bool:
	return absf(p.x-50)<2.2

# The southern district joins the old shelf only at the rock cut.
static func bounds(p: Vector2) -> Vector2:
	if p.y>=4:
		return p.clamp(Vector2(9,4),Vector2(96,96))
	return p.clamp(Vector2(9,SOUTH-63),Vector2(266,4))

static func region(p: Vector2,words: Dictionary) -> String:
	if p.y>=3:
		return words.town
	if p.y>SOUTH+4:
		return words.headland
	if p.x<=70:
		return words.gullcross
	if p.x<=120:
		return words.farms
	if p.x<=186:
		return words.fields
	return words.forest

static func bearing(p: Vector2,places: Dictionary) -> String:
	var area: String = places.kettlewick_coast
	if p.y<3 and p.y>SOUTH+4:
		area = places.salt_head if p.x<35 else places.high_road
	elif p.y<3:
		p.y -= SOUTH
		area = places.gullcross
		if p.x>70: area = places.east_farms
		if p.x>120: area = places.east_fields
		if p.x>186: area = places.far_bank
		if p.x>199: area = places.thornwood
		if p.distance_to(Vector2(179,-11))<11: area = places.wind_pump
		if p.distance_to(Vector2(179,-45))<11: area = places.split_willow
	return area
