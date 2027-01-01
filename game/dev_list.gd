# What stands on the panel behind Shift+F12 (dev_panel.gd), and what each of it does.
# The panel itself knows none of this: it draws whatever list it is given.
#
# Playing alone it is everything for development. On a private development server it is
# the little that server allows (world.gd, "body"). On a server whose host turned on
# teleport it is the list of places (world.gd, "goto"). To a game master it is what they
# may do there (server/gm.gd), and for anybody else nothing, so the panel does not open.
# Nothing here is a power over a server by itself: what is asked of one it checks for
# itself, as it always has.
#
# A list is columns of groups, a group is [title, rows], a row is one item or two:
#   id     what tests and the panel call it by
#   label  what the button says
#   does   what it does, told below when it is pointed at
#   run    what happens
#   on     whether it is so now (drawn in gold)
#   no     why it can't be done now, or ""
#   kept   whether it changes the save for good (a gold mark)
#   asks   what is asked first, or "", and what the two answers are called
extends RefCounted

const Wardrobe = preload("res://wardrobe.gd")
const Moonlight = preload("res://moonlight.gd")
const Protocol = preload("res://protocol.gd")
# The studies, in the order of traveler.gd preview_fern.
const STUDIES := ["Painted traveler","Fern","Fern human • equipped gear","Tide","Tide human • equipped gear",
	"Knott","Knott • equipped gear","Frosk","Frosk • equipped gear","Male Alder","Male Alder • equipped gear",
	"Female Alder","Female Alder • equipped gear","Male Dwarf","Male Dwarf • equipped gear",
	"Female Dwarf","Female Dwarf • equipped gear","Female Knott","Female Knott • equipped gear",
	"Female Frosk","Female Frosk • equipped gear"]
const AT_SEA := "Not aboard ship."
const DOWN := "Not while you are down."
const BUSY := "Not while your hands are at work."
const AFLOAT := "Not in the canoe."
const NOBODY := "Choose somebody first."
const KEPT := "Kept in your save for good. The rest goes when you quit, except where you stand."
const HELD := "Kept by the server with your traveler."
const MASTERS := "The server writes down everything you do here."

static func item(id: String,label: String,does: String,run: Callable,more:={}) -> Dictionary:
	var out := {"id":id,"label":label,"does":does,"run":run,"on":false,"no":"","kept":false,"asks":"","yes":"Yes","stay":"No"}
	out.merge(more,true)
	return out

static func of(coast) -> Array:
	if not coast.net:
		return alone(coast)
	if master(coast):
		return gm(coast)
	return shared(coast) if coast.net.get("dev")==true or coast.net.get("teleport")==true else []

# Whether they are a game master here. The server says so, and only to them (S_GM). Not
# while the connection is lost, when none of it would do anything.
static func master(coast) -> bool:
	return coast.net!=null and coast.net.get("online")==true and not coast.voyage and coast.net.get("gm") is Dictionary and not coast.net.gm.is_empty()

# Over the list, and what stands at its foot while nothing is pointed at.
static func heading(coast) -> String:
	return "Game master" if master(coast) else "Development"

static func foot(coast) -> String:
	if master(coast):
		return MASTERS
	return HELD if coast.net else KEPT

# ---------------------------------------------------------------- the lists

