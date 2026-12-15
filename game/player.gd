extends RefCounted

const MAX_HEALTH := 100.0
const MAX_BALANCE := 100.0
const INTERVAL := .85
const COST := 31.0
const REGEN := 12.0
const MISS_CHANCE := .08

var swing_cost := COST
var recovery := REGEN
var health := MAX_HEALTH
var balance := MAX_BALANCE
var facing := Vector2.DOWN
var cooldown := 0.0
var flash := 0.0
var exhausted := false
var swing_direction := Vector2.DOWN
var capacity := MAX_BALANCE
var vitality := MAX_HEALTH
var spirit := 100.0
var mending := 0.0
var quiet := 0.0
var blow := 0.0

# Long enough to bridge consecutive snapshots and fade on release.
func glow():
	mending = .24
