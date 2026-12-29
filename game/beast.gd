extends Node3D

# How every animal is drawn (0.48). Each form is one skinned model made by
# tools/fauna, one draw, posed here bone by bone. Feet are placed first and
# the legs bent to reach them, so they hold the ground at any speed; the body,
# neck, ears and tail follow what the animal is doing (pose.gd).
#
# A node may be handed from one creature to another: build() again.

const Tone = preload("res://tone.gd")
const Pose = preload("res://pose.gd")
const FOLDER := "res://art/fauna/"

# What the body can be asked to do. Angles in degrees, up and right positive;
# the rest are shares of one unless noted.
enum {
	SINK,    # how far it settles toward the ground
	PITCH,   # chest up
	NECK,
	HEAD,
	JAW,     # open
	TAIL,    # up
	EAR,     # laid back; pricked is negative
	LIFT,    # metres off the ground
	WING,    # spread
	REAR,    # forefeet off the ground, hanging from the chest
	PAW,     # raking the ground with a forefoot
	SWAY,    # unsteady
	NIBBLE,  # picking at the ground
	STIFF,   # holds still: no idling
	SPLAY,   # feet out to the sides
	FADE,
	TUMBLE,  # over on its back, feet in the air (tall_tales.gd)
	CHANNELS,
}
# What each pose asks for, by family. A form adds to or replaces these.
const QUAD := {
	Pose.FEED:{NECK:-52,HEAD:-14,NIBBLE:1,TAIL:-4},
	Pose.WATCH:{NECK:11,HEAD:-3,EAR:-1,STIFF:1},
	Pose.WARN:{SINK:.10,NECK:-14,HEAD:8,JAW:.45,EAR:1,TAIL:18,STIFF:1},
	Pose.CHARGE:{NECK:-22,HEAD:4,EAR:1,TAIL:10,PITCH:-3},
	Pose.DAZED:{NECK:-26,HEAD:-10,SWAY:1,EAR:.6,TAIL:-10,SINK:.06},
	Pose.REST:{SINK:1,NECK:-6,HEAD:-6,TAIL:-16},
	Pose.CALL:{NECK:38,HEAD:34,JAW:.75,EAR:.7,STIFF:1},
	Pose.HIDE:{SINK:.95,NECK:-34,HEAD:14,EAR:1,STIFF:1},
	Pose.STALK:{SINK:.30,NECK:-22,HEAD:15,EAR:-1,TAIL:-10},
	Pose.FLY:{},
}
const BIRD := {
	Pose.FEED:{PITCH:-26,NECK:-46,HEAD:-24,NIBBLE:1},
	Pose.WATCH:{NECK:10,PITCH:6,STIFF:1},
	Pose.WARN:{NECK:-14,HEAD:8,JAW:.7,WING:.75,PITCH:8,STIFF:1},
	Pose.CHARGE:{PITCH:-14,NECK:-24,HEAD:14,JAW:.4,WING:.25},
	Pose.DAZED:{SWAY:1,NECK:-26,SINK:.12},
	Pose.FLY:{WING:1,LIFT:5.2,PITCH:4,NECK:-8},
	Pose.REST:{SINK:.92,NECK:-16},
	Pose.CALL:{NECK:22,HEAD:26,JAW:1,WING:.35,STIFF:1},
	Pose.HIDE:{SINK:.9,NECK:-30,PITCH:-8,STIFF:1},
	Pose.STALK:{PITCH:-10,NECK:-14,HEAD:8,STIFF:.6},
}
const BUG := {
	Pose.FEED:{PITCH:-7,NIBBLE:1},
	Pose.WATCH:{PITCH:5,STIFF:1},
	Pose.WARN:{PITCH:19,JAW:.9,REAR:1,STIFF:1},
	Pose.CHARGE:{PITCH:-5,JAW:.6,SINK:.12},
	Pose.DAZED:{SWAY:1,SINK:.25},
	Pose.REST:{SINK:.75,SPLAY:.25},
	Pose.CALL:{PITCH:24,JAW:1,REAR:1,STIFF:1},
	Pose.HIDE:{SINK:.92,SPLAY:.35,STIFF:1},
	Pose.STALK:{SINK:.3},
	Pose.FLY:{},
}
# kin: family. model: the file, or one for each variant id, the first being
# the usual. shadow: width and depth of the soft shade underneath. span: how
# long a stride is against the leg. bound: hind feet together. belly: how high
# the hips stay lying down. dye: how far a variant's tint turns the coat.
const FORMS := {
	"rodent":{"kin":"quad","model":"rodent","shadow":[.5,.42],"belly":.92,"leap":.25,"stream":6.0,"poses":{
		Pose.WATCH:{PITCH:48,REAR:1,NECK:-24,HEAD:-12,EAR:-1,STIFF:.7},
		Pose.FEED:{PITCH:14,REAR:.5,NECK:-22,HEAD:-8,NIBBLE:1}}},
	"hopper":{"kin":"quad","model":"hopper","shadow":[.9,.45],"belly":.66,"bound":true,"leap":.75,"flex":13.0,"span":1.7,"level":.5,"poses":{
		Pose.WATCH:{PITCH:46,REAR:1,NECK:-22,HEAD:-14,EAR:-1,STIFF:1},
		Pose.WARN:{PITCH:58,REAR:1,NECK:-34,HEAD:-10,EAR:1,JAW:.3},
		Pose.FEED:{PITCH:-6,NECK:-54,HEAD:16,NIBBLE:1},
		Pose.HIDE:{SINK:1,NECK:-26,HEAD:18,EAR:1.5,STIFF:1},
		Pose.CHARGE:{NECK:-14,EAR:1}}},
	"stoat":{"kin":"quad","model":"stoat","shadow":[1.1,.45],"belly":.55,"bound":true,"leap":.50,"flex":19.0,"span":2.1,"stream":8.0,"poses":{
		Pose.WATCH:{PITCH:64,REAR:1,NECK:-24,HEAD:-34,EAR:-1,STIFF:.8},
		Pose.WARN:{PITCH:16,NECK:14,HEAD:-18,JAW:.8,EAR:1,TAIL:34}}},
	"hound":{"kin":"quad","model":"hound","shadow":[1.5,.5],"belly":.26,"flex":10.0,"shine":.55,"poses":{
		Pose.CALL:{NECK:34,HEAD:46,JAW:.55,EAR:1,STIFF:1},
		Pose.FEED:{PITCH:-9,NECK:-66,HEAD:10,NIBBLE:.7}}},
	"wolf":{"kin":"quad","model":"wolf","shadow":[1.6,.5],"belly":.27,"flex":9.0,"shine":.35,"poses":{
		Pose.CALL:{NECK:34,HEAD:48,JAW:.55,EAR:1,TAIL:-6,STIFF:1},
		Pose.FEED:{PITCH:-9,NECK:-62,HEAD:10,NIBBLE:.7}}},
	"fox":{"kin":"quad","model":"fox","shadow":[.95,.45],"belly":.30,"flex":9.0,"leap":.12,"poses":{
		Pose.FEED:{PITCH:-10,NECK:-60,HEAD:12,NIBBLE:1},
		Pose.CALL:{NECK:26,HEAD:26,JAW:.8,EAR:.6,STIFF:1}}},
	"boar":{"kin":"quad","model":"boar","shadow":[1.7,.6],"belly":.46,"flex":5.0,"level":.2,"poses":{
		Pose.FEED:{PITCH:-7,NECK:-24,HEAD:-10,NIBBLE:1},
		Pose.WARN:{NECK:-16,HEAD:-8,PAW:1,EAR:1,TAIL:40,SINK:.05},
		Pose.CHARGE:{NECK:-15,HEAD:-10,EAR:1,TAIL:55,PITCH:-4}}},
	"bear":{"kin":"quad","model":"bear","shadow":[2.1,.6],"belly":.46,"flex":7.0,"poses":{
		Pose.WARN:{PITCH:64,REAR:1,NECK:-34,HEAD:-12,JAW:.9,EAR:.6,SWAY:.12},
		Pose.CALL:{PITCH:60,REAR:1,NECK:-14,HEAD:0,JAW:1,EAR:1,STIFF:1},
		Pose.FEED:{PITCH:-7,NECK:-44,HEAD:4,NIBBLE:1},
		Pose.CHARGE:{NECK:-16,HEAD:6,JAW:.6,EAR:1,PITCH:-3}}},
	"moose":{"kin":"quad","model":"moose","shadow":[2.5,.6],"belly":.27,"flex":4.0,"poses":{
		Pose.FEED:{PITCH:-10,NECK:-66,HEAD:20,NIBBLE:1},
		Pose.WARN:{NECK:-30,HEAD:-22,PAW:1,EAR:1.2,SWAY:.1},
		Pose.CHARGE:{NECK:-38,HEAD:-26,EAR:1.2},
		Pose.CALL:{NECK:14,HEAD:22,JAW:.8,EAR:.4,STIFF:1}}},
	"deer":{"kin":"quad","model":{"doe":"doe","stag":"stag"},"shadow":[1.5,.5],"belly":.27,"flex":8.0,"leap":.22,"poses":{
		Pose.FEED:{PITCH:-5,NECK:-88,HEAD:22,NIBBLE:1},
		Pose.WATCH:{NECK:12,HEAD:-6,EAR:-1,TAIL:24,STIFF:1},
		Pose.WARN:{NECK:-34,HEAD:-34,PAW:1,EAR:1,TAIL:20},
		Pose.CHARGE:{NECK:-52,HEAD:-34,EAR:1,TAIL:30},
		Pose.CALL:{NECK:16,HEAD:30,JAW:.8,EAR:.6,STIFF:1}}},
	"marmot":{"kin":"quad","model":"marmot","shadow":[.75,.5],"belly":.95,"leap":.3,"flex":10.0,"poses":{
		Pose.WATCH:{PITCH:70,REAR:1,NECK:-34,HEAD:-34,EAR:-1,STIFF:1},
		Pose.CALL:{PITCH:74,REAR:1,NECK:-28,HEAD:-22,JAW:1,TAIL:30,STIFF:1},
		Pose.WARN:{NECK:4,HEAD:4,JAW:.8,EAR:1,TAIL:40},
		Pose.FEED:{PITCH:-3,NECK:-24,HEAD:-10,NIBBLE:1}}},
	"mossback":{"kin":"quad","model":"mossback","shadow":[2.6,.6],"belly":.52,"rigid":true,"flex":0.0,"leap":0.0,"tuck":.42,"lean":.7,"poses":{
		Pose.WATCH:{NECK:18,HEAD:-10,STIFF:1},
		Pose.WARN:{PITCH:5,NECK:20,HEAD:-12,JAW:1,STIFF:1},
		Pose.FEED:{NECK:-22,HEAD:-6,NIBBLE:.6},
		Pose.CHARGE:{NECK:-4,JAW:.7},
		Pose.REST:{SINK:1},Pose.HIDE:{SINK:1,STIFF:1},
		Pose.CALL:{NECK:26,HEAD:4,JAW:1,STIFF:1}}},
	"toad":{"kin":"quad","model":"toad","shadow":[1.4,.6],"belly":.80,"rigid":true,"bound":true,"flex":0.0,"leap":1.7,"span":3.6,"lean":.6,"buries":true,"poses":{
		Pose.WATCH:{PITCH:9,NECK:4,STIFF:1},
		Pose.WARN:{PITCH:14,JAW:.25,SINK:-.35,STIFF:1},
		Pose.FEED:{NECK:-5,JAW:.3,NIBBLE:.4},
		Pose.CALL:{PITCH:12,JAW:.05,STIFF:1},
		Pose.CHARGE:{JAW:.6,PITCH:4},
		Pose.STALK:{SINK:.4}}},
	"seal":{"kin":"seal","model":"seal","shadow":[1.6,.55],"poses":{
		Pose.WATCH:{NECK:34,HEAD:-14,STIFF:1},Pose.WARN:{NECK:30,HEAD:0,JAW:.9,STIFF:1},Pose.CALL:{NECK:40,HEAD:22,JAW:.9,STIFF:1},
		Pose.FEED:{NECK:-14,HEAD:-14,NIBBLE:1},Pose.REST:{SINK:0,NECK:-20,HEAD:4,PITCH:-1},
		Pose.HIDE:{SINK:1,NECK:-10,STIFF:1},Pose.STALK:{SINK:.45,NECK:4},Pose.CHARGE:{NECK:14,JAW:.7},Pose.DAZED:{SWAY:1,NECK:-14}}},
	"strider":{"kin":"bird","model":"strider","shadow":[1.2,.5],"belly":.22,"span":1.15,"beat":2.6,"dye":.42,"poses":{
		Pose.FEED:{PITCH:-22,NECK:-84,HEAD:14,NIBBLE:1},
		Pose.REST:{SINK:.9,NECK:-20,PITCH:-4}}},
	"heron":{"kin":"bird","model":"heron","shadow":[.9,.5],"belly":.22,"beat":2.0,"glides":true,"poses":{
		Pose.FEED:{PITCH:-20,NECK:-54,HEAD:4,NIBBLE:.55,STIFF:.8},
		Pose.FLY:{WING:1,LIFT:6.2,PITCH:4,NECK:14,HEAD:-10}}},
	"piper":{"kin":"bird","model":"piper","shadow":[.32,.4],"belly":.62,"beat":8.0,"trips":3.2,"poses":{
		Pose.FLY:{WING:1,LIFT:4.0,PITCH:2},
		Pose.FEED:{PITCH:-24,NECK:-34,HEAD:-10,NIBBLE:1}}},
	"grouse":{"kin":"bird","model":"grouse","shadow":[.6,.45],"belly":.70,"beat":7.0,"fans":true,"poses":{
		Pose.WARN:{NECK:10,HEAD:-10,TAIL:66,WING:.35,PITCH:8,STIFF:1},
		Pose.CALL:{NECK:20,HEAD:6,TAIL:72,WING:.55,JAW:1,PITCH:12,STIFF:1},
		Pose.FLY:{WING:1,LIFT:4.2,PITCH:6}}},
	"gull":{"kin":"bird","model":"gull","shadow":[.6,.4],"belly":.45,"beat":2.7,"glides":true,"poses":{
		Pose.FLY:{WING:1,LIFT:6.0,PITCH:2}}},
	"weaver":{"kin":"bug","model":"weaver","shadow":[1.8,.5],"belly":.62,"shine":.9,"dye":.8,"poses":{
		# Its belly on the ground and its knees in the air: one that lies in wait (0.77).
		Pose.HIDE:{SINK:1.95,SPLAY:1.8,PITCH:-3,STIFF:1},Pose.STALK:{SINK:.9,SPLAY:.6,PITCH:-4}}},
	"crab":{"kin":"bug","model":"crab","shadow":[1.3,.5],"belly":.50,"bury":.72,"sideways":true,"buries":true,"poses":{
		Pose.WARN:{PITCH:12,JAW:1,STIFF:1},Pose.CALL:{PITCH:14,JAW:1},Pose.CHARGE:{PITCH:4,JAW:.8}}},
	"ant":{"kin":"bug","model":{"scout":"scout","forager":"scout","worker":"scout","broodling":"scout",
		"warrior":"warrior","maw":"warrior","guard":"warrior","warden":"warrior","queen":"warrior"},
		"shadow":[1.6,.5],"belly":.62,"span":1.25,"bury":.55,"buries":true,"mire":Color("4f2c22"),"poses":{}},
	# 0.77
	"lynx":{"kin":"quad","model":"lynx","shadow":[1.2,.5],"belly":.26,"flex":12.0,"leap":.16,"shine":.6,"poses":{
		Pose.WARN:{SINK:.22,NECK:-6,HEAD:6,JAW:.9,EAR:1.3,PITCH:-4,STIFF:1},
		Pose.CALL:{NECK:20,HEAD:24,JAW:.8,EAR:.8,STIFF:1},
		Pose.FEED:{PITCH:-8,NECK:-52,HEAD:10,NIBBLE:.7}}},
	"gulon":{"kin":"quad","model":"gulon","shadow":[1.3,.55],"belly":.52,"flex":9.0,"bound":true,"leap":.12,"poses":{
		Pose.WARN:{PITCH:10,NECK:4,HEAD:-8,JAW:1,EAR:1,TAIL:34,STIFF:1},
		Pose.FEED:{PITCH:-5,NECK:-34,HEAD:2,NIBBLE:1}}},
	"newt":{"kin":"quad","model":"newt","shadow":[1.3,.5],"belly":.55,"flex":0.0,"leap":0.0,"span":1.5,"shine":.4,"poses":{
		Pose.WATCH:{PITCH:7,NECK:10,STIFF:1},
		Pose.WARN:{PITCH:9,NECK:12,JAW:.9,TAIL:26,STIFF:1},
		Pose.FEED:{NECK:-12,NIBBLE:.6},
		Pose.CHARGE:{NECK:-4,JAW:.7,PITCH:-2},
		Pose.CALL:{PITCH:12,NECK:18,JAW:.8,STIFF:1},
		Pose.HIDE:{SINK:1,NECK:-6,STIFF:1}}},
	"beetle":{"kin":"bug","model":"beetle","shadow":[1.6,.55],"belly":.52,"poses":{
		Pose.WARN:{PITCH:16,JAW:.8,REAR:.8,STIFF:1},
		Pose.CHARGE:{PITCH:-9,SINK:.15}}},
	# Its body is moved by grafted.gd. SINK folds it up into a stone, SPLAY keeps
	# it low, REAR raises the long arm, NECK lifts the hanging head to look.
	"grafted":{"kin":"grafted","model":"grafted","shadow":[1.15,.55],"span":1.9,"reach":2.3,"lean":.8,"linger":9.0,"poses":{
		Pose.WATCH:{NECK:38,STIFF:1},
		Pose.WARN:{REAR:1,NECK:52,STIFF:1},
		Pose.CHARGE:{SPLAY:.35,PITCH:-5,NECK:24},
		Pose.DAZED:{SWAY:1,SPLAY:.4,NECK:-10},
		Pose.REST:{SINK:1,STIFF:1},Pose.HIDE:{SINK:1,STIFF:1},
		Pose.STALK:{SPLAY:1,NECK:16},
		Pose.CALL:{PITCH:10,NECK:60,STIFF:1},
		Pose.FEED:{SPLAY:.7,NECK:-6}}},
	# The Upper Lakes (lake_life.gd). draught: it swims, and lies so many metres deep
	# in the water. dives: LIFT below nothing takes it under.
	"caribou":{"kin":"quad","model":{"caribou_bull":"caribou_bull","caribou":"caribou"},"shadow":[1.8,.55],"belly":.30,"flex":5.0,"leap":.12,"poses":{
		Pose.FEED:{PITCH:-6,NECK:-78,HEAD:24,NIBBLE:1},
		Pose.WATCH:{NECK:16,HEAD:-4,EAR:-1,STIFF:1},
		Pose.WARN:{NECK:-36,HEAD:-30,PAW:1,EAR:1,TAIL:20},
		Pose.CHARGE:{NECK:-50,HEAD:-34,EAR:1,TAIL:30},
		Pose.CALL:{NECK:10,HEAD:24,JAW:.7,EAR:.5,STIFF:1}}},
	"loon":{"kin":"bird","model":"loon","shadow":[.8,.25],"belly":.9,"beat":5.0,"draught":.145,"poses":{
		Pose.EASY:{NECK:-4},
		Pose.FEED:{NECK:-70,HEAD:-6,PITCH:-2,NIBBLE:.2},
		Pose.WATCH:{NECK:14,HEAD:-4,STIFF:1},
		Pose.CALL:{NECK:26,HEAD:30,JAW:.55,STIFF:1},
		Pose.WARN:{NECK:-10,PITCH:-10,STIFF:1},
		Pose.REST:{NECK:-34,HEAD:8,STIFF:1},
		Pose.HIDE:{PITCH:-34,NECK:-24,LIFT:-1.5,STIFF:1}}},
	"beaver":{"kin":"quad","model":"beaver","shadow":[1.1,.5],"belly":.78,"flex":5.0,"leap":.10,"span":1.3,"draught":.27,"dives":true,"poses":{
		Pose.FEED:{PITCH:26,NECK:-22,HEAD:-10,NIBBLE:1,REAR:.55},
		Pose.WATCH:{PITCH:10,NECK:12,HEAD:-6,EAR:-1,STIFF:1},
		Pose.CALL:{PITCH:-12,TAIL:88,NECK:-6,STIFF:1},
		Pose.HIDE:{PITCH:-16,NECK:-16,TAIL:-8,LIFT:-1.6,STIFF:1}}},
	"otter":{"kin":"quad","model":"otter","shadow":[1.2,.5],"belly":.55,"bound":true,"leap":.55,"flex":17.0,"span":1.9,"stream":8.0,"draught":.255,"dives":true,"poses":{
		Pose.WATCH:{PITCH:60,REAR:1,NECK:-24,HEAD:-32,EAR:-1,STIFF:.7},
		Pose.FEED:{PITCH:-6,NECK:-34,HEAD:2,NIBBLE:1},
		Pose.REST:{SINK:1,NECK:-4,HEAD:-4,SWAY:.9},
		Pose.HIDE:{PITCH:-20,NECK:-12,LIFT:-1.4,STIFF:1}}},
	"camp_jay":{"kin":"bird","model":"camp_jay","shadow":[.36,.42],"belly":.62,"beat":5.4,"poses":{
		Pose.FEED:{PITCH:-30,NECK:-40,HEAD:-12,NIBBLE:1},
		Pose.WATCH:{NECK:12,PITCH:8,STIFF:.7},
		Pose.CALL:{NECK:16,HEAD:12,JAW:1,TAIL:18,WING:.2,STIFF:1},
		Pose.FLY:{WING:1,LIFT:3.4,PITCH:3}}},
	"wisp":{"kin":"wisp","model":"","shadow":[.9,.12],"poses":{}},
	# What the loggers tell of (tall_tales.gd, tools/fauna/tales.py).
	# slant: the slope, rising to its left, on which its uneven legs put it upright.
	"slantback":{"kin":"quad","model":"slantback","shadow":[2.1,.6],"belly":.50,"flex":5.0,"slant":.42,"lies":.46,"dye":.55,"poses":{
		Pose.WARN:{NECK:-34,HEAD:-30,PAW:1,EAR:1,STIFF:1},
		Pose.CHARGE:{NECK:-40,HEAD:-34,EAR:1.2,PITCH:-3},
		Pose.DAZED:{SWAY:1.5,NECK:6,HEAD:4,EAR:.8,JAW:.5},
		Pose.REST:{TUMBLE:1,JAW:.8,EAR:.8,NECK:12},
		Pose.CALL:{NECK:26,HEAD:26,JAW:.9,EAR:.6,STIFF:1}}},
	"candle_moth":{"kin":"moth","model":"candle_moth","shadow":[.34,.25],"poses":{}},
	# CALL is weeping, STALK coming nearer, WATCH not daring to, FEED sitting by somebody.
	# HIDE is what is left when it has gone to pieces, REST that it isn't there.
	"sorry":{"kin":"quad","model":"sorry","shadow":[.72,.5],"belly":.62,"flex":0.0,"leap":0.0,"sorry":true,"poses":{
		Pose.CALL:{PITCH:40,REAR:.8,SINK:.35,NECK:-66,HEAD:-34,EAR:.1,TAIL:42},
		Pose.WATCH:{PITCH:20,REAR:.35,SINK:.45,NECK:-26,HEAD:-16,EAR:.1,STIFF:1,TAIL:24},
		Pose.STALK:{SINK:.12,NECK:-34,HEAD:-8,EAR:.1},
		Pose.FEED:{PITCH:46,REAR:.45,SINK:.5,NECK:-20,HEAD:-20,EAR:.1,TAIL:48},
		Pose.HIDE:{SINK:1,NECK:-40,EAR:.1},Pose.REST:{SINK:1,NECK:-40,EAR:.1}}},
	# FEED is picking up what has fallen off it.
	"bailiff":{"kin":"quad","model":"bailiff","shadow":[2.9,.6],"belly":.40,"flex":4.0,"washing":true,"poses":{
		Pose.FEED:{PITCH:-13,NECK:-46,HEAD:-6,NIBBLE:.8,EAR:.4},
		Pose.WARN:{NECK:-20,HEAD:-22,PAW:1,EAR:1,JAW:.35,SWAY:.1},
		Pose.CHARGE:{NECK:-34,HEAD:-24,EAR:1.2,PITCH:-3},
		Pose.CALL:{PITCH:26,REAR:.9,NECK:4,HEAD:10,JAW:1,EAR:1,STIFF:1}}},
}
const FALLBACK := "weaver"
const JOLT := .24        # seconds a creature takes to get over a blade
# What sets the castes of a hive apart (0.49), by variant: how big the head and
# jaws are, and how long the body behind. Anyone else has neither changed.
const CASTES := {
	"redjaw_forager":[.92,1.0],
	"redjaw_worker":[1.12,1.12],
	"redjaw_maw":[1.35,.88],
	"redjaw_guard":[1.18,1.0],
	"redjaw_warden":[1.14,1.05],
	"redjaw_broodling":[1.15,.78],
	"redjaw_queen":[.92,1.62],
}