static func alone(coast) -> Array:
	var book = coast.book
	var fight = coast.fight
	var hero = coast.hero
	# Why not, from what always can be done to what needs most.
	var ashore: String = AT_SEA if coast.voyage else ""
	var up: String = ashore if ashore else DOWN if fight.player.health<=0 else ""
	var land: String = up if up else AFLOAT if coast.aboard() else ""
	var hands: String = up if up else BUSY if coast.stage.at_it else ""
	var both: String = land if land else hands
	return [[
		["Time and weather",[
			[item("hour_back","An hour back","The world's clock goes back an hour.",hour.bind(coast,-1.0),{"no":ashore}),
			item("hour","An hour on","The world's clock goes on an hour.",hour.bind(coast,1.0),{"no":ashore})],
			[item("moon_back","Previous moon","Back to the moon's last phase, at the same hour.",moon.bind(coast,true),{"no":ashore}),
			item("moon","Next moon","On to the moon's next phase, at the same hour.",moon.bind(coast,false),{"no":ashore})],
			[item("weather","Seasons and weather…","Any month, sky, snow, ice or hour at once. Opens in place of this.",coast.open_forecast,{"no":ashore})],
		]],
		["Places",[
			[item("places","Go to a place…","The list of places, the canoe's among them. Opens in place of this.",coast.open_landmarks,{"no":ashore})],
			[item("region","Next region","Each named region of the map in turn.",coast.jump.bind(""),{"no":up}),
			item("skip","Skip a step","On to the next part of the passage, or ashore from the last.",coast.voyage.skip,{"no":"Not behind the curtain." if coast.voyage.busy else ""}) if coast.voyage else
			item("sail","Sail in again","Over from the mainland once more, to choose again who you are. What you have and know stays.",coast.sail_again,{"no":up,"kept":true})],
		]],
		["Yourself",[
			[item("invincible","Nothing hurts","Nothing can hurt you until you press it again, start again or quit.",invincible.bind(coast),{"on":fight.invincible,"no":up}),
			item("fall","Fall down","You fall where you stand, as if beaten.",func(): coast.friend_here().fell(),{"no":up})],
			[item("restart","Start again at full strength","At the font, well, and owing nobody. What lies on the ground is gone.",coast.reset.bind(false),{"no":ashore})],
			[item("lesson","Learn a lesson","One lesson in the skill you are training. It is yours for good.",coast.cram.bind(1),{"no":up,"kept":true}),
			item("lessons","Learn ten","Ten lessons in the skill you are training. They are yours for good.",coast.cram.bind(10),{"no":up,"kept":true})],
			[item("erase","Erase everything…","Your traveler and all they have and know. It asks first.",coast.reset.bind(true),{"kept":true,
				"asks":"Erase this traveler, with all they have and know, and begin again aboard ship? There is no way back.","yes":"Erase","stay":"Keep them"})],
		]],
	],[
		["To try",[
			[item("errand","The errands","What comes before borrowing, a step at each press: three for a healer, four for a Fighter, then yourself again.",coast.try_errand,{"on":not coast.errand.is_empty(),"no":both}),
			item("loan","Borrowing","A Fighter who can borrow, then a healer with three hurt friends, then yourself again.",coast.try_loan,{"on":not book.before.is_empty() and coast.errand.is_empty(),"no":both})],
			[item("wood","Wood creatures","What lives in the Blackspruce, close by and harmless. Each press asks them for something else.",coast.look_at_them,{"on":coast.wood_show!=null,"no":up}),
			item("named","Named ones","The next creature with a name falls at one blow and leaves its part. The part is yours for good.",named.bind(coast),{"on":coast.named.sure,"no":ashore,"kept":true})],
			[item("daze","Dazed","About twelve seconds in which your eyes lie. Again to clear them.",coast.be_dazed.bind(false),{"on":coast.daze!=null,"no":land}),
			item("daze_kind","Another kind","Dazed with another way to tell who is real, or without the swaying.",coast.be_dazed.bind(true),{"no":land})],
			[item("helper","A helper here","Somebody waits where you stand, and counts as company. Again beside them sends them away.",coast.place_helper,{"on":coast.helper_at.is_finite(),"no":land}),
			item("hurt","A hurt helper","A helper badly hurt before you, and your Spirit is out.",coast.hurt_helper,{"no":land if land else "" if fight.care.equipped(book) else "For a Healer with the ember in hand."})],
			[item("torch","Quick torch","Your torch burns a night in a minute. Again for your own torches as they were.",coast.hurry_torch,{"on":not book.hurried.is_empty(),"no":ashore}),
			item("light","The hill's light","The light that ten lessons on the hill would give, until you press it again or quit.",coast.lend_light,{"on":Moonlight.lent,"no":ashore})],
		]],
		["Looks",[
			[item("body","Next body","The next of the peoples, fighting as one born to them until your next lesson.",body.bind(coast),{"no":ashore}),
			item("study","Next study","The old studies in turn: Fern, Tide, the Knotts, Frosks, Alders and Dwarves.",study.bind(coast),{"on":hero.fern_preview!=0,"no":ashore})],
			[item("look_back","Previous look","The body before this one, for its looks alone.",look.bind(coast,-1),{"no":ashore}),
			item("look","Next look","The body after this one, for its looks alone.",look.bind(coast,1),{"no":ashore})],
			[item("weapon","Next weapon","Every weapon in turn, as if trained for it.",coast.try_weapon.bind(false),{"no":hands}),
			item("training","Own training","The weapon in your hand with the training you really have, and back.",coast.try_weapon.bind(true),{"no":hands})],
			[item("clothes","All clothes","Every garment there is, on the character page. Again for your own.",coast.try_clothes,{"on":book.trying,"no":hands}),
			item("sword","Hide the sword","The sword out of sight, or back, for a look.",sword.bind(coast),{"on":hero.blade_stowed,"no":ashore if ashore else "" if hero.fern_preview or hero.painted else "This look has no sword to hide."})],
			[item("hood","Raise the hood","The hood up or down.",hood.bind(coast),{"on":hero.hood_up if hero.hood_cloth else hero.trial_hood,"no":ashore if ashore else "" if hooded(coast) else "This look has no hood."}),
			item("cloak","Next cloak","The cloaks of an Alder or Dwarf study in turn, and none.",cloak.bind(coast),{"no":ashore if ashore else "" if hero.paired_preview() else "Only for the Alders and Dwarves among the studies."})],
		]],
		["The picture",[picture(coast)]],
	]]

