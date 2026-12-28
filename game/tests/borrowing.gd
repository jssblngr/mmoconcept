# What borrowing is worth in a fight (loan.gd): a measurement, not a pass or fail suite.
# The scripted parties of party.gd on the real server world, one fight after another with
# a short rest between, so that what is owed is still owed in the next.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/borrowing.gd -- \
#     ranks=60 foe=boar:2 way=never|free|needed fights=40 [party=FFH] [from=1] [rest=20]
# way  never: nobody borrows. free: as soon as they are at a creature and don't owe.
#      needed: a Fighter when somebody is below half, or down.
extends SceneTree

const Loan = preload("res://loan.gd")
const Training = preload("res://training.gd")

class Borrowers extends "res://tests/party.gd":
	const Loan = preload("res://loan.gd")
	var way := "never"
	var rest := 20.0
	var owed := {}          # who -> what they still owe the Sun after the last one
	var asked := 0
	func begins(w,people: Array):
		w.weather.start(w.clock,["weather=clear"])
		w.clock.running = false
		w.clock.hour = 13.0
		for g in people:
			for id in Loan.ALL:
				Loan.learn(g.book,id)
			g.book.loan.sun = maxf(0.0,owed.get(g.who,0.0)-rest)
			Loan.settle(g.book)
	func bot(w,g,party: Array,foes: Array) -> bool:
		if g.fight.player.health>0 and way!="never" and g.book.loan.on=="":
			for id in Loan.ALL:
				if Loan.has(g.book,id) and not Loan.owes(g.book,id) and wants(g,party,id):
					request += 1
					w.action(g,request,"borrow",id,"")
					asked += int(g.book.loan.on==id)
		return super.bot(w,g,party,foes)
	func wants(g,party: Array,_id: String) -> bool:
		var hurt := party.filter(func(o): return not o.has_meta("gone") and o.fight.player.health<o.fight.player.vitality*.5)
		return g.fight.engaged!=null and (way=="free" or not hurt.is_empty())
	func ends(people: Array):
		for g in people:
			owed[g.who] = Loan.kept(g.book)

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
	var given := {"ranks":"60","foe":"boar:2","way":"never","fights":"40","party":"FFH","from":"1","rest":"20"}
	for arg in OS.get_cmdline_user_args():
		given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	if not Borrowers.Encounter.FORMS.has(given.foe.get_slice(":",0)):
		printerr("There is no %s. There are: %s" % [given.foe,", ".join(Borrowers.Encounter.FORMS.keys())])
		quit(2)
		return
	var bots := Borrowers.new()
	bots.way = given.way
	bots.rest = float(given.rest)
	var party := []
	for role in given.party:
		party.append([{"F":"Fighter","H":"Healer","T":"Traveller"}[role],build(role,int(given.ranks))])
	var foe := [given.foe.get_slice(":",0),int(given.foe.get_slice(":",1))]
	var sums := {"won":0.0,"clean":0.0,"seconds":0.0,"raises":0.0,"fell":0.0,"health":0.0}
	var fights := int(given.fights)
	for i in fights:
		var r := bots.fight(party,foe,int(given.from)+i,150.0)
		for key in sums:
			sums[key] += float(r[key])
	print("BORROW ranks=%s foe=%s party=%s way=%s fights=%d won=%d clean=%d fell=%d raises=%d seconds=%.1f health=%.2f borrowed=%d" % [given.ranks,given.foe,given.party,given.way,fights,sums.won,sums.clean,sums.fell,sums.raises,sums.seconds/fights,sums.health/fights,bots.asked])
	quit()