static var _skin: ShaderMaterial
var fur: ShaderMaterial
static var _rigs := {}     # model name -> Rig, measured once
static var _asked := {}    # form/pose -> what the body is asked

# What bending one leg needs: its joints, lengths, and how its long bones lie.
class Leg:
	var a := 0
	var b := 0
	var c := 0
	var t := 0
	var up := 0
	var pair := 0
	var side := 1.0
	var hip := Vector3.ZERO
	var tip := Vector3.ZERO
	var foot := Vector3.ZERO     # ankle to tip
	var one := 0.0
	var two := 0.0
	var bend := Vector3.BACK
	var rest_one := Basis()
	var rest_two := Basis()

# One model's measurements, shared by every animal that uses it.
class Rig:
	var scene: PackedScene
	var bones := {}
	var parent := PackedInt32Array()
	var place := PackedVector3Array()   # from the parent
	var at := PackedVector3Array()      # from the ground
	var limbs: Array[Leg] = []
	var pairs := 0
	var leg := .5      # hip to the ground
	var belly := .2    # what lies between the hips and the ground when it lies down
	var triangles := 0

var form := ""
var model := ""
var size := 1.0
var rig: Rig
var body: Node3D
var skeleton: Skeleton3D
var hip_low := .35       # hips above the ground lying down, as a share of the leg
var skin: MeshInstance3D
var shade: MeshInstance3D
var look := {}
var known = null          # the definition it was last shown with
var asked := {}
var pose_ := -1