# A development server only listens on the computer it runs on, and says so when
# somebody comes in (host.gd), as another says whether one may teleport there.
# Whoever claims either gains nothing by it.
static func shared(coast) -> Array:
	var dev: bool = coast.net.get("dev")==true
	var ashore: String = AT_SEA if coast.voyage else ""
	var rows := []
	if coast.net.get("teleport")==true:
		rows.append([item("places","Go to a place…","The list of places. Opens in place of this. Some are meant to be found, so it gives things away.",coast.open_landmarks,{"no":ashore if ashore else DOWN if coast.fight.player.health<=0 else ""})])
	if dev:
		rows.append([next_body(coast,ashore)])
	if coast.voyage and dev:
		rows.append([item("skip","Skip a step","On to the next part of the passage, or ashore from the last.",coast.voyage.skip,{"no":"Not behind the curtain." if coast.voyage.busy else ""})])
	return [[["Development server" if dev else "Playtest world",rows]],[["The picture",[picture(coast)]]]]

static func next_body(coast,no:="") -> Dictionary:
	return item("body","Next body","The next of the peoples. The server keeps it with your traveler.",body.bind(coast),{"no":no,"kept":true})

static func picture(coast) -> Array:
	return [item("readout","Frame rate","Frame rate and position at the upper left. Also F3.",func(): coast.set_readout(not coast.debug),{"on":coast.debug}),
		item("survey","Hide all this","Nothing over the picture. F4 hides it too, and brings it back.",coast.survey.bind(true))]

