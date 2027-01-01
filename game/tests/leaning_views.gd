# The chart in the ledger and the small ones beside lessons (lean.gd, chart.gd):
# renders for solo play. SPOILERS. Needs a display. Not a pass/fail suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
#   --rendering-driver opengl3 --audio-driver Dummy -s tests/leaning_views.gd -- out=/tmp/leaning size=1280x720 new fighter orla
extends SceneTree

const T = preload("res://training.gd")
const PEOPLE := {
	"new":["Traveller",{}],
	"traveller":["Traveller",{"Fitness":6,"Endurance":5}],
	"fighter":["Fighter",{"Fitness":7,"Renewal":4,"Force":10,"Aim":8,"Footwork":7,"Dodge":6,"Poise":6}],
	"mauler":["Fighter",{"Fitness":7,"Force":32,"Fury":5,"Vanguard":30,"Aim":12,"Footwork":10}],
	"healer":["Healer",{"Fitness":7,"Kindling":14,"Mending":14,"Stewardship":8,"Reach":4}],
	"beacon":["Healer",{"Fitness":7,"Kindling":20,"Mending":18,"Stewardship":14,"Circle":10,"Wellspring":8}],
	"pip1":["Healer",{"Kindling":14,"Mending":14,"Moonlight":1}],
	"pip4":["Healer",{"Kindling":14,"Mending":14,"Moonlight":4}],
	"pip10":["Healer",{"Kindling":14,"Mending":14,"Moonlight":10}],
	"pip30":["Healer",{"Kindling":14,"Mending":14,"Moonlight":30}],
	"halfway":["Fighter",{"Fitness":7,"Watch":22,"Tending":24,"Force":6}],
}
var scene
var out := "user://"

func _initialize():
	run.call_deferred()

func be(who: String,told: Array):
	var b = scene.book
	b.profession = PEOPLE[who][0]
	b.lessons.clear()
	for skill in T.RANKS:
		b.lessons[skill] = T.threshold(PEOPLE[who][1].get(skill,0))
	b.visits = ["captain","hospice","drillmaster","mauler","halfway","ringkeeper","raiser","spring","guard","hollow","master"]
	b.visits.append_array(told.map(func(id): return "class "+id))
	b.heard = {}
	b.materials = {}
	scene.windows.skills.leaning = true
	scene.refresh()

func shot(label: String):
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+label+".png")
	print("Saved ",label)

func ledger(label: String,over:="",mouse:=Vector2(-1,-1)):
	scene.talk.hide()
	scene.windows.skills.open("ledger")
	scene.windows.skills.hover = mouse
	if over:
		scene.windows.skills.hover = scene.windows.skills.chart.position+scene.windows.skills.chart.at(scene.Services.Lean.DATA.classes[over].spot)
	scene.windows.skills.queue_redraw()
	await shot(label)

func speak(label: String,id: String,key:=""):
	scene.windows.close()
	var context: Dictionary = scene.context()
	context.company = 1
	scene.talk.begin(id,scene.book,context)
	if key:
		scene.apply_answer(scene.Services.answer(scene.book,id,key,true,context))
	await shot(label)

func run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var wanted := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			root.size = Vector2i(int(arg.trim_prefix("size=").get_slice("x",0)),int(arg.get_slice("x",1)))
		else:
			wanted.append(arg)
	DirAccess.make_dir_recursive_absolute(out)
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	scene.hint.hide()
	# Only the windows: the world behind them takes most of the time.
	root.disable_3d = true
	for name in wanted if wanted else ["new","books","fighter","healer","mauler","all","halfway","pip1","pip4","pip10","pip30","orla","hale","told","mab","tovin","oda"]:
		match name:
			"new":
				be("new",[])
				await ledger("ledger-new")
			"books":
				be("fighter",[])
				scene.book.collect("captain","Force")
				scene.windows.skills.leaning = false
				await ledger("ledger-books")
			"fighter":
				be("fighter",["mauler","anchor"])
				await ledger("ledger-fighter","anchor")
			"mauler":
				be("mauler",["mauler","anchor","wayfarer"])
				await ledger("ledger-mauler")
			"all":
				be("beacon",["fighter","healer","mauler","anchor","lifecaller","beacon","wayfarer"])
				await ledger("ledger-all","beacon")
			"pip1","pip4","pip10","pip30":
				be(name,[])
				await ledger("ledger-"+name)
			"healer":
				be("healer",["anchor"])
				await ledger("ledger-healer")
			"halfway":
				be("halfway",["wayfarer","fighter"])
				await ledger("ledger-halfway")
			"tovin":
				be("healer",[])
				await speak("talk-tovin","hospice")
			"oda":
				be("healer",[])
				await speak("talk-oda","ringkeeper","Is there a word for what you do?")
			_:
				be("fighter",[])
				scene.book.collect("captain","Force")
				match name:
					"orla": await speak("talk-orla","captain")
					"hale": await speak("talk-hale","drillmaster")
					"told": await speak("talk-hale-told","drillmaster","What do they call somebody like you?")
					"mab": await speak("talk-mab","halfway","What does that make you, halfway?")
	quit()
