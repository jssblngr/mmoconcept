# When company begins to pay (docs/classes.md, part C and D). Somebody alone,
# a Fighter or a Healer who strikes for themselves and mends themselves between
# fights, beside the same person in a company of three: experience in an hour
# of hunting at several ranks, and the hours of hunting until then. Fights in
# the game's own server code, as in spirit.gd.
#
# climb [Fighter|Healer|three] [a people] [ranks ...] [renewal] [bandage]
# renewal  a Fighter who also learns Bram's Renewal
# bandage  one that mends 1 Health a second at rest, up to half
extends "spirit.gd"

const MARKS := [0,10,20,35,50,75,100,150,200]
const FAR := 4500.0
var renewal := false
var bandage := false

class Lone extends Hearth:
	# Strikes the nearest, and a Healer mends themselves once it is over.
	func bot(w,g,here: Array,foes: Array) -> bool:
		if here.size()>1:
			return super.bot(w,g,here,foes)
		var f = g.fight
		if between:
			if g.book.profession=="Healer" and f.player.health<f.player.vitality*.98 and f.player.spirit>2 and not f.care.self_active:
				request += 1
				w.action(g,request,"mend","","on")
			w.steer(g,g.sequence+1,Vector2.ZERO,false)
			return true
		var near = null
		for s in foes:
			if s.health>0 and (near==null or f.motion.point.distance_to(s.point)<f.motion.point.distance_to(near.point)):
				near = s
		if near:
			w.steer(g,g.sequence+1,f.motion.point.direction_to(near.point),true)
		return true

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	hearth = Lone.new()
	hearth.script_ref = get_script()
	hearth.mend_below = .92
	hearth.gives = rules.has("give")
	kin.script_ref = get_script()
	var role := "Fighter"
	var born := {}
	var marks := []
	for word in OS.get_cmdline_user_args():
		if word in ["Fighter","Healer","three"]: role = word
		if word in BORN and word!="Nobody": born = BORN[word]
		if word.is_valid_int(): marks.append(int(word))
		if word=="renewal": renewal = true
		if word=="bandage": bandage = true
	climb(role,born,marks if marks else MARKS)
	quit(0)

# Where each kind lives: how far the middle one of the eight nearest is, how many of them, how many in a den.
func places() -> Dictionary:
	var dens := {}
	var map = Map.shared()
	for d in map.dens:
		var id: String = d.get("variant","").get_slice(",",0).get_slice(":",0).strip_edges()
		# Not the redjaws. Two scouts on an empty field are easy, and at home nine others come.
		if Encounter.FORMS.has(id) and not id.begins_with("redjaw") and way_to(d.at,map.font_point())<FAR:
			dens.get_or_add(id,[]).append([way_to(d.at,map.font_point()),d.count])
	var out := {}
	for id in dens:
		dens[id].sort()
		var n := mini(8,dens[id].size())
		out[id] = {"away":dens[id][n/2][0],"count":dens[id][n/2][1],"most":n*3600.0/float(Encounter.FORMS[id].respawn)}
	return out

func ranks_of(role: String,n: int) -> Dictionary:
	if role=="Fighter" and renewal and n>5:
		# A fifth of what they know, as far as Bram takes it.
		var more_ := mini(25,n/5)
		var ranks := _f(n-more_)
		ranks.Renewal = more_
		return ranks
	return _f(n) if role=="Fighter" else healer(n) if n else {}

func climb(role: String,born: Dictionary,marks: Array):
	var where := places()
	for n in marks:
		var members := [["Fighter",_f(n)],["Fighter",_f(n)],["Healer",healer(n) if n else {}]] if role=="three" else [[role,ranks_of(role,n)]]
		hearth.births = [{},{},born] if role=="three" else [born]
		var order: Array = where.keys()
		var worth := {}
		for id in order:
			worth[id] = 0.0
			for m in members:
				worth[id] += teaches(m[1],Encounter.FORMS[id])*where[id].count/float(members.size())
			# A long way home counts against it, a quarter of the time.
			worth[id] *= minf(where[id].most,3600/(WALK+15+.25*2*where[id].away/PACE))
		order.sort_custom(func(a,b): return worth[a]>worth[b])
		var best := {"each":0.0}
		var tried := 0
		for id in order:
			if tried>=(3 if role=="three" else 6) or worth[id]<=best.each: break
			var r := hunting(members,id,where[id])
			if r.is_empty(): continue
			tried += 1
			if r.each>best.each: best = r
		print("%s %d %.0f %s x%d %.0f m, home %d%%, lost %d%%" % [role,n,best.each,best.get("id","nothing"),best.get("count",0),best.get("away",0),roundi(100*best.get("homes",0.0)),roundi(100*best.get("lost",0.0))])

func hunting(members: Array,id: String,at: Dictionary) -> Dictionary:
	var got := 0.0
	var spent := 0.0
	var homes := 0
	var lost := 0
	var there: float = 2*at.away/PACE+20
	var dens_ := 6
	for s in 2:
		var states := []
		for i in dens_:
			var r := hearth.den(members,[id,at.count],s*100+i+1,states,minf(there,240) if members.size()>1 or members[0][0]=="Healer" else .1)
			for x in r.learned: got += x/float(members.size())
			spent += r.seconds
			if not r.home: lost += 1
			if lost>1 and homes+1<=lost*2 and i<4 and s==0:
				return {}       # nobody goes back to that one
			var ready: bool = r.fit
			if not ready and r.home and members.size()==1 and members[0][0]=="Fighter":
				# A Fighter waits for their own Health, if that's quicker than the well.
				var p = somebody("Nobody","Fighter",members[0][1]).player
				var low: float = r.states[0][0]
				var wait := 0.0
				if bandage and low<.5:
					wait += (.5-low)*p.vitality/(1+p.regen)
					low = .5
				wait += (.75-low)*p.vitality/p.regen if p.regen>0 else INF
				if wait<there:
					spent += wait
					r.states[0][0] = .75
					ready = true
			if ready:
				states = r.states.map(func(x): return [x[0],minf(x[2],x[1]+x[3]*WALK)])
			else:
				homes += 1
				spent += there+(60 if not r.home else 0)
				states = []
			spent += WALK
	var n := 2.0*dens_
	return {"id":id,"count":at.count,"away":at.away,"each":got*minf(1/spent*3600,at.most/n),"homes":homes/n,"lost":lost/n}
