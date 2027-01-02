# What a player sees of a lesson that wears away others (turning.gd): the teacher who warns
# them, the ledger before, while they are asked and as it goes on, and the small window too.
# Needs a display. Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/turning_views.gd -- out=/tmp/turning
extends SceneTree

const T = preload("res://training.gd")
const Coal = preload("res://coal.gd")
const Services = preload("res://services.gd")
const PEOPLE := {
	"fighter":["Fighter",{"Fitness":7,"Endurance":20,"Renewal":8,"Force":45,"Vanguard":30,"Aim":35,"Poise":35,"Footwork":30,"Dodge":25,"Challenge":8}],
	"healer":["Healer",{"Fitness":7,"Endurance":20,"Kindling":45,"Mending":45,"Solace":25,"Stewardship":25,"Reach":12,"Surge":10,"Circle":10,"Raising":8}],
}
var scene
var out := "user://"

func _initialize():
	run.call_deferred()

func be(who: String,lit:=true):
	var b = scene.book
	b.profession = PEOPLE[who][0]
	b.lessons.clear()
	b.practice = 0
	for skill in PEOPLE[who][1]:
		b.lessons[skill] = T.threshold(PEOPLE[who][1][skill])
		b.practice += b.lessons[skill]
	b.turning = b.Turning.blank()
	b.visits = ["captain","hospice","drillmaster","mauler","halfway","ringkeeper","raiser","spring","guard","bonesetter","master"]
	if lit:
		b.visits.append(Coal.LIT)
	b.heard = {}
	b.materials = {}
	b.starts = {}
	b.focus = ""
	b.exhausted = ""
	b.reserve = 0
	b.reviewing = ""
	scene.windows.skills.leaning = false
	b.apply_training()
	scene.refresh()

func shot(label: String):
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+label+".png")
	print("Saved ",label)

func ledger(label: String,press:=""):
	scene.talk.hide()
	scene.windows.skills.open("ledger")
	if press:
		scene.windows.skills.act([press,"train"])
	scene.windows.skills.queue_redraw()
	await shot(label)

func speak(label: String,id: String,keys:=[]):
	scene.windows.close()
	var context: Dictionary = scene.context()
	scene.book.reviewing = ""
	scene.talk.begin(id,scene.book,context)
	for key in keys:
		scene.apply_answer(Services.answer(scene.book,id,key,true,context))
	await shot(label)

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.hint.hide()
	root.disable_3d = true
	var b = scene.book
	be("fighter")
	await speak("talk-1-sorrel","hospice")
	await speak("talk-2-asked","hospice",["Mending"])
	await speak("talk-3-maud","bonesetter",["Reach"])
	b.collect("hospice","Mending")
	b.collect("bonesetter","Reach")
	b.collect("captain","Force")
	b.collect("guard","Poise")
	b.manage("Force","train")
	await ledger("ledger-1-at-home")
	await ledger("ledger-2-asked","Mending")
	b.manage("Mending","train")
	scene.refresh()
	await ledger("ledger-3-fading")
	be("fighter",false)
	await speak("talk-4-no-ember","hospice")
	be("healer")
	await speak("talk-5-orla","captain")
	await speak("talk-6-brunna","mauler",["Fury"])
	quit()