# What a game master may do (server/gm.gd). Each is only asked for: the server looks up
# who asks, does it or says why not, and then tells this client what is switched on.
static func gm(coast) -> Array:
	var net = coast.net
	var now: Dictionary = net.gm
	var fallen: bool = coast.fight.player.health<=0
	var up: String = DOWN if fallen else ""
	var who: String = net.selected
	var here: bool = who in net.shares.names
	var them: String = NOBODY if not who else "" if here else "%s is not in the world." % who
	var both: String = them if them else up
	var name: String = who if who else "them"
	var near: Array = net.near_me()
	var shut: bool = here and who in now.get("gaol",[])
	var free: String = both if both else "%s is in the gaol." % who if shut else ""
	var hosts: String = "Your host put %s in the gaol." % who if here and who in now.get("hosts",[]) else ""
	var alone: bool = net.solitary
	var columns := [[
		["Yourself",[
			[item("unhurt","Nothing hurts","Nothing can hurt you, and no creature minds you. Meanwhile you learn nothing, and what you bring down leaves nothing.",
				net.master.bind("unhurt","off" if now.get("unhurt") else "on"),{"on":now.get("unhurt")==true,"no":up if up else "Not while you are unseen." if now.get("unseen") else ""}),
			item("unseen","Unseen","Nobody sees or hears you, or is told that you are here. You can only look and go about. It lasts until you press it again, also when you sign out.",
				net.master.bind("unseen","off" if now.get("unseen") else "on"),{"on":now.get("unseen")==true,"no":up})],
			[item("cloak","The cloak","The coat of a game master, so that everybody sees you are at work. Those near you see you come and go. Only a look.",net.master.bind("cloak"),{"on":now.get("cloak")==true}),
			item("stand","Get up","Back on your feet where you lie, with all your health.",net.master.bind("up",net.who),{"no":"" if fallen else "You are on your feet."})],
			[item("places","Go to a place…","A list of places to go to at once.",coast.open_landmarks,{"no":up})]]],
		["The hour, for everybody",[
			[item("hour","An hour on","The day goes on an hour for the whole world.",net.master.bind("hour")),
			item("time","The right time","Takes back every hour you put on.",net.master.bind("time"),{"no":"" if now.get("hours",0)>0 else "It is right already."})]]],
		["The sky, for everybody",[
			[skies(coast,"clear","Clear"),skies(coast,"fair","Fair"),skies(coast,"cloudy","Cloudy")],
			[skies(coast,"drizzle","Drizzle"),skies(coast,"storm","Storm"),skies(coast,"thunder","Thunder")],
			[item("sky","As it comes","The sky is its own again.",net.master.bind("sky"),{"no":"" if now.get("sky") else "It is its own already."})]]],
		["Everybody",[
			[item("say","Say something to all…","Write a line that everybody who is signed in reads, with your name to it.",coast.net.call_out)]]],
		["The picture",[picture(coast)]],
	],[
		["Somebody: "+(who if who else "nobody yet"),[
			[item("choose","Choose somebody…","Opens the Travelers page. Whoever you pick there is who the buttons below are for.",net.pick)],
			[item("go","Go to them","Takes you to %s, wherever they are." % name,net.master.bind("go",who),{"no":both}),
			item("fetch","Bring them here","Brings %s to you. They are told who did it." % name,net.master.bind("fetch",who),{"no":free})],
			[item("send","Send them to a place…","Opens the list of places and sends %s to the one you press. You stay here. They are told who did it." % name,coast.open_landmarks.bind(who),{"no":free})],
			[item("up","Back on their feet","Puts %s back on their feet where they lie, with all their health." % name,net.master.bind("up",who),{"no":them}),
			item("free","Get them unstuck","Takes %s to the nearest font." % name,net.master.bind("free",who),{"no":free})],
			[item("away","Send them away…","Signs %s out, for ten minutes at least." % name,net.master.bind("away",who),
				{"no":them,"asks":"Send %s away? They are signed out at once and can come back in ten minutes." % name,"yes":"Send away","stay":"Let them be"})]]],
		["The gaol at Fort Rostock: "+(who if who else "nobody yet"),[
			[item("bars","Behind bars","For the buttons below: the cells with bars. They can go about in there and talk with whoever else is there.",net.set.bind("solitary",false),{"on":not alone}),
			item("solitary","In solitary","For the buttons below: alone in a shut cell.",net.set.bind("solitary",true),{"on":alone})],
			[gaol(coast,"jail","30 minutes",0,them if them else hosts),gaol(coast,"jail_hours","2 hours",1,them if them else hosts),gaol(coast,"jail_day","A day",2,them if them else hosts)],
			[item("release","Let them out","Lets %s out of the gaol, back to where they were. Otherwise they come out when their time is over." % name,net.master.bind("release",who),{"no":them if them else hosts if hosts else "" if shut else "%s is not in the gaol." % who})]]],
		["Everybody near you: %d" % near.size(),[
			[item("send_near","Send them all to a place…","Opens the list of places and sends %s to the one you press. You stay here. They are told who did it." % crowd(near),coast.open_landmarks.bind(Protocol.NEAR_ME),
				{"no":up if up else "" if near else "Nobody is near you."})]]],
	]]
	if net.get("dev")==true:
		columns[1].append(["Development server",[[next_body(coast)]]])
	return columns

