extends "res://making/view.gd"

# How the example post looks (post.gd). A tilting pole, a mound at its foot
# that cracks open as it loosens, and a pole in the hands of whoever pushes.

var pole: Node3D
var mound: MeshInstance3D
var drawn := []              # what tests look at
var own := []
var taps := 0

func build():
	pole = Node3D.new()
	add_child(pole)
	var stem := CylinderMesh.new()
	stem.top_radius = .16
	stem.bottom_radius = .2
	land.part(pole,stem,Vector3.UP*tuning.tall*.5,Vector3(1,tuning.tall,1),"8a6040")
	mound = land.part(self,SphereMesh.new(),Vector3.ZERO,Vector3(1.1,.3,1.1),"6b5238")

func show_state(shown: Array,mine: Array,_dt: float):
	drawn = shown
	own = mine
	var lean: Vector2 = shown[1]
	var tilt := asin(clampf(lean.length()/tuning.tall,0,1))
	pole.basis = Basis.IDENTITY if lean.is_zero_approx() else Basis(Vector3(-lean.y,0,-lean.x).normalized(),tilt)
	mound.scale = Vector3(1.1+shown[2]*.5,.3-.15*shown[2],1.1+shown[2]*.5)

func pressed():
	taps += 1

func tool(_name: String) -> Node3D:
	var thing := Node3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = .025
	stick.bottom_radius = .025
	land.part(thing,stick,Vector3(0,0,-.4),Vector3(1,1.4,1),"b08a5a").rotation.x = PI*.5
	return thing
