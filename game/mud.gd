extends RefCounted

# Earth on somebody who has come up out of the Earth's lap (earth.gd), for all to
# see. Client only. Nothing is made for anybody until they need it.

static func advance(actor,left: float):
	if left<=0 and not actor.has_meta("mud"):
		return
	if left>0 and not actor.has_meta("mud"):
		var made := ShaderMaterial.new()
		made.shader = preload("res://art/mud.gdshader")
		actor.set_meta("mud",made)
	var skin: ShaderMaterial = actor.get_meta("mud")
	skin.set_shader_parameter("left",left)
	# The Moon's light has the same place on them, and goes first (moonglow.gd).
	for part in actor.Guise.Face.parts(actor.skeleton) if actor.skeleton else []:
		if left>0 and part.material_overlay==null:
			part.material_overlay = skin
		elif left<=0 and part.material_overlay==skin:
			part.material_overlay = null
	if left<=0:
		actor.remove_meta("mud")

# Online they are told only whether there is any. It is seen to come off slowly.
static func fade(now: float,muddy: bool,dt: float) -> float:
	return move_toward(now,maxf(.3,now-dt/150.0) if muddy else 0.0,dt) if now>0 else 1.0 if muddy else 0.0
