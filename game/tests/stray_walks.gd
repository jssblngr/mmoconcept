# SPOILERS. What it is like to bring a lost light home (strays.gd): a measurement, not a pass
# or fail suite. Bots of so many ranks on the real server world, with everything that lives
# there, by night and with nothing lit. They go by their light alone: stand until it is
# ahead of them, and then towards it.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/stray_walks.gd -- light=fort party=H nights=6 [way=looks|knows] [fights=no|yes] [ranks=500] [from=1] [moon=14]
# party  H a healer alone, HFF with two Fighters beside them, who fight whatever comes
# way    looks: after the light while it is ahead of them, and standing still while it isn't. knows: runs all the way, as
#        somebody who has been there before
# fights whether the healer hits back at whatever is within reach, or never stops for it
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Strays = preload("res://strays.gd")
const Loan = preload("res://loan.gd")
const Training = preload("res://training.gd")
const NAMES := ["Mara","Brand","Corin"]

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var given := {"light":"fort","party":"H","nights":"6","way":"looks","fights":"no","ranks":"500","from":"1","moon":"14"}
	for arg in OS.get_cmdline_user_args():
		given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	Loan.opened = true
	var light := Strays.find(given.light)
	var motion := Motion.new()
	motion.index_map()
	var home := 0
	var took := 0.0
	var least := 1.0
	var health := 0.0
	var fell := 0
	var bit := {}
	for n in int(given.nights):
		seed(int(given.from)+n)
		var w := World.new(motion,"user://walks%d/" % n)
		w.habitat.rng.seed = int(given.from)+n
		w.habitat.spawn_rng.seed = int(given.from)+n
		w.habitat.populate()
		w.clock.running = false
		w.clock.hour = 23.0
		w.clock.moon = float(given.moon)
		w.weather.start(w.clock,["weather=clear"])
		var party := []
		for i in given.party.length():
			w.join(NAMES[i],i+2)
			var g = w.people[NAMES[i]]
			g.book.file = ""
			g.book.profession = "Healer" if given.party[i]=="H" else "Fighter"
			var ranks := Loan.even(g.book.profession,int(given.ranks))
			for skill in ranks:
				g.book.lessons[skill] = Training.threshold(ranks[skill])
			g.book.stone = false
			g.book.apply_training()
			var p = g.fight.player
			p.health = p.vitality
			p.balance = p.capacity
			p.spirit = p.spirit_max
			g.fight.motion.ensure_at(light.way[0])
			g.fight.motion.point = motion.resume(light.way[0]+light.way[1].direction_to(light.way[0]).rotated([0.0,.7,-.7][i])*1.8*mini(i,1))
			party.append(g)
		var healer = party[0]
		healer.book.strays.asked = true
		var last := {}
		var t := 0
		while t<60*900 and healer.fight.player.health>0 and light.id not in healer.book.strays.done:
			t += 1
			var own = w.strays.out.get("Mara")
			for g in party:
				var p = g.fight.player
				if p.health<=0:
					continue
				var at: Vector2 = g.fight.motion.point
				# Healing is allowed. The light waits in the dark meanwhile.
				if g==healer:
					var part: float = p.health/p.vitality
					if part<.6 and not g.book.stone and p.spirit>20:
						g.book.show_stone(true)
						g.fight.care.self_care(g.book,true)
					elif g.book.stone and (part>.95 or p.spirit<2):
						g.book.show_stone(false)
						g.fight.care.release()
				var foe = null
				for s in w.habitat.roster.list:
					if s.health>0 and s.alert and s.definition.bites and s.point.distance_to(at)<(5.0 if g!=healer else 2.5) and (foe==null or s.point.distance_to(at)<foe.point.distance_to(at)):
						foe = s
				var to := Vector2.ZERO
				var active := true
				if foe and (g!=healer or given.fights=="yes"):
					to = at.direction_to(foe.point)
				elif g!=healer:
					var beside: Vector2 = healer.fight.motion.point-healer.fight.player.facing.rotated(.6 if party.find(g)==1 else -.6)*2.2
					to = at.direction_to(beside) if at.distance_to(beside)>1.0 else Vector2.ZERO
				elif own and own.mode==Strays.GOES:
					var far := Strays.along(light.way,at)
					if given.way=="knows":
						to = at.direction_to(Strays.place(light.way,far+3.0))
					else:
						# Going somewhere it isn't, they notice, and stop to look.
						var it: Vector2 = own.at-at
						var pause: int = g.get_meta("pause",90)-1
						if pause<=0 and own.shown and it.length()>1.0 and g.fight.player.facing.dot(it.normalized())<-.2 and g.fight.motion.velocity.length()>1:
							pause = 75
						g.set_meta("pause",pause)
						to = Vector2.ZERO if pause>0 else it.normalized()
				active = to!=Vector2.ZERO
				w.steer(g,g.sequence+1,to,active)
				if last.has(g) and p.health<last[g]-1:
					for s in w.habitat.roster.list:
						if s.alert and s.lunge>0 and s.point.distance_to(at)<4:
							bit[s.definition.id] = bit.get(s.definition.id,0)+1
							break
				last[g] = p.health
			if "say" in given and t%30==0 and t<900 and own:
				print("at ",party.map(func(g): return g.fight.motion.point.snapped(Vector2(.1,.1)))," light ",own.at.snapped(Vector2(.1,.1))," still ",snappedf(own.still,.01)," mode ",own.mode)
			w.step()
			least = minf(least,healer.fight.player.health/healer.fight.player.vitality)
		home += int(light.id in healer.book.strays.done)
		fell += party.filter(func(g): return g.fight.player.health<=0).size()
		took += t/60.0
		health += maxf(0,healer.fight.player.health/healer.fight.player.vitality)
		if healer.fight.player.health<=0:
			print("  night %d: down at %s after %.0f s, %.0f m along" % [n,healer.fight.motion.point.round(),t/60.0,Strays.along(light.way,healer.fight.motion.point)])
		elif light.id not in healer.book.strays.done:
			print("  night %d: not there after %.0f s, at %s" % [n,t/60.0,healer.fight.motion.point.round()])
	var nights := float(given.nights)
	print("WALK %s party=%s way=%s fights=%s ranks=%s: home %d of %s, fell %d, %.0f s, healer's Health at the end %.0f%%, least %.0f%%, bitten by %s" % [given.light,given.party,given.way,given.fights,given.ranks,home,given.nights,fell,took/nights,100*health/nights,100*least,bit])
	quit()