var last := Vector2.ZERO
var stood := Vector3.INF     # the ground under it, last time,
var raised := Vector3.ZERO   # and how far above that it was drawn: afloat, or up a trunk
var stride := 0.0        # how many strides it has walked
var speed := 0.0
var moving := 0.0
var collapse := 0.0
var lunging := 0.0
var struck := 0.0
var due := 0.0           # seconds until a blade gets here (blows.gd), below 0 since it did
var braced := false
var jolt := 1.0          # how hard it was hit, beside a sword
var cut_down := false    # it fell to a blade, so not before the blade was here
var mud := 0.0
var risen := 0.0
var slope := 0.0
var felt := Vector2.INF  # where the slope was last taken
var seed_ := 0.0
var now := PackedFloat32Array()
var want := PackedFloat32Array()
var basis_of: Array[Basis] = []
var spot_of := PackedVector3Array()
var worn := Vector3(-1,-1,-1)
var dyed := Color(0,0,0,-1)
var bank := 0.0
var turned := 0.0        # how far a crab goes sideways
# Metres of water standing on the ground here. Whoever draws the animal may
# set it before show_state; long legs wade, the rest swim. 0 is dry land.
var water := 0.0
var float_ := 0.0
var swims := false       # whether it is out on open water, for whatever has a draught,
var afloat := 0.0        # and how deep in it it lies
var drawn_at := -1000.0  # and where the water stands on it
var glow: MultiMeshInstance3D
# The hive's own (0.49): its caste, whether its den is about to boil over, and
# whether it is still in its egg.
var caste: Array = []
var restless := false
var egg := false
var shell: MeshInstance3D
var toward := Vector3.ZERO  # which way the flame is that it catches (grafted.gd)
var puppet                  # what moves a body no family fits (grafted.gd)
var swinging := 0.0          # seconds of its strike still to come
var shell_skin: ShaderMaterial

static func model_for(definition: Dictionary) -> String:
	var known: Dictionary = FORMS.get(definition.get("shape",""),FORMS[FALLBACK])
	if known.model is String:
		return known.model
	var id: String = definition.get("id","")
	for word in known.model:
		if word in id:
			return known.model[word]
	return known.model.values()[0]

static func measure(name_: String) -> Rig:
	if _rigs.has(name_):
		return _rigs[name_]
	var r := Rig.new()
	r.scene = load(FOLDER+name_+".glb")
	var made := r.scene.instantiate()
	var bare: Skeleton3D = made.find_children("*","Skeleton3D",true,false)[0]
	for i in bare.get_bone_count():
		var up := bare.get_bone_parent(i)
		r.bones[bare.get_bone_name(i)] = i
		r.parent.append(up)
		r.place.append(bare.get_bone_rest(i).origin)
		r.at.append(r.place[i]+(r.at[up] if up>=0 else Vector3.ZERO))
	while r.bones.has("leg%da_L" % r.pairs):
		for side in ["_L","_R"]:
			r.limbs.append(joint(r,"leg%d" % r.pairs,side))
		r.pairs += 1
	if r.pairs:
		r.leg = r.at[r.limbs[-1].a].y
	for part: MeshInstance3D in made.find_children("*","MeshInstance3D",true,false):
		for s in part.mesh.get_surface_count():
			r.triangles += part.mesh.surface_get_array_index_len(s)/3
	made.free()
	_rigs[name_] = r
	return r

