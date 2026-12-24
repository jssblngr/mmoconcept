extends AudioStreamPlayer3D

# The low hum of an ember at work (0.61): one endless sound that swells while
# something gives it a place to come from, and dies away after. An ember in a
# hand is silent. It hums while it is mending somebody, and so does the warm
# spot in the lighthouse while something is being lit there (soundscape.gd).
# Anything else that should hum the same way needs only one more of these.

var entry := {}              # the sound in sounds.json
var under := 0.0             # quieter than it is there by this, dB
var gain := 0.0
var rises := .35             # seconds to swell, and to die away
var fades := .8

func voice(from: Dictionary,lower:=0.0,pitch:=1.0,reach:=40.0):
	entry = from
	under = lower
	stream = from.streams[0]
	pitch_scale = pitch
	unit_size = 6.0
	max_distance = reach
	panning_strength = .4

# where: a place in the world, or null for silence. part: how loud, 0 to 1.
# Returns "begins" and "ends" on the step they happen, otherwise "".
func at(where,part: float,dt: float) -> String:
	var said := ""
	var wanted := clampf(part,0.0,1.0) if where!=null else 0.0
	if wanted>0:
		global_position = where
		if not playing:
			play()
			said = "begins"
	gain = move_toward(gain,wanted,dt/(rises if wanted>gain else fades))
	volume_db = entry.volume_db-under+linear_to_db(maxf(gain,.0001))
	if gain<=0 and playing:
		stop()
		said = "ends"
	return said
