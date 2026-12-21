# Experience sharing, fall and rise messages, approximate regions and the
# improvised distress pattern, on the authoritative world without a network.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/sharing.gd
extends SceneTree

const World = preload("res://world.gd")
const Places = preload("res://tests/places.gd")
const Motion = preload("res://motion.gd")
const Sharing = preload("res://server/sharing.gd")
const Training = preload("res://training.gd")
const Encounter = preload("res://encounter.gd")

var failures := 0
var w

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func heard(who: String) -> Array:
	var lines := []
	for n in w.notices:
		if n[0]==who:
			lines.append(n[1])
	return lines

func steps(count: int):
	for i in count:
		w.step()

func no_numbers(lines: Array) -> bool:
	var digits := RegEx.create_from_string("[0-9]")
	return lines.all(func(line): return digits.search(line)==null)

func run():
	w = World.new(Motion.new(),"user://sharing-test")
	for i in 7:
		check(w.join(["Mara","Thorn","Finn","Ivy","Oak","Pell","Rue"][i],i+2)=="","join")
	var s = w.sharing
	check(s.share("Mara","Mara")!="" and s.outgoing("Mara").is_empty(),"no self share")
	check(s.share("Mara","Nobody").ends_with("not in the world.") and s.outgoing("Mara").is_empty(),"recipient must be present")
	check(s.share("Mara","Thorn").begins_with(Sharing.MARK),"share")
	check(heard("Thorn")==[Sharing.MARK+"Mara is sharing experience with you."],"recipient told")
	check(s.outgoing("Mara")==["Thorn"] and s.incoming("Thorn")==["Mara"] and s.incoming("Mara").is_empty(),"one direction only")
	w.notices.clear()

	# Diverting conserves experience; fractions carry between kills.
	var kind: Dictionary = w.habitat.at_den("ReedSouth").definition
	var thorn = w.people.Thorn.book
	var before: int = thorn.practice
	var kept: int = s.divert("Mara",kind,10)
	check(kept==9 and thorn.practice==before+1,"ten percent diverted")
	kept = s.divert("Mara",kind,4)
	check(kept==4 and thorn.practice==before+1,"small gain carries a fraction")
	kept = s.divert("Mara",kind,6)
	check(kept==5 and thorn.practice==before+2,"carried fraction pays out")
	var total_kept := 0
	var given_before: int = thorn.practice
	for i in 50:
		total_kept += s.divert("Mara",kind,7)
	check(total_kept+(thorn.practice-given_before)==350,"no experience created or lost")
	# A companion who has outgrown a creature cannot be fed by it.
	# Since 0.39: standing fade_over (3) ranks beyond its lesson level.
	var saved: int = thorn.reserve
	var practised: int = thorn.practice
	thorn.reserve = Training.threshold(ceili(kind.lesson)+3)
	check(s.divert("Mara",kind,10)==10 and thorn.practice==practised,"outgrown creatures do not transfer")
	thorn.reserve = saved
	# Nor can a strong friend carry a newcomer through creatures far above
	# them: a fresh companion gets nothing from the strongest in the region.
	var elder: Dictionary = Encounter.FORMS.elder_mossback
	check(thorn.standing()+Training.STANDING.share_to<=elder.lesson,"elder far above a fresh companion")
	check(s.divert("Mara",elder,10)==10 and thorn.practice==practised,"far-above creatures do not transfer")
	# Something a little above them still shares in full, so a newcomer in
	# a group learns at the group's pace on ordinary prey.
	check(is_equal_approx(thorn.share_of(kind),1.0),"near prey shares in full")

	# Several shares each take a slice; at most five.
	steps(20)
	for who in ["Finn","Ivy","Oak","Pell"]:
		steps(13)
		s.share("Mara",who)
	steps(13)
	check(s.outgoing("Mara").size()==5 and s.share("Mara","Rue").begins_with("You can share with at most"),"five shares at most")
	check(s.divert("Mara",kind,10)==5,"five shares divert half")
	w.notices.clear()

	# The award path: a kill with a share still totals the plain gain.
	var lone_world = World.new(Motion.new(),"user://sharing-test-b")
	lone_world.join("Sol",2)
	lone_world.join("Tam",3)
	lone_world.sharing.share("Sol","Tam")
	var spider = lone_world.habitat.at_den("ReedSouth")
	var sol = lone_world.people.Sol
	sol.fight.motion.point = spider.point
	lone_world.people.Tam.fight.motion.point = Places.OPEN
	var gain: int = sol.book.gain_for(spider.definition)
	var sum_before: int = sol.book.practice+lone_world.people.Tam.book.practice
	spider.contributors = {"Sol":lone_world.tick}
	lone_world.award(spider,sol)
	check(sol.book.practice+lone_world.people.Tam.book.practice-sum_before==gain,"kill credit conserved through sharing")
	check(lone_world.people.Tam.book.practice>0,"recipient learns at a distance")

	# Exhausted recipients lose their share until they activate new material.
	var tam = lone_world.people.Tam.book
	tam.collect("master","Renewal")
	tam.manage("Renewal","train")
	tam.absorb(1120-tam.practice)
	check(lone_world.sharing.divert("Sol",kind,10)==9 and tam.practice==1120 and not tam.reserve,"spent materials discard incoming shares")
	tam.collect("master","Renewal")
	tam.manage("Renewal","train")
	lone_world.sharing.divert("Sol",kind,10)
	check(tam.lessons.Renewal==1121 and tam.completed("Renewal")==0,"shares resume with the new set")

	# Toggling is quick enough for share-unshare-share-unshare, but floods stop.
	steps(13)
	s.unshare("Mara","Thorn")
	check(s.share("Mara","Thorn")=="" and not "Thorn" in s.outgoing("Mara"),"instant re-toggle ignored")
	w.notices.clear()
	var pattern := []
	for i in 4:
		steps(13)
		pattern.append(s.share("Mara","Thorn") if i%2==0 else s.unshare("Mara","Thorn"))
	check(pattern.all(func(line): return line!=""),"distress pattern accepted")
	check(heard("Thorn")==[Sharing.MARK+"Mara is sharing experience with you.",Sharing.MARK+"Mara stops sharing experience with you.",Sharing.MARK+"Mara is sharing experience with you.",Sharing.MARK+"Mara stops sharing experience with you."],"distress pattern reaches the companion in order")
	var flood := 0
	for i in 40:
		steps(13)
		var was: bool = "Thorn" in s.outgoing("Mara")
		if was:
			s.unshare("Mara","Thorn")
		else:
			s.share("Mara","Thorn")
		flood += int(was!=("Thorn" in s.outgoing("Mara")))
	check(flood<=Sharing.MAX_TOGGLES,"toggle flood limited")
	steps(Sharing.TOGGLE_WINDOW_TICKS)
	if not "Thorn" in s.outgoing("Mara"):
		s.share("Mara","Thorn")
	check("Thorn" in s.outgoing("Mara"),"sharing again after a pause")
	# Leaving and returning must not reset the limit.
	steps(Sharing.TOGGLE_WINDOW_TICKS)
	for i in Sharing.MAX_TOGGLES:
		steps(Sharing.TOGGLE_GAP_TICKS+1)
		if "Thorn" in s.outgoing("Mara"):
			s.unshare("Mara","Thorn")
		else:
			s.share("Mara","Thorn")
	w.leave("Mara")
	w.join("Mara",2)
	steps(Sharing.TOGGLE_GAP_TICKS+1)
	check(s.share("Mara","Thorn")=="" and not "Thorn" in s.outgoing("Mara"),"rejoining does not reset the toggle limit")
	steps(Sharing.TOGGLE_WINDOW_TICKS)
	s.share("Mara","Thorn")
	check("Thorn" in s.outgoing("Mara"),"limit lifts after the window")
	w.notices.clear()

	# A fall is heard by everyone sharing with the fallen. Regions only once
	# the pair has been online together for a while, and only after a delay.
	var tf = w.people.Thorn.fight
	tf.player.health = 0
	steps(2)
	check(heard("Mara")==[Sharing.MARK+"Thorn has fallen."],"sharer hears of the fall")
	check(heard("Finn").is_empty(),"others hear nothing")
	steps(int(Sharing.FALL_REGION_DELAY*60)+70)
	check(heard("Mara").size()==1,"no region before the bond matures")
	check(s.sense("Mara","Thorn").begins_with("Share with Thorn a while longer"),"sense needs a mature bond")
	tf.player.health = 30
	steps(2)
	check(heard("Mara").back()==Sharing.MARK+"Thorn is back on their feet.","sharer hears the rise")
	w.notices.clear()
	s.advance(Sharing.MATURE_SECONDS)
	check(s.mature("Mara","Thorn") and not s.mature("Thorn","Mara"),"maturity follows the share direction")
	tf.motion.point = Places.OPEN
	tf.player.health = 0
	steps(2)
	check(heard("Mara")==[Sharing.MARK+"Thorn has fallen."],"fall first, region later")
	steps(int(Sharing.FALL_REGION_DELAY*60)-10)
	check(heard("Mara").size()==1,"region waits")
	steps(80)
	check(heard("Mara").size()==2 and heard("Mara")[1]==Sharing.MARK+"You sense Thorn lies "+Sharing.region(tf.motion.point)+".","delayed approximate region")
	check(no_numbers(heard("Mara")),"no coordinates in fall messages")
	# A fallen traveler can still signal by toggling a share of their own.
	w.notices.clear()
	steps(13)
	check(s.share("Thorn","Mara").begins_with(Sharing.MARK) and heard("Mara").back()==Sharing.MARK+"Thorn is sharing experience with you.","fallen traveler can signal")
	tf.player.health = 30
	steps(2)
	w.notices.clear()

	# Sense: delayed, approximate, with a cooldown.
	check(s.sense("Mara","Thorn").begins_with("You reach out"),"sense begins")
	check(s.sense("Mara","Thorn").begins_with("You need a moment"),"sense cooldown")
	steps(int(Sharing.SENSE_DELAY*60)-5)
	check(heard("Mara").is_empty(),"sense is not instant")
	steps(70)
	check(heard("Mara")==[Sharing.MARK+"You sense Thorn is "+Sharing.region(tf.motion.point)+"."],"sense gives a broad region")
	check(s.sense("Finn","Thorn").begins_with("Share with Thorn first"),"sense requires sharing")

	# Regions are coarse and never numeric.
	var places := {}
	# Pebblewick green, West Pier, North Farms, South Farms, Moonpool Basin,
	# and Smuggler's Rest.
	for p in [Motion.START,Vector2(1330,3928),Vector2(1660,4560),Vector2(1680,3260),Vector2(1486,6048),Vector2(912,2038)]:
		places[Sharing.region(p)] = true
	check(places.size()==6 and no_numbers(places.keys()),"six broad regions")

	# Leaving: a sharer's shares end; a recipient's pause without maturing.
	w.notices.clear()
	w.leave("Thorn")
	check("Thorn" in s.outgoing("Mara") and s.sense("Mara","Thorn").begins_with("You cannot sense"),"absent recipient keeps the share")
	var level: float = s.links.Mara.Thorn.mature
	s.advance(30)
	check(s.links.Mara.Thorn.mature==level,"maturity pauses while away")
	check(s.divert("Mara",kind,10)>=6,"absent recipient receives nothing")
	w.join("Thorn",3)
	w.leave("Mara")
	check(s.outgoing("Mara").is_empty() and heard("Thorn").has(Sharing.MARK+"Mara has left the world. Their share ends."),"departing sharer's shares end")

	print("Sharing failures ",failures)
	quit(1 if failures else 0)