static func joint(r: Rig,pair: String,side: String) -> Leg:
	var l := Leg.new()
	l.a = r.bones[pair+"a"+side]
	l.b = r.bones[pair+"b"+side]
	l.c = r.bones[pair+"c"+side]
	l.t = r.bones[pair+"t"+side]
	var hip: Vector3 = r.at[l.a]
	var knee: Vector3 = r.at[l.b]
	var ankle: Vector3 = r.at[l.c]
	var tip: Vector3 = r.at[l.t]
	var line := (ankle-hip).normalized()
	var bend := (knee-hip)-line*(knee-hip).dot(line)
	if bend.length()<.004:
		bend = Vector3(0,0,1)
	bend = bend.normalized()
	var axis := bend.cross(line).normalized()
	var one := (knee-hip).normalized()
	var two := (ankle-knee).normalized()
	l.up = r.parent[l.a]
	l.hip = hip
	l.tip = tip
	l.foot = tip-ankle
	l.one = hip.distance_to(knee)
	l.two = knee.distance_to(ankle)
	l.bend = bend
	l.rest_one = Basis(one,axis,one.cross(axis)).transposed()
	l.rest_two = Basis(two,axis,two.cross(axis)).transposed()
	l.side = -1.0 if side=="_L" else 1.0
	l.pair = int(pair.trim_prefix("leg"))
	return l

func build(definition: Dictionary):
	var shape: String = definition.get("shape","")
	form = shape if FORMS.has(shape) else FALLBACK
	look = FORMS[form]
	hip_low = look.get("belly",.35)
	pose_ = -1
	known = definition
	caste = CASTES.get(definition.get("id",""),[])
	size = definition.get("scale",1.0)
	if not _skin:
		_skin = ShaderMaterial.new()
		_skin.shader = preload("res://art/fur.gdshader")
		_skin.set_shader_parameter("coat",load(FOLDER+"coat.png"))
	# The footing is a child, so it grows with the variant's scale.
	if not shade:
		shade = preload("res://daylight.gd").footing(self,look.shadow[0],look.shadow[1])
	else:
		shade.mesh.size = Vector2.ONE*look.shadow[0]
		shade.material_override = preload("res://daylight.gd").shade_of(look.shadow[1])
	var wanted := model_for(definition)
	if puppet and form!="grafted":
		puppet.let_go()
		puppet = null
	if glow:
		glow.visible = form=="wisp"
	if form=="wisp":
		if skeleton:
			body.free()
			skeleton = null
		model = wanted
		light_up()
	elif wanted!=model or not skeleton:
		if skeleton:
			body.free()
		model = wanted
		rig = measure(model)
		body = rig.scene.instantiate()
		var made := body
		add_child(made)
		skeleton = made.find_children("*","Skeleton3D",true,false)[0]
		skin = made.find_children("*","MeshInstance3D",true,false)[0]
		# A coat of its own: it says how hurt or muddy this one is (0.88.1, hair.gd give).
		fur = _skin.duplicate()
		skin.material_override = fur
		basis_of.resize(rig.parent.size())
		spot_of.resize(rig.parent.size())
	if form=="grafted" and not puppet:
		puppet = preload("res://grafted.gd").new(self)
	shade.visible = true
	drawn_at = NAN
	if body:
		body.visible = true
	shade.scale = Vector3.ONE
	seen_ = false
	wet = 0.0
	if puddle:
		puddle.visible = false
	worn = Vector3(-1,-1,-1)
	dyed = Color(0,0,0,-1)
	toward = Vector3.ZERO
	now.resize(CHANNELS)
	now.fill(0)
	want.resize(CHANNELS)
	seed_ = fposmod(get_instance_id()*.6180339,1.0)*20
	reset_stride()

func reset_stride():
	last = Vector2.ZERO
	stride = 0
	speed = 0
	moving = 0
	felt = Vector2.INF
	bank = 0
	turned = 0
	risen = 0
	owed = 0
	moved = false
	raised = Vector3.ZERO
	float_ = 0
	afloat = 0.0
	seen_ = false
	wet = 0
	now.fill(0)
	rotation = Vector3.ZERO
	if puppet:
		puppet.reset()
		puppet.mend()

# What a pose asks of this form: the family's own, then the form's.
func asks(pose: int) -> Dictionary:
	var key := form+str(pose)
	if not _asked.has(key):
		var family: Dictionary = {"quad":QUAD,"bird":BIRD,"bug":BUG}.get(look.kin,QUAD)
		var own: Dictionary = look.get("poses",{})
		_asked[key] = own.get(pose,family.get(pose,{}))
	return _asked[key]

# Everything about it at once. The game itself moves a creature on every step and shapes
# it once a picture, however many steps that took, as it does people (companion.gd).
func show_state(s,land,dt:=0.0):
	move(s,land,dt)
	take_shape(land)

var actor                # the creature this is a picture of
var owed := 0.0          # seconds since it last took shape
var moved := false       # whether there has been a step since

func move(s,land,dt: float):
	if not is_same(s.definition,known):
		known = s.definition
		if form!=known.get("shape","") or model_for(known)!=model or caste!=CASTES.get(known.get("id",""),[]):
			build(known)
	visible = s.health>0 or (s.dead_time<look.get("linger",.86) and s.flash>0)
	size = s.definition.scale
	if puppet and s.get("id"):
		# No two the same size, and always the same for the same one.
		size *= .9+.2*fposmod(s.id*.6180339,1.0)
	if not visible:
		reset_stride()
		return
	var yaw := -atan2(s.facing.x,s.facing.y)
	if last == Vector2.ZERO:
		last = s.point
		rotation.y = yaw
		settle(s)
	var spot: Vector3 = land.at(s.point.x,s.point.y)
	var jumped := stood.distance_squared_to(spot)>2.25
	stood = spot
	position = spot+raised
	if jumped:
		last = s.point
		reset_physics_interpolation()
	actor = s
	owed += dt
	moved = true

# A step's worth of easing toward something, for as many steps as there were.
static func share(rate: float,dt: float) -> float:
	return 1.0-pow(1.0-rate/60.0,dt*60.0)

const OFF_SCREEN := 10.0 # metres beyond the edge: some fly, and all have a shadow

# view: the camera's frustum. Nothing is worked out for a creature outside it. It has the
# time it was away behind it when it comes in. What trails a thread is never left out,
# for the thread may be in sight when it isn't (grafted.gd).
func take_shape(land,view:=[]):
	if not moved:
		return
	for plane in view if not puppet else []:
		if plane.distance_to(position)>OFF_SCREEN*maxf(1,size):
			return
	moved = false
	var s = actor
	var dt := owed
	owed = 0
	position = stood
	var yaw := -atan2(s.facing.x,s.facing.y)
	var step: Vector2 = s.point-last
	last = s.point
	var travel := step.length()
	if dt>0:
		speed = lerpf(speed,travel/dt,1-exp(-dt*9))
	moving = move_toward(moving,1.0 if travel>.0008*maxf(1,dt*60) else 0.0,dt*6)
	if dt>0:
		bank = lerpf(bank,clampf(angle_difference(rotation.y,yaw)*4.0,-.7,.7),share(4,dt))
	rotation.y = lerp_angle(rotation.y,yaw,share(14,dt))
	clock = s.clock
	lie_on(land,s.point,dt)
	collapse = smoothstep(.02,.57,s.dead_time) if s.health<=0 else 0.0
	struck = .65*maxf(0,s.flash-(s.dead_time if s.health<=0 else 0.0))/.16
	if braced:
		# Not before the blade is here, and then for a little longer.
		due -= dt
		struck = .7*clampf(1+due/(JOLT*jolt),0,1) if due<=0 else 0.0
		braced = due>-JOLT*jolt
	if s.health>0:
		cut_down = false
	elif cut_down:
		collapse = smoothstep(.14,.60,s.dead_time)
	swinging = s.lunge
	lunging = sin(PI*s.lunge/.28)*(1-collapse)
	if form=="ant":
		restless = s.restless
		egg = s.in_egg()
		body.visible = not egg
		if shell:
			shell.visible = egg
	feel(s,dt)
	var forward := 1.0 if step.dot(s.facing)>=-.0001 else -1.0
	walk(travel*forward/size)
	match look.kin:
		"quad": quad()
		"bird": bird()
		"bug":
			if egg:
				clutch()
			else:
				bug(s,dt)
		"seal": seal()
		"grafted": puppet.move(s,land,dt,travel)
		"wisp": wisp(s,dt)
		"moth": moth(s,dt)
	if look.has("sorry"):
		go_to_pieces(s,dt)
	if water>0 or float_>0:
		# Feet reach the bottom until it is over their hips; then they swim.
		var deep: float = rig.leg*size*(.95 if look.kin=="bird" else .8) if rig else 9.0
		float_ = lerpf(float_,maxf(0,water-deep),share(5,dt))
		position.y += float_
	if look.has("draught"):
		# The land's height out there is the water's own (sea.gd LOW), so what swims lies in it.
		afloat = lerpf(afloat,look.draught*size if swims else 0.0,share(7,dt))
		position.y -= afloat
		if swims:
			rotation.x = 0
		var line: float = stood.y if swims else -1000.0
		if line!=drawn_at:
			drawn_at = line
			fur.set_shader_parameter("waterline",line)
			shade.visible = not swims
		# Down there nobody sees it, nor its shadow.
		body.visible = risen>-.75 or collapse>0
	if look.get("dives",false):
		position.y += minf(0,risen)
	raised = position-stood
	scale = Vector3.ONE*size*(1-.99*smoothstep(.63,.86,s.dead_time if s.health<=0 and not look.has("linger") else 0.0))
	colour(s)

# A blade is on its way round and will be here in a moment.
func brace(wait: float,last:=false,hard:=1.0):
	jolt = hard
	due = wait
	braced = true
	cut_down = last

# Start in the pose, not moving into it, when an animal first comes in sight.
func settle(s):
	for k in 3:
		feel(s,10.0)

# Nose up a hill and down the far side. Two readings, only after it has moved.
func lie_on(land,p: Vector2,dt: float):
	if p.distance_squared_to(felt)>.02:
		felt = p
		var ahead := Vector2(-sin(rotation.y),cos(rotation.y))*.5*size
		var rise: float = land.at(p.x+ahead.x,p.y+ahead.y).y-land.at(p.x-ahead.x,p.y-ahead.y).y
		slope = clampf(atan2(rise,size),-.5,.5)*look.get("lean",.85)
	rotation.x = lerpf(rotation.x,slope,share(8,dt)) if dt>0 else slope
	if look.has("slant"):
		aslant(land,p,dt)

