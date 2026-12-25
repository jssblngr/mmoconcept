extends RefCounted

# Earth on somebody who has come up out of the Earth's lap (earth.gd), for all to
# see. Client only. Nothing is made for anybody until they need it.

# What else lies over them is known to the figure alone (traveler.gd overlay).
static func advance(actor,left: float):
	if left<=0 and not actor.soil:
		return
	if left<=0:
		actor.soil = []
		actor.overlay()
		return
	var fresh: bool = not actor.soil
	if fresh:
		for i in 2:
			var made := ShaderMaterial.new()
			made.shader = preload("res://art/mud.gdshader")
			actor.soil.append(made)
	for skin in actor.soil:
		skin.set_shader_parameter("left",left)
	# Again when they have changed their clothes.
	if actor.skeleton and (fresh or actor.Guise.Face.parts(actor.skeleton).any(func(part): return part.material_overlay==null)):
		actor.overlay()

# Online they are told only whether there is any. It is seen to come off slowly.
static func fade(now: float,muddy: bool,dt: float) -> float:
	return move_toward(now,maxf(.3,now-dt/150.0) if muddy else 0.0,dt) if now>0 else 1.0 if muddy else 0.0