# For one of the lengths both sides know (protocol.gd GAOL).
static func gaol(coast,id: String,label: String,which: int,no: String) -> Dictionary:
	var who: String = coast.net.selected if coast.net.selected else "them"
	var long: String = label.to_lower()
	var alone: bool = coast.net.solitary
	var how := "in solitary" if alone else "behind bars"
	return item(id,label,"Puts %s %s for %s. They are told who did it, and lose nothing." % [who,how,long],
		coast.net.master.bind("solitary" if alone else "jail","%d %s" % [Protocol.GAOL[which],coast.net.selected]),
		{"no":no,"asks":"Put %s %s for %s? It goes on while they are signed out." % [who,how,long],"yes":"Put them in","stay":"Let them be"})

# "Ash, Thorn and Wren", and no more than fit.
static func crowd(names: Array) -> String:
	if names.size()<2:
		return names[0] if names else "them"
	if names.size()>6:
		return "%s and %d others" % [", ".join(names.slice(0,5)),names.size()-5]
	return ", ".join(names.slice(0,-1))+" and "+names[-1]

static func skies(coast,which: String,label: String) -> Dictionary:
	return item("sky_"+which,label,"Holds the sky so for the whole world, until you let it go or no game master is about.",
		coast.net.master.bind("sky",which),{"on":coast.net.gm.get("sky")==which})

# ---------------------------------------------------------------- what they do
# What is more than a line or two, or has a rule of its own, is in coast.gd.

static func say(coast,line: String):
	coast.fight.log_event("Development · "+line)

static func hour(coast,by: float):
	coast.clock.skip(by)
	coast.weather.follow(coast.clock)
	say(coast,"%s, %s" % [coast.clock.describe(coast.clock.hour).capitalize(),coast.clock.phase(coast.clock.moon)])

static func moon(coast,back: bool):
	coast.clock.next_phase(back)
	coast.weather.follow(coast.clock)
	say(coast,coast.clock.phase(coast.clock.moon).capitalize())

static func invincible(coast):
	coast.fight.invincible = not coast.fight.invincible
	say(coast,"Nothing can hurt you" if coast.fight.invincible else "You can be hurt again")

static func named(coast):
	coast.named.sure = not coast.named.sure
	say(coast,"One blow fells the next one with a name, and it leaves its part" if coast.named.sure else "Those with a name are themselves again")

# Solo: until they quit. Online a request; the server keeps the choice with the
# traveler and shows it to everyone once it agrees.
static func body(coast):
	var next := beside(coast,1)
	if coast.net:
		# A development server makes game masters too, but no newcomers (world.gd).
		for by in range(2,Wardrobe.BODIES.size()):
			if Wardrobe.chosen(next) or next==Wardrobe.MASTER:
				break
			next = beside(coast,by)
		coast.net.send("body","",next)
	else:
		coast.play_as(next)
		coast.try_birth(next)

static func look(coast,by: int):
	coast.play_as(beside(coast,by))

static func beside(coast,by: int) -> String:
	var all: Array = Wardrobe.BODIES
	return all[posmod(all.find(coast.hero.body)+by,all.size())]

static func study(coast):
	var mode: int = (coast.hero.fern_preview+1)%STUDIES.size()
	for figure in [coast.hero,coast.panel.actor]:
		figure.preview_fern(mode)
	coast.windows.refresh(coast.book)
	say(coast,STUDIES[mode])

static func sword(coast):
	var stow: bool = not coast.hero.blade_stowed
	for figure in [coast.hero,coast.panel.actor]:
		figure.preview_blade(stow)
	say(coast,"Sword hidden" if stow else "Sword back")

static func hooded(coast) -> bool:
	return coast.hero.hood_cloth!=null or coast.hero.concept_preview() and not coast.book.worn.Mantle

static func hood(coast):
	var cloth: bool = coast.hero.hood_cloth!=null
	var up: bool = not (coast.hero.hood_up if cloth else coast.hero.trial_hood)
	for figure in [coast.hero,coast.panel.actor]:
		if cloth:
			figure.raise_hood(up)
		else:
			figure.preview_hood(up)
	say(coast,"Hood raised" if up else "Hood lowered")

static func cloak(coast):
	for figure in [coast.hero,coast.panel.actor]:
		figure.cycle_cloak_cut()
	var pair: Array = coast.hero.cloak_pair()
	say(coast,["Outfit cloak",pair[0]+" cloak",pair[1]+" cloak","No cloak"][coast.hero.cloak_cut])