# One with short legs on its left stands straight only with the hill on that side. On the
# flat it leans, and the other way about it leans twice as far.
func aslant(land,p: Vector2,dt: float):
	var left := Vector2(-cos(rotation.y),-sin(rotation.y))*.5*size
	var rise: float = land.at(p.x+left.x,p.y+left.y).y-land.at(p.x-left.x,p.y-left.y).y
	var ground := atan2(rise,size)
	var lean: float = lerpf(clampf(atan(look.slant)-ground,-.2,.95),-ground,maxf(clampf(now[TUMBLE],0,1),collapse))
	rotation.z = lerpf(rotation.z,lean,share(6,dt)) if dt>0 else lean

# Ease every part of the body toward what the pose asks.
func feel(s,dt: float):
	want.fill(0)
	var pose = s.get("pose")
	pose = int(pose) if pose!=null else Pose.EASY
	# A plain ambusher at rest lies in wait, as it did before poses were sent.
	if pose==Pose.EASY and s.definition.get("habit","")=="ambusher" and not s.alert and s.flash<=0 and moving<.2:
		pose = Pose.HIDE
	if s.definition.get("habit","")=="swarm":
		pose = bearing(s)
	if pose!=pose_:
		pose_ = pose
		asked = asks(pose)
	var ask := asked
	for k in ask:
		want[k] = ask[k]
	if s.alert and pose==Pose.EASY:
		want[EAR] = .8
		want[NECK] = -9*look.get("temper",1.0)
		want[JAW] = .18
	if s.health<=0:
		want.fill(0)
	var part := 1-exp(-dt*9)
	for k in CHANNELS:
		now[k] = lerpf(now[k],want[k],part)
	# Up into the air and down again takes a second or two, not a blink.
	now[LIFT] = lerpf(risen,want[LIFT],1-exp(-dt*1.5)) if dt<5 else want[LIFT]
	risen = now[LIFT]
	mud = move_toward(mud,.6 if want[SINK]>.8 and look.get("buries",false) else 0.0,dt*(1.2 if want[SINK]>.8 else 6.0))

# A hive is read by its bearing, which follows from what a client is told of it
# anyway (0.49). A maw lies half hidden in the floor. A den about to boil over
# rears up and opens its jaws. One that has noticed somebody puts its head
# down and comes.
func bearing(s) -> int:
	if s.alert:
		return Pose.CHARGE
	if s.restless:
		return Pose.WARN
	if s.definition.get("lies_low",0.0)==1 and s.flash<=0 and moving<.2:
		return Pose.HIDE
	return Pose.EASY

func colour(s):
	if not skeleton:
		return
	var coat: Color = s.definition.tint
	var dye := Color(coat.r,coat.g,coat.b,0.0 if coat==Color.WHITE else look.get("dye",.62))
	if dye!=dyed:
		dyed = dye
		fur.set_shader_parameter("dye",Tone.ink4(dye))
		var mire: Color = look.get("mire",Color(.55,.50,.40))
		fur.set_shader_parameter("mire",Vector3(mire.r,mire.g,mire.b))
	var shine: float = look.get("shine",0.0)*(1.0 if s.alert else .25)
	var mood := Vector3(snappedf(struck,.02),snappedf(mud,.02),snappedf(shine,.05))
	if look.kin=="moth":
		mood.z = snappedf(fed*(.62+.12*wave(5.0)),.05)
	if puppet:
		# Below nothing: it is blue light that it catches.
		mood.z = snappedf(puppet.caught if puppet.caught>=puppet.blue else -puppet.blue,.01)
		if puppet.flame.distance_squared_to(toward)>.002:
			toward = puppet.flame
			fur.set_shader_parameter("mire",toward)
	if mood!=worn:
		worn = mood
		fur.set_shader_parameter("mood",mood)

# ------------------------------------------------------------------ bones

func turn(bone: int,by: Basis):
	var up := rig.parent[bone]
	basis_of[bone] = basis_of[up]*by
	spot_of[bone] = spot_of[up]+basis_of[up]*rig.place[bone]
	skeleton.set_bone_pose_rotation(bone,by.get_rotation_quaternion())

static func tilt(pitch: float,yaw:=0.0,roll:=0.0) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(pitch),deg_to_rad(yaw),deg_to_rad(roll)))

func hold(name_: String,by: Basis):
	var bone: int = rig.bones.get(name_,-1)
	if bone>=0:
		turn(bone,by)

# The hips: every other bone hangs from them.
func seat(offset: Vector3,by: Basis):
	basis_of[0] = by
	spot_of[0] = rig.place[0]+offset
	skeleton.set_bone_pose_position(0,spot_of[0])
	skeleton.set_bone_pose_rotation(0,by.get_rotation_quaternion())

