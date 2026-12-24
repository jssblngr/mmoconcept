# The two skills nimble fighters lack (docs/classes.md, part C). Runs on the
# copy that trial.sh makes.
#   Answer  after a bite that misses you, the next blow comes at once and is cheap
#   Flank   more second blows at something that looks the other way
#
# answer   the same hours in an even Fighter and in a dodger, alone, by people
# collect  whether an even Fighter should want these too: the same hours, with a
#          little or a lot of each added
# flank    three Fighters and a healer of the same hours: all even, or one who
#          holds and two who go round behind. 60, 150 or 300 for that row only.
extends "peoples.gd"

const DODGER := {"Endurance":1.0,"Poise":.8,"Footwork":1.0,"Dodge":1.6,"Answer":1.2,"Force":.8,"Vanguard":1.0,"Aim":.4}
const HOLDER := {"Endurance":2.0,"Poise":1.2,"Footwork":.8,"Dodge":1.2,"Force":.3,"Vanguard":1.0}
const FLANKER := {"Endurance":.8,"Poise":.8,"Footwork":1.2,"Dodge":.8,"Flank":1.2,"Force":1.0,"Vanguard":1.0,"Aim":.4}

var picked := ""
func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	for word in OS.get_cmdline_user_args():
		if word in BORN:
			only = word
		if word in ["60","150","300","1000"]:
			picked = word
	for word in OS.get_cmdline_user_args():
		if word in ["answer","flank","collect"]:
			call(word)
	quit()

# This many ranks in all, spread by weights, with Fitness first.
static func lay_out(core: Dictionary,total: int,extra:={}) -> Dictionary:
	var ranks := {"Fitness":mini(7,maxi(1,total/4))}
	ranks.merge(extra)
	var left := total
	for skill in ranks:
		left -= ranks[skill]
	var sum := 0.0
	for skill in core:
		sum += core[skill]
	for skill in core:
		ranks[skill] = maxi(0,roundi(left*core[skill]/sum))
	return ranks

static func same_hours(core: Dictionary,xp: int,extra:={}) -> Dictionary:
	var n := 1
	while price(lay_out(core,n+1,extra))<=xp:
		n += 1
	return lay_out(core,n,extra)

func answer():
	for total in ([int(picked)] if picked else [50,300,1000]):
		var xp := price(spread("Fighter","even",total))
		var seeds := 24 if total<300 else 10 if total<1000 else 6
		var lesson := 7.0 if total<300 else 11.0
		var base := hold("Nobody","Fighter",spread("Fighter","even",total),seeds,lesson)
		var cells := []
		for who in ["Nobody","Halfling","Minou","Knott"]:
			cells.append("%s even %d%%, dodger %d%%, without the skill %d%%" % [who,roundi(100*hold(who,"Fighter",spread("Fighter","even",total),seeds,lesson)/base),roundi(100*hold(who,"Fighter",same_hours(DODGER,xp),seeds,lesson)/base),
				roundi(100*hold(who,"Fighter",same_hours(_less(DODGER,"Answer"),xp),seeds,lesson)/base)])
		print("| hours of %d ranks | %s |" % [total," | ".join(cells)])

func collect():
	var even: Dictionary = SPREADS.Fighter.even
	for total in ([int(picked)] if picked else [150,300,1000]):
		var xp := price(spread("Fighter","even",total))
		var seeds := 16 if total<300 else 10 if total<1000 else 6
		var base := hold("Nobody","Fighter",spread("Fighter","even",total),seeds,11.0)
		var cells := []
		for row in [["some Answer",{"Answer":.4}],["much Answer",{"Answer":1.0}],["Answer and Flank",{"Answer":.6,"Flank":.6}],["Flank",{"Flank":.6}],["a little of everything",{"Answer":.4,"Flank":.4,"Fury":0.0}]]:
			var core := even.duplicate()
			core.merge(row[1])
			var extra := {"Fury":5} if row[0]=="a little of everything" else {}
			core.erase("Fury")
			cells.append("%s %d%%" % [row[0],roundi(100*hold("Nobody","Fighter",same_hours(core,xp,extra),seeds,11.0)/base)])
		print("| hours of %d ranks, alone | %s |" % [total," | ".join(cells)])

static func _less(core: Dictionary,skill: String) -> Dictionary:
	var out := core.duplicate()
	out.erase(skill)
	return out

# Two who go round to the back of whatever looks at somebody else.
class Pack extends Kin:
	var round_it := true
	func bot(w,g,party: Array,foes: Array) -> bool:
		if not round_it or party.find(g) in [0,3] or g.fight.player.health<=0:
			return super.bot(w,g,party,foes)
		if not g.has_meta("born"):
			super.bot(w,g,party,foes)
		var target = null
		for s in foes:
			if s.health>0 and s.alert and s.quarry!=g.who and s.quarry!="" and (target==null or s.point.distance_to(g.fight.motion.point)<target.point.distance_to(g.fight.motion.point)):
				target = s
		if target==null:
			# Lets the one in front be seen first.
			if foes.any(func(s): return s.health>0 and s.alert and s.quarry==g.who) or party[0].fight.player.health<=0 or party[0].has_meta("gone"):
				return super.bot(w,g,party,foes)
			var lead: Vector2 = party[0].fight.motion.point+Vector2(-3,1.5*(1 if party.find(g)%2 else -1))-g.fight.motion.point
			w.steer(g,g.sequence+1,lead.normalized() if lead.length()>.5 else Vector2.ZERO,lead.length()>.5)
			return true
		var at: Vector2 = g.fight.motion.point
		var side: float = 1.0 if party.find(g)%2 else -1.0
		var goal: Vector2 = target.point-target.facing*target.definition.hold_off+target.facing.orthogonal()*side*.35
		if target.facing.dot(target.point.direction_to(at))<.1 or at.distance_to(goal)<.5:
			w.steer(g,g.sequence+1,at.direction_to(target.point),true)
		else:
			var out: Vector2 = target.point.direction_to(at)
			var way: Vector2 = out.orthogonal()*(-1.0 if target.facing.cross(out)<0 else 1.0)*-1.0
			if at.distance_to(target.point)>target.definition.hold_off+1.2:
				way = at.direction_to(target.point+target.facing.orthogonal()*side*(target.definition.hold_off+.8))
			w.steer(g,g.sequence+1,way.normalized(),true)
		return true

func flank():
	var pack := Pack.new()
	pack.script_ref = get_script()
	pack.mend_below = .9
	for row in [[60,"black_bristleback",4],[150,"gloam_hound",4],[300,"lichen_mossback",3]]:
		var xp := price(spread("Fighter","even",row[0]))
		var even := spread("Fighter","even",row[0])
		if picked and str(row[0])!=picked:
			continue
		var ways := {"three even, walking up":[[even,even,even],false],"three even, two go round":[[even,even,even],true],
			"one holds, two flankers":[[same_hours(HOLDER,xp,{"Challenge":mini(10,row[0]/8)}),same_hours(FLANKER,xp),same_hours(FLANKER,xp)],true]}
		for name in ways:
			pack.round_it = ways[name][1]
			var r: Dictionary = pack.many(ways[name][0].map(func(x): return ["Fighter",x])+[["Healer",spread("Healer","even",row[0])]],[row[1],row[2]],16)
			print("| %d ranks, %s × %d | %s | came home %d%% | falls %.1f | %.0f s |" % [row[0],row[1].replace("_"," "),row[2],name,roundi(r.clean*100),r.fell,r.seconds])
