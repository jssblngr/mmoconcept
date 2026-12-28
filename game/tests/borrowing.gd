# What borrowing is worth in a fight (loan.gd): a measurement, not a pass or fail suite.
# The scripted parties of party.gd on the real server world, one fight after another with
# a short rest between, so that what is owed is still owed in the next.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/borrowing.gd -- \
#     ranks=60 foe=boar:2 way=never|free|needed fights=40 [party=FFH] [from=1] [rest=20] [gift=kindle|flourish]
# way  never: nobody borrows. free: as soon as they are at a creature and don't owe.
#      needed: a Fighter when somebody is below half or down, a healer when two are hurt and
#      one of them badly.
# foe  one kind and how many, or several with + between, met in turn: sow:1+holt_hound:6
#      is an easy fight and then a hard one. Only the last of them is counted, and fights
#      is how many of those. early: how often they had borrowed in one that isn't.
extends SceneTree

const Loan = preload("res://loan.gd")
const Training = preload("res://training.gd")

class Borrowers extends "res://tests/party.gd":
	const Loan = preload("res://loan.gd")
	var way := "never"
	var gift := ""         # only this one, or both
	var rest := 20.0
	var owed := {}          # who -> what they still owed the Sun and the Moon after the last one
	var asked := 0
	func begins(w,people: Array):
		w.weather.start(w.clock,["weather=clear"])
		w.clock.running = false
		w.clock.hour = 13.0
		for g in people:
			for id in Loan.ALL:
				if gift in ["",id]:
					Loan.learn(g.book,id)
			var still: Array = owed.get(g.who,[0.0,0.0])
			g.book.loan.sun = maxf(0.0,still[0]-rest)
			g.book.moon.cold = maxf(0.0,still[1]-rest)
			g.book.apply_training()
	func bot(w,g,party: Array,foes: Array) -> bool:
		if g.fight.player.health>0 and way!="never" and g.book.loan.on=="":
			for id in Loan.ALL:
				if Loan.has(g.book,id) and not Loan.owes(g.book,id) and wants(g,party,id):
					request += 1
					w.action(g,request,"borrow",id,"")
					asked += int(g.book.loan.on==id)
		if g.fight.player.health>0 and g.book.loan.on==Loan.FLOURISH and go_about(w,g,party):
			return true
		return super.bot(w,g,party,foes)
	func hurt(party: Array,part: float) -> Array:
		return party.filter(func(o): return not o.has_meta("gone") and o.fight.player.health<o.fight.player.vitality*part)
	func wants(g,party: Array,id: String) -> bool:
		if id==Loan.FLOURISH:
			var others := hurt(party,.8).filter(func(o): return o!=g and o.fight.player.health>0)
			return not others.is_empty() if way=="free" else others.size()>1 and not hurt(others,.55).is_empty()
		return g.fight.engaged!=null and (way=="free" or not hurt(party,.5).is_empty())
	# A healer who has the Moon's goes from one to the next: whoever is hurt and doesn't go
	# on by themselves yet, the worst first. With nobody left they mend as ever.
	func go_about(w,g,party: Array) -> bool:
		var id: int = g.fight.get_instance_id()
		var left := hurt(party,.95).filter(func(o): return o!=g and o.fight.player.health>0 and not o.fight.player.grows.has(id))
		if left.is_empty() or party.any(func(o): return not o.has_meta("gone") and o.fight.player.health<=0):
			return false
		left.sort_custom(func(a,b): return a.fight.player.health/a.fight.player.vitality<b.fight.player.health/b.fight.player.vitality)
		var way_: Vector2 = left[0].fight.motion.point-g.fight.motion.point
		w.steer(g,g.sequence+1,way_.normalized(),true)
		return true
	func ends(people: Array):
		for g in people:
			owed[g.who] = [Loan.kept(g.book),maxf(g.book.moon.cold,Loan.chills(g.book))]

# So many ranks as somebody would have them who goes one way (balance.gd has its own).
static func build(role: String,ranks: int) -> Dictionary:
	var parts := {"Force":3,"Aim":3,"Poise":2,"Footwork":2,"Endurance":2,"Dodge":1} if role=="F" else {"Mending":3,"Kindling":4,"Endurance":2,"Stewardship":2,"Solace":1} if role=="H" else {"Fitness":1}
	var out := {}
	var whole: int = parts.values().reduce(func(sum,n): return sum+n,0)
	for skill in parts:
		out[skill] = roundi(float(ranks)*parts[skill]/whole)
	if role=="F":
		out["Fitness"] = mini(7,ranks/8)
	return out

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var given := {"ranks":"60","foe":"boar:2","way":"never","fights":"40","party":"FFH","from":"1","rest":"20","gift":""}
	for arg in OS.get_cmdline_user_args():
		given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	var foes := []
	for one in given.foe.split("+"):
		foes.append([one.get_slice(":",0),int(one.get_slice(":",1))])
		if not Borrowers.Encounter.FORMS.has(foes[-1][0]):
			printerr("There is no %s. There are: %s" % [one,", ".join(Borrowers.Encounter.FORMS.keys())])
			quit(2)
			return
	var bots := Borrowers.new()
	bots.way = given.way
	bots.rest = float(given.rest)
	bots.gift = given.gift
	var party := []
	for role in given.party:
		party.append([{"F":"Fighter","H":"Healer","T":"Traveller"}[role],build(role,int(given.ranks))])
	var sums := {"won":0.0,"clean":0.0,"seconds":0.0,"raises":0.0,"fell":0.0,"health":0.0}
	var fights := int(given.fights)
	var early := 0
	for i in fights:
		for foe in foes:
			var before := bots.asked
			var r := bots.fight(party,foe,int(given.from)+i,150.0)
			if foe!=foes[-1]:
				early += bots.asked-before
				continue
			for key in sums:
				sums[key] += float(r[key])
	print("BORROW ranks=%s foe=%s party=%s way=%s%s fights=%d won=%d clean=%d fell=%d raises=%d seconds=%.1f health=%.2f borrowed=%d early=%d" % [given.ranks,given.foe,given.party,given.way," "+given.gift if given.gift else "",fights,sums.won,sums.clean,sums.fell,sums.raises,sums.seconds/fights,sums.health/fights,bots.asked-early,early])
	quit()