# Bend a leg so its foot stands at a spot, its last bone turned by foot.
func reach(l: Leg,tip: Vector3,foot: Basis,grown:=1.0):
	var up: int = l.up
	var frame := basis_of[up]
	var hip := spot_of[up]+frame*rig.place[l.a]
	var ankle := tip-foot*l.foot*grown
	var line := ankle-hip
	var one: float = l.one*grown
	var two: float = l.two*grown
	if look.kin=="grafted":
		skeleton.set_bone_pose_scale(l.a,Vector3.ONE*grown)
	var far := clampf(line.length(),absf(one-two)*1.06+.001,(one+two)*.998)
	line = line.normalized() if not line.is_zero_approx() else Vector3.DOWN
	var bend: Vector3 = frame*l.bend
	bend = bend-line*bend.dot(line)
	bend = bend.normalized() if bend.length_squared()>1e-6 else Vector3(0,0,1)
	var c := clampf((one*one+far*far-two*two)/(2*one*far),-1,1)
	var knee := line*(one*c)+bend*(one*sqrt(1-c*c))
	var u := knee/one
	var v := (line*far-knee)/two
	var axis := bend.cross(line)
	var first: Basis = Basis(u,axis,u.cross(axis))*l.rest_one
	var second: Basis = Basis(v,axis,v.cross(axis))*l.rest_two
	skeleton.set_bone_pose_rotation(l.a,(frame.transposed()*first).get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(l.b,(first.transposed()*second).get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(l.c,(second.transposed()*foot).get_rotation_quaternion())

# ------------------------------------------------------------------ gaits

var span := 1.0      # metres to a stride
var duty := .6       # the share of a stride each foot is on the ground
var quick := 0.0     # speed against leg length: walks under .6, gallops over 2

# Longer strides at speed. A foot on the ground moves back exactly as fast as
# the body moves on, so it never slides.
func walk(travel: float):
	var leg: float = rig.leg if rig else .4
	quick = speed/size/sqrt(9.8*leg)
	span = leg*look.get("span",1.0)*(.85+quick)
	# A leg reaches about a third of its length to either side of the hip.
	duty = clampf(.62*leg*look.get("reach",1.0)/span,.12,.62)
	stride = fposmod(stride+travel/span,64.0)

# Where a foot is in its stride: x is metres ahead, y how high, z how folded.
func footfall(at: float,high: float) -> Vector3:
	var p := fposmod(stride+at,1.0)
	var half := span*duty*.5
	if p<duty:
		return Vector3(half-(p/duty)*2*half,0,0)
	var w := (p-duty)/(1-duty)
	var e := w*w*(3-2*w)
	return Vector3(-half+e*2*half,high*sin(PI*w),sin(PI*minf(1,w*1.15)))

func s_id():
	return actor.get("id") if actor and actor.get("id") else 0

func wave(rate: float,late:=0.0) -> float:
	return sin(clock*rate+seed_+late)

# A short twitch every few seconds, different for every animal and ear.
func twitch(late: float,every:=4.3) -> float:
	var p := fposmod(clock/every+seed_*.37+late,1.0)
	return sin(PI*p/.05) if p<.05 else 0.0

var clock := 0.0

func quad():
	var leg := rig.leg
	var go := smoothstep(0,1,moving)
	var gallop := smoothstep(1.5,2.3,quick)*go
	var trot := smoothstep(.5,.85,quick)*(1-smoothstep(1.5,2.3,quick))
	var bound: bool = look.get("bound",false)
	var jump: float = look.get("leap",.07)
	var supple: float = look.get("flex",7.0)
	var rigid: bool = look.get("rigid",false)
	if bound:
		gallop = go*smoothstep(.12,.6,quick)
		trot = 0
	var beat := stride*TAU
	var idle: float = (1-now[STIFF])*(1-go)
	var dead := collapse
	var alive := 1-dead
	var rear: float = now[REAR]*alive
	var sink: float = now[SINK]*alive
	# Settling lowers the hips until the belly is down.
	var low := hip_low*leg
	var drop := (leg-low)*sink
	# Off the ground while no foot is on it; a little lower between, so that
	# legs at full stretch still touch.
	var leap := jump*gallop*pow(maxf(0,cos(TAU*(stride-(.40 if bound else .77)))),4)
	var bob := leg*(leap-.045*go*(1-leap)+.012*cos(beat*2)*go*(1-gallop)+.012*wave(1.9)*idle+.05*rear)
	var sway: float = now[SWAY]*alive
	var paw: float = now[PAW]*(1-go)
	var flex := supple*gallop*sin(beat+1.2)
	var away := Vector3(leg*.02*wave(1.1)*idle+.10*leg*sway*sin(clock*3.1),bob-drop+.03*lunging,-.30*lunging*maxf(.35,leg)/.7+.12*struck*minf(1,leg*2))
	var pitch: float = now[PITCH]+(4.0 if not rigid else 9.0)*gallop*sin(beat)+6*lunging-5*struck
	var roll := 7*sway*sin(clock*3.1+.8)+1.2*sin(beat)*go*(1-gallop)
	if dead>0:
		away = away.lerp(Vector3(0,-leg+low*.95,0),dead)
		roll = lerpf(roll,look.get("fall",84.0 if not rigid else 24.0),dead)
	var over: float = smoothstep(0,1,now[TUMBLE])*alive
	if over>0:
		# Downhill, which is to its right, and it rocks there.
		away = away.lerp(Vector3(.25,-leg+look.lies,0),over)
		roll = lerpf(roll,-168+9*sin(clock*5.1),over)
	if look.has("sorry") and pose_==Pose.CALL:
		var one := sob(clock,int(s_id()))
		pitch += 5*one
		away.y += leg*.05*one
	# Rearing turns on the hips; a nod of the body is shared along the back.
	var hips := lerpf(.35,1.0,rear) if not rigid else 1.0
	seat(away,tilt(pitch*hips-flex,0,roll))
	var rest := (1-hips)*pitch
	hold("spine",tilt(flex*1.1+rest*.46,1.5*sin(beat)*go*(1-gallop)*float(not rigid)))
	hold("chest",tilt(flex*.9+rest*.54,-1.5*sin(beat)*go*(1-gallop)*float(not rigid)))
	if not rigid:
		skeleton.set_bone_pose_scale(rig.bones.spine,Vector3.ONE*(1+.014*wave(2.4)*alive))
	# Neck and head. Part of what the body pitches is taken back, so it looks
	# where it is going.
	var nib: float = now[NIBBLE]*alive
	var peek := idle*(1-nib)*24*smoothstep(-.2,.8,absf(wave(.31)))*wave(.83)
	var nod := 3.5*sin(beat*2)*go*(1-gallop)-5*gallop*sin(beat+.4)
	var neck: float = now[NECK]*alive-pitch*.4*(1-rear)+nod+nib*3*wave(5.3)+2*wave(1.3)*idle-14*lunging-24*dead+8*struck
	var two: bool = rig.bones.has("neck2")
	if look.has("tuck"):
		# Drawn back under the shell.
		var tuck: float = look.tuck*maxf(sink,dead)
		spot_of[rig.bones.neck] = Vector3(0,-.06,tuck)
		skeleton.set_bone_pose_position(rig.bones.neck,rig.place[rig.bones.neck]+Vector3(0,-.10*tuck,tuck))
	hold("neck",tilt(neck*(.55 if two else 1.0),peek*.4+6*nib*wave(.6)+9*sway*sin(clock*2.3)))
	hold("neck2",tilt(neck*.45,peek*.3))
	hold("head",tilt(now[HEAD]*alive-neck*look.get("level",.35)*(1-nib)*(1-rear)-pitch*.2*(1-rear)+12*lunging+2*nib*wave(7.1),peek*.5,5*wave(.47)*idle+10*sway*wave(2.9)))
	hold("jaw",tilt(-34*clampf(now[JAW]+1.1*lunging+.25*nib*absf(wave(6.7))+.3*dead,0,1)))
	if rig.bones.has("throat"):
		# A toad breathes with its throat, and sings with it.
		var full: float = maxf(0,wave(6.5))*.10+(.55+.3*wave(9.0) if want[PITCH]>=12 else 0.0)*smoothstep(4,12,now[PITCH])
		skeleton.set_bone_pose_scale(rig.bones.throat,Vector3.ONE*(1+full*alive))
	if look.has("washing"):
		washing(alive)
	for k in 2:
		var side := -1.0 if k==0 else 1.0
		var flick := twitch(.31*k)*alive
		hold("ear_L" if k==0 else "ear_R",tilt(-52*maxf(0,now[EAR])+8*minf(0,now[EAR])-14*gallop-25*dead,side*(18*minf(0,now[EAR])+34*flick),side*22*flick))
	var wag: float = (6*wave(1.7)+4*wave(.9))*(1-now[STIFF])*alive+5*sin(beat)*go
	var stream: float = look.get("stream",20.0)*gallop
	hold("tail1",tilt(-now[TAIL]*.6-stream*.6+3*wave(2.1)*idle,wag*.6))
	hold("tail2",tilt(-now[TAIL]*.4-stream*.4,wag))
	hold("tail3",tilt(-stream*.2,wag))
	# Feet. Order: near fore, off fore, near hind, off hind.
	var late: Array
	if bound:
		late = [.40,.47,.0,.05]
	else:
		var a := 1-trot-gallop
		late = [.25*a+.5*trot+.55*gallop,.75*a+1.0*trot+.68*gallop,.0,.5*a+.5*trot+.12*gallop]
	for i in rig.limbs.size():
		var l := rig.limbs[i]
		var fore := l.pair==0
		var f := footfall(late[i],leg*(.13+.08*minf(2,quick)))*go
		var tip := l.tip+Vector3(l.side*now[SPLAY]*leg*.3+leg*.05*sway*l.side,f.y+leg*leap*.8*f.z,-f.x)
		# The lower leg leans with the whole of it, and folds as it comes forward.
		var fold := f.z*(48.0 if fore else 42.0)-rad_to_deg(atan2(f.x,leg))*.85*(1-f.z)
		if fore and paw>0 and l.side<0:
			# Rake the ground: reach out, bear down, drag back.
			var p := fposmod(clock*1.15+seed_,1.0)
			var out := smoothstep(0,.3,p)*(1-smoothstep(.45,.9,p))
			var lifted := sin(PI*clampf(p/.42,0,1))
			tip += Vector3(0,leg*.20*lifted,leg*(.20-.62*out))*paw
			fold += 35*lifted*paw
		if sink>0:
			# Folded under: forefeet come back, hind feet forward.
			tip = tip.lerp(l.tip*Vector3(1.12,1,1)+Vector3(0,0,leg*(.02 if fore else -.30)*float(not rigid)),sink)
			fold = lerpf(fold,(74.0 if fore else -16.0)*float(not rigid),sink)
		var foot := tilt(-fold)
		if over>0:
			# Running still, at the sky.
			var kick := sin(clock*(9.0+l.pair)+i*1.9)
			var held := spot_of[l.up]+basis_of[l.up]*(l.tip-rig.at[l.up]+Vector3(-l.side*leg*.06,leg*(.16+.14*absf(kick)),leg*.30*kick))
			tip = tip.lerp(held,over)
			foot = foot.slerp((basis_of[l.up]*tilt(-30*maxf(0,kick))).orthonormalized(),over)
		var loose: float = maxf(dead,rear if fore else 0.0)
		if loose>0:
			# Hanging from the body, not standing.
			var frame := basis_of[l.up]
			var hang := spot_of[l.up]+frame*(l.tip-rig.at[l.up]+Vector3(0,leg*(.10+.18*rear),-leg*.10*l.side*dead-leg*.22*rear))
			tip = tip.lerp(hang,loose)
			foot = foot.slerp((frame*tilt(-40*rear)).orthonormalized(),loose)
		reach(l,tip,foot)

# What hangs on the Bailiff's antlers swings as he goes, and hangs straight down whatever
# his head does. When he stops to pick something up it is the first of them, and it lies in
# front of him until he has it.
func washing(alive: float):
	var head: int = rig.bones.head
	var straight := basis_of[head].transposed()
	fed = move_toward(fed,1.0 if pose_==Pose.FEED and alive>0 else 0.0,.03)
	for i in range(1,5):
		var bone: int = rig.bones["wash%d" % i]
		var swing := tilt((7+9*moving)*sin(clock*(1.9+.23*i)+i*1.7)+16*minf(1.4,quick)*moving,0,5*sin(clock*1.3+i*2.1))
		var at: Vector3 = rig.place[bone]
		var lies := swing
		if i==1 and fed>0:
			var there := Vector3(.05,.06-rig.leg*0,-1.95)
			at = at.lerp(straight*(there-spot_of[head]),smoothstep(0,.35,fed))
			lies = swing.slerp(tilt(84,24),smoothstep(0,.35,fed))
		skeleton.set_bone_pose_position(bone,at)
		skeleton.set_bone_pose_rotation(bone,(straight*lies).get_rotation_quaternion())

# ------------------------------------------------------------------ birds

func bird():
	var leg := rig.leg
	var air: float = smoothstep(.12,.7,now[LIFT])
	var go := smoothstep(0,1,moving)*(1-air)
	var run := smoothstep(1.2,2.4,quick)*go
	var dead := collapse
	var alive := 1-dead
	var idle: float = (1-now[STIFF])*(1-go)*(1-air)
	var beat := stride*TAU
	var sink: float = now[SINK]*alive
	var low := hip_low*leg
	var sway: float = now[SWAY]*alive
	var open: float = smoothstep(.04,.55,now[WING]*alive+.35*lunging)
	# A glider beats a while, then sails.
	var rate: float = look.get("beat",3.0)
	var sail: float = smoothstep(.0,.5,wave(.55)) if look.get("glides",false) and now[LIFT]>.8*want[LIFT] else 0.0
	var flap := clock*TAU*rate+seed_
	var strong := (1-sail)*air
	var away := Vector3(leg*.05*sway*sin(clock*3.3),leg*(.02*cos(beat*2)*go-.05*go+.012*wave(1.7)*idle)-(leg-low)*sink+risen/size-.035*strong*sin(flap)*leg,-.32*lunging*leg/.8+.10*struck*leg)
	var pitch: float = now[PITCH]-12*lunging+6*struck-6*run-air*8
	var roll := 8*sway*sin(clock*3.3+.7)+3*sin(beat)*go-rad_to_deg(bank)*air
	if dead>0:
		away = away.lerp(Vector3(0,-leg+low*.8,0),dead)
		roll = lerpf(roll,78,dead)
	seat(away,tilt(pitch,0,roll))
	# The head holds its place in the air while the body walks on under it.
	var nib: float = now[NIBBLE]*alive
	var peck := pow(maxf(0,wave(4.6)),4)*nib*(1-smoothstep(.2,.7,wave(.7)))
	var thrust := 9*sin(beat*2)*go
	var peek := idle*(1-nib)*32*signf(wave(.61))*smoothstep(.1,.35,absf(wave(.61)))
	var neck: float = now[NECK]*alive-pitch*.7*(1-nib)+thrust-26*lunging-20*peck-30*dead-air*14
	var two: bool = rig.bones.has("neck2")
	hold("neck",tilt(neck*(.6 if two else 1.0),peek*.35+10*nib*wave(.5)))
	hold("neck2",tilt(neck*.4,peek*.3))
	hold("head",tilt(now[HEAD]*alive-neck*.45*(1-nib)-thrust*.5+20*lunging-pitch*.15,peek*.6,8*sway*wave(3.1)))
	hold("jaw",tilt(-26*clampf(now[JAW]*(.6+.4*wave(9.0) if want[JAW]>.6 else 1.0)+lunging+.5*peck,0,1)))
	var fan := smoothstep(5,60,now[TAIL])
	hold("tail1",tilt(-now[TAIL]+4*wave(2.3)*idle+10*air*sail,5*sin(beat)*go+3*wave(1.1)*idle))
	if look.get("fans",false):
		skeleton.set_bone_pose_scale(rig.bones.tail1,Vector3(lerpf(.34,1.0,maxf(fan,.7*air)),1,1))
	for k in 2:
		var side := -1.0 if k==0 else 1.0
		var tag := "_L" if k==0 else "_R"
		var up := (36*sin(flap)-4)*strong+9*sail*air
		var tipward := 30*sin(flap-1.0)*strong-6*strong+3*sail*air
		# Held out over the ground, wings arch and shiver.
		up += (1-air)*(26+5*wave(11.0))*alive
		tipward += (1-air)*(-24+7*wave(11.0,1.0))
		hold("wing1"+tag,tilt(-(1-air)*30-6*cos(flap)*strong,side*(-(1-air)*16),side*up))
		hold("wing2"+tag,tilt(-8*cos(flap-.8)*strong,side*(-(1-air)*24),side*tipward))
		skeleton.set_bone_pose_scale(rig.bones["wing1"+tag],Vector3.ONE*maxf(.001,open))
		hold("fold"+tag,tilt(2*wave(2.0)*idle,0,side*8*twitch(.3)))
		skeleton.set_bone_pose_scale(rig.bones["fold"+tag],Vector3.ONE*maxf(.001,1-open))
	for i in rig.limbs.size():
		var l := rig.limbs[i]
		var f := footfall(0.0 if i==0 else .5,leg*(.20+.10*minf(2,quick)))*go
		var tip := l.tip+Vector3(leg*.05*sway*l.side,f.y,-f.x)
		var foot := tilt(-f.z*58)
		if sink>0:
			tip = tip.lerp(l.tip+Vector3(0,0,-leg*.10),sink)
		var loose := maxf(dead,air)
		if loose>0:
			# In the air the legs trail behind, toes back.
			var frame := basis_of[l.up]
			var trail := Vector3(l.side*leg*.02,-leg*.03,leg*(1.05 if leg>.3 else .55))
			var hang := spot_of[l.up]+frame*(rig.place[l.a]+trail.lerp(Vector3(0,-leg*.55,leg*(.35+.2*l.side)),dead))
			tip = tip.lerp(hang,loose)
			foot = foot.slerp((frame*tilt(-158)).orthonormalized(),loose)
		reach(l,tip,foot)
	shade.scale = Vector3.ONE*(1-.55*air)

# ------------------------------------------------------------------ many legs

func bug(s,dt: float):
	var leg := rig.leg
	var go := smoothstep(0,1,moving)
	var dead := collapse
	var alive := 1-dead
	var idle: float = (1-now[STIFF])*(1-go)
	var beat := stride*TAU
	var sink: float = now[SINK]*alive
	var low := hip_low*leg
	var sway: float = now[SWAY]*alive
	var rear: float = now[REAR]*alive
	# Crabs go sideways, unless they have business in front of them.
	turned = move_toward(turned,1.0 if look.get("sideways",false) and moving>.2 and not s.alert and lunging<=0 else 0.0,dt*4)
	var aside := smoothstep(0,1,turned)*78.0
	# Down into the sand, until little shows but the eyes.
	var under: float = look.get("bury",0.0)*leg*smoothstep(.45,.9,sink)
	var away := Vector3(leg*.08*sway*sin(clock*3.3),leg*(.03*sin(beat*2)*go+.03*wave(1.6)*idle+.10*rear)-(leg-low)*sink-under,-.34*lunging+.14*struck)
	if restless:
		away.x += .012*sin(clock*61.0)*alive
	var pitch: float = now[PITCH]+13*lunging-7*struck
	var roll := 8*sway*sin(clock*3.3+.7)+1.5*sin(beat)*go
	if dead>0:
		away = away.lerp(Vector3(0,-leg*.62,0),dead)
		roll = lerpf(roll,22,dead)
	seat(away,tilt(0,aside,0)*tilt(pitch,2*sin(beat)*go,roll))
	hold("tail1",tilt(-pitch*.9+3*wave(1.4)*alive+3*sin(beat*2+1)*go-10*dead,4*wave(.8)*idle+3*sin(beat)*go))
	hold("tail2",tilt(-pitch*.4+2*wave(1.4,1.0),0))
	var nib: float = now[NIBBLE]*alive
	var peek := idle*18*wave(.7)*wave(.23)
	hold("neck",tilt(-pitch*.2,peek*.4))
	hold("head",tilt(-pitch*.35+4*nib*wave(4.0)-8*dead,peek*.6))
	if caste:
		skeleton.set_bone_pose_scale(rig.bones.head,Vector3.ONE*caste[0])
		skeleton.set_bone_pose_scale(rig.bones.tail2,Vector3(lerpf(1.0,caste[1],.45),lerpf(1.0,caste[1],.45),caste[1])*(1+.02*wave(2.1)*alive))
	hold("eyes",tilt(6*wave(1.1)*idle,10*wave(.9)*idle))
	var gape := clampf(now[JAW]*(.75+.25*wave(8.0))+lunging*1.2+.35*nib*absf(wave(3.1))+.06*(1+wave(2.0))*alive,0,1.1)
	var snap := lunging*lunging
	for k in 2:
		var side := -1.0 if k==0 else 1.0
		var tag := "_L" if k==0 else "_R"
		var open := (34*gape-40*snap)
		hold("jaw"+tag,tilt(8*gape if form=="weaver" else 0.0,-side*open))
		hold("ant"+tag,tilt(10*wave(3.1,k*1.7)+8*wave(1.3,k)-20*now[JAW],-side*(8+12*wave(2.2,k*2.1))))
		# Claws: tucked at rest, wide and high in warning, scooping as it feeds.
		var show: float = now[JAW]*alive
		var scoop := nib*maxf(0,wave(3.4,PI*k))
		hold("claw"+tag,tilt(show*42+6*wave(.9,k*2)*idle-30*scoop+18*lunging,-side*(show*30-30*lunging)))
		hold("fist"+tag,tilt(show*20-14*scoop,side*(20*scoop-22*show)))
		hold("grip"+tag,tilt(8+30*show*absf(wave(5.0,k))+22*maxf(0,wave(.7,k*3))*idle-8*snap,0))
	var heading := tilt(0,aside,0)
	var ahead := Vector3(0,0,-1)
	var n := rig.pairs
	for i in rig.limbs.size():
		var l := rig.limbs[i]
		var odd := (l.pair+int(l.side>0))%2
		var f := footfall(.5*odd+.06*l.pair,leg*(.26+.10*minf(1.5,quick)))*go
		var tip := heading*l.tip+ahead*f.x+Vector3(0,f.y-under*.7,0)
		tip.x += tip.x*(.16*now[SPLAY]+.05*sway*wave(3.3,i))
		tip.z += tip.z*.16*now[SPLAY]
		if idle>.5:
			# Now and then one foot shifts.
			tip.y += leg*.10*twitch(.17*i,6.1)
		var foot := heading
		if l.pair==0 and rear>0 and n>2:
			# The front pair goes up in threat.
			var reared := spot_of[l.up]+basis_of[l.up]*Vector3(l.tip.x*(.72+.10*wave(4.0,i)),leg*(1.75+.18*wave(3.3,i*2)),l.tip.z*.92)
			tip = tip.lerp(reared,rear)
			foot = foot.slerp(tilt(150),rear*.9)
		if dead>0:
			# Legs draw up under a dead spider.
			var curl := spot_of[l.up]+basis_of[l.up]*(rig.place[l.a]*1.3+Vector3(l.side*leg*.35,leg*.12+leg*.15*odd,l.tip.z*.25))
			tip = tip.lerp(curl,dead)
			foot = foot.slerp(tilt(0,0,-l.side*70),dead)
		reach(l,tip,foot)

# An egg, a little taller than a boot, with something turning over in it
# (world/pieces/hive.gd). It rocks, jumps and flashes when it is struck, and
# falls in on itself when it is broken.
func clutch():
	var Piece = preload("res://world/pieces/hive.gd")
	if not shell:
		shell = MeshInstance3D.new()
		shell.mesh = Piece.model("broodling",1+int(absf(position.x)*7)%2)
		shell.material_override = Piece.skin("broodling","brood")
		add_child(shell)
	if struck>0 and not shell_skin:
		shell_skin = Piece.skin("broodling","brood").duplicate()
		shell.material_override = shell_skin
	if shell_skin:
		shell_skin.set_shader_parameter("flash",Vector4(1,.76,.51,struck))
	shell.position = Vector3(0,.011*wave(4.0)+.07*lunging-.06*struck-.14*collapse,-.06*lunging+.03*struck)
	shell.rotation = Vector3(.030*sin(clock*1.7+position.x)+.25*struck,position.x*3,.026*sin(clock*1.3+position.z))
	shell.scale = Vector3(1+.30*collapse,1-.70*collapse,1+.30*collapse)

# ------------------------------------------------------------------ seal

func seal():
	var go := smoothstep(0,1,moving)
	var swim := smoothstep(.05,.4,float_)
	var dead := collapse
	var alive := 1-dead
	var idle: float = (1-now[STIFF])*(1-go)*alive
	# A seal ashore throws its weight forward, belly-flop by belly-flop.
	var beat := stride*TAU*(1.6 if swim<.5 else .8)
	var heave := go*(1-swim)
	var hump := maxf(0,sin(beat))
	var sway: float = now[SWAY]*alive
	var away := Vector3(.05*sway*sin(clock*3),.09*hump*heave-.62*now[SINK]+.02*wave(1.3)*swim,-.22*lunging+.08*struck)
	seat(away,tilt(-9*heave*sin(beat)+3*wave(2.0)*swim,6*go*swim*sin(beat),lerpf(6*sway*sin(clock*3+.8)+10*smoothstep(-14,-20,now[NECK])*alive,58,dead)))
	hold("spine",tilt(13*heave*sin(beat)+1.2*wave(1.7)*idle,-5*go*swim*sin(beat-.6)))
	hold("chest",tilt(now[PITCH]+now[NECK]*.28+9*heave*sin(beat-1.0)+10*lunging))
	var peek := idle*26*smoothstep(.15,.5,absf(wave(.43)))*signf(wave(.43))
	hold("neck",tilt(now[NECK]*.5+8*heave*sin(beat-1.4)-14*dead,peek*.5))
	hold("head",tilt(now[HEAD]+now[NECK]*.1-6*heave*sin(beat-1.4)+4*now[NIBBLE]*wave(5.0),peek*.5,6*wave(.6)*idle))
	hold("jaw",tilt(-30*clampf(now[JAW]*(.55+.45*wave(7.0))+lunging,0,1)))
	hold("tail1",tilt(-10*heave*sin(beat-.7)-9*smoothstep(-14,-20,now[NECK])+3*wave(1.1)*idle,9*go*swim*sin(beat-1.2)))
	hold("tail2",tilt(-12*heave*sin(beat-1.1)-12*smoothstep(-14,-20,now[NECK]),14*go*swim*sin(beat-1.8)))
	for k in 2:
		var side := -1.0 if k==0 else 1.0
		var tag := "_L" if k==0 else "_R"
		hold("flip"+tag,tilt(0,side*(30*heave*sin(beat+.6)+20*swim),side*(6*wave(2.1,k)*idle+16*heave*hump-20*swim*sin(clock*2+k))))
		hold("hind"+tag,tilt(-10*heave*hump,side*(8*wave(1.3,k)*idle+10*sin(beat-2.2)*go),0))

# ------------------------------------------------------------------ sorry

# How hard it weeps just now, 0 to 1: a few small breaths, one after another, and then a
# while of nothing (soundscape.gd keeps time by the same). Its own for each of them.
const WEEPS := 5.2           # seconds from one to the next
static func sob(clock_: float,id: int) -> float:
	var p := fposmod(clock_+id*1.37,WEEPS)
	return pow(maxf(0,sin(p*TAU/.62)),2)*(1-p/2.5) if p<2.48 else 0.0

# A puddle where it was, which dries. Whoever comes by later finds nothing at all.
var puddle: MeshInstance3D
var wet := 0.0
var fallen := 0.0            # how far it has gone to pieces
var seen_ := false
func go_to_pieces(s,dt: float):
	var pose := int(s.get("pose")) if s.get("pose")!=null else Pose.EASY
	var gone := pose in [Pose.HIDE,Pose.REST]
	if not seen_ or dt<=0:
		fallen = 1.0 if gone else 0.0
	seen_ = true
	var before := fallen
	fallen = move_toward(fallen,1.0 if gone else 0.0,dt*(1.5 if pose==Pose.HIDE else .7))
	if pose==Pose.HIDE and before<1 and fallen>before:
		wet = 1.0
	wet = maxf(0,wet-dt/150.0) if gone else maxf(0,wet-dt)
	body.visible = fallen<.98
	var down := smoothstep(0,1,fallen)
	body.scale = Vector3(1+.55*down,1-.96*down,1+.55*down) if wet>0 else Vector3.ONE*maxf(.01,1-down)
	shade.scale = Vector3.ONE*maxf(.01,1-down)
	if wet>0 and not puddle:
		puddle = MeshInstance3D.new()
		var pool := ImmediateMesh.new()
		var stuff := StandardMaterial3D.new()
		stuff.albedo_color = Color(.10,.12,.12,.78)
		stuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stuff.roughness = .04
		stuff.metallic_specular = .9
		stuff.cull_mode = BaseMaterial3D.CULL_DISABLED
		pool.surface_begin(Mesh.PRIMITIVE_TRIANGLES,stuff)
		pool.surface_set_normal(Vector3.UP)
		for i in 28:
			for k in [-1,i,i+1]:
				var a: float = k*TAU/28
				var r: float = .40+.07*sin(a*3+1)+.05*sin(a*5+.4)
				pool.surface_set_normal(Vector3(cos(a)*.12,1,sin(a)*.12).normalized() if k>=0 else Vector3.UP)
				pool.surface_add_vertex(Vector3.ZERO if k<0 else Vector3(cos(a)*r,0,sin(a)*r*.86))
		pool.surface_end()
		puddle.mesh = pool
		puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puddle)
	if puddle:
		puddle.visible = wet>0
		puddle.position.y = .025
		puddle.scale = Vector3.ONE*maxf(.01,minf(down,smoothstep(0,.5,wet)))

# ------------------------------------------------------------------ moth

# Flat on a trunk by day, its head up. By night it flutters, and about a flame it hangs
# with its wings going slowly. LIFT is how far off the ground, turned how awake it is.
const PERCH := 1.45          # metres up a trunk, and up to PERCHES more
const PERCHES := .5
const FLIES := 1.35          # and by night, but as high as a torch is held when they are at one
const FLAME := 1.95
var aloft := FLIES
var fed := 0.0
func moth(s,dt: float):
	var pose := int(s.get("pose")) if s.get("pose")!=null else Pose.EASY
	var own := fposmod(float(s.get("id") if s.get("id") else 3)*.6180339,1.0)
	turned = move_toward(turned,0.0 if pose==Pose.REST else 1.0,dt*1.4)
	var up := smoothstep(0,1,turned)
	var alive := 1-collapse
	var drinks := pose==Pose.FEED
	quick = lerpf(quick,3.2 if drinks else 9.5,share(5,dt))
	stride = fposmod(stride+quick*dt,64.0)
	var beat := sin(stride*TAU)
	var perch := (PERCH+PERCHES*own)/size
	aloft = lerpf(aloft,FLAME if drinks else FLIES,share(2,dt))
	var high := (aloft+.22*own+.07*wave(1.7)+.05*wave(4.3,own*6))/size
	var at := Vector3(.10*wave(2.3)*up,lerpf(perch,high,up)-.012*beat*up,.06*wave(1.9,1.0)*up)
	at = at.lerp(Vector3(at.x,.03,at.z),collapse)
	seat(at,tilt(lerpf(90.0,24.0 if drinks else 8.0,up)*alive,12*wave(1.1)*up,8*wave(1.6)*up+160*collapse))
	# What it drinks shines through it.
	fed = move_toward(fed,1.0 if drinks else 0.0,dt*.5)
	hold("head",tilt(4*wave(1.3)*up))
	hold("tail1",tilt(-10*up+4*beat*up))
	for k in 2:
		var side := -1.0 if k==0 else 1.0
		var tag := "_L" if k==0 else "_R"
		# Asleep the fore wings are drawn back over the hind ones.
		var rise := (30+42*beat)*up*alive+(1.5+1.5*wave(.6))*(1-up)
		hold("wing1"+tag,tilt(0,side*lerpf(26.0,0.0,up),side*rise))
		hold("wing2"+tag,tilt(0,side*lerpf(10.0,0.0,up),side*(rise*.82-6*up)))
		hold("ant"+tag,tilt(6*wave(2.1,k*2.0)*up))
	shade.scale = Vector3.ONE*maxf(.01,up*alive*.8)

# ------------------------------------------------------------------ wisp

# A marsh light has no body: a bright heart in a soft halo, with sparks that
# trail after it. One small batch of glowing cards, no lamp.
const SPARKS := 9
static var _halo: StandardMaterial3D

func light_up():
	if glow:
		return
	if not _halo:
		var fade := GradientTexture2D.new()
		fade.gradient = Gradient.new()
		fade.gradient.offsets = PackedFloat32Array([0,.10,.32,1])
		fade.gradient.colors = PackedColorArray([Color(1,1,1),Color(.62,.62,.62),Color(.16,.16,.16),Color(0,0,0)])
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(.5,.5)
		fade.fill_to = Vector2(1,.5)
		_halo = StandardMaterial3D.new()
		_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_halo.billboard_keep_scale = true
		_halo.vertex_color_use_as_albedo = true
		_halo.vertex_color_is_srgb = true
		_halo.albedo_texture = fade
		_halo.disable_fog = true
	glow = MultiMeshInstance3D.new()
	glow.multimesh = MultiMesh.new()
	glow.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	glow.multimesh.use_colors = true
	glow.multimesh.mesh = QuadMesh.new()
	glow.multimesh.instance_count = SPARKS+2
	glow.multimesh.custom_aabb = AABB(Vector3(-2,-1,-2),Vector3(4,5,4))
	glow.material_override = _halo
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)

func spark(i: int,at: Vector3,wide: float,color: Color,bright: float):
	glow.multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*maxf(.001,wide)),at))
	glow.multimesh.set_instance_color(i,Color(color.r*bright,color.g*bright,color.b*bright,1))

func wisp(s,dt: float):
	var pose := int(s.get("pose")) if s.get("pose")!=null else Pose.EASY
	var gone := pose==Pose.HIDE
	mud = move_toward(mud,1.0 if gone else 0.0,dt*2.2)
	var seen := (1-smoothstep(0,1,mud))*(1-collapse)
	var angry := move_toward(turned,1.0 if s.alert or pose in [Pose.WARN,Pose.CHARGE] else 0.0,dt*3)
	turned = angry
	var tint: Color = s.definition.tint
	var pale := Color("8fe6c4") if tint==Color.WHITE else tint
	var color := pale.lerp(Color("ffb35c"),angry*.75)
	var low := now[SINK]*.45
	var heart := Vector3(.10*wave(1.1),1.05-low+.13*wave(1.7)+.3*collapse,.10*wave(.9,2.0)-.4*lunging)
	var pulse := .88+.12*wave(3.3)+.5*struck+.25*lunging
	spark(0,heart,1.9*pulse+.5*angry,color,.55*seen)
	spark(1,heart,.62*pulse,color.lerp(Color.WHITE,.45),1.0*seen)
	for i in SPARKS:
		# Each circles the heart at its own pace, falling behind as it moves.
		var a := clock*(.7+.13*i)*(1+angry)+i*2.4+seed_
		var wide := .26+.05*i+.6*collapse
		var at := heart+Vector3(cos(a)*wide,.22*sin(a*1.3+i)-.05*i,sin(a)*wide+.11*i*moving)
		spark(i+2,at,(.13+.05*sin(a*2.1))*(1.0 if i%2 else 1.4),color,.9*seen)
	shade.visible = false
