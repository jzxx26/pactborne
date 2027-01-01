extends SceneTree
## Simulated players with human reaction times and human mistakes. Not a pass or
## fail test: it prints win rates, so a new fight can be tuned against old ones.
## godot --headless --path . --script tests/players.gd -- [fights=N] [filter...]
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
const DT = 1.0/60.0
# reaction, its spread, timing error, chance to misread, how often they rush in.
const PEOPLE = {"new":[.36,.07,.105,.16,.34],"steady":[.30,.05,.075,.085,.20],"sharp":[.25,.04,.050,.035,.10]}
# Changing the ready element is a flick and then a tap.
const FLICK = .30
# Opponent, Fire, Water, Earth, blade, armour, and Lightning once there is any.
const FIGHTS = [["Thornback",10,0,0,1,1],["Cinderback",30,0,0,1,1],["Elder Thornback",0,0,0,1,1],["Ember Sentinel",45,0,0,2,2],["Vault Sentry",55,0,0,2,2],["Hollow Thornback",58,0,0,2,2],
	["Drowned Husk",62,0,0,2,2],["Silt Stalker",62,0,0,2,2],["Tide Warden",64,1,0,2,2],["Thornback",66,20,1,2,2],["Cinderback",66,20,1,2,2],["Tide Warden",66,20,1,2,2],
	["Rootbound Thornback",66,14,0,2,2],["Stoneback",66,14,0,2,2],["Stone Coil",68,16,1,2,2],["Hollow Warden",70,18,3,2,2],["Hollow Warden",70,18,3,3,3],
	["Trial Construct",72,20,6,2,2],["Steeple Ram",72,20,6,2,2],["Wound Construct",74,22,8,2,2,1],["The Proctor",74,22,8,2,2,4],["The Proctor",74,22,8,3,3,4],["The Proctor",100,38,13,3,2,4]]
var rng = RandomNumberGenerator.new()

func journey(f: Array):
	var p = Progress.new()
	p.stage=4;p.mastery=f[1];p.water_mastery=f[2];p.blade=f[4];p.armour=f[5];p.counter=f[1]>=45;p.bond=60
	if "earth_mastery" in p: p.earth_mastery=f[3]
	if "lightning_mastery" in p and f.size()>6: p.lightning_mastery=f[6]
	if p.has_method("add_item"): p.add_item("core_earth",2)
	p.hp=p.max_hp()
	return p

func fight(f: Array, who: Array, use_stone: bool = true) -> Array:
	var d = Duel.new(journey(f),f[0])
	if "partner" in d and f[0] in ["Trial Construct","Wound Construct","The Proctor"]: d.partner = "tova"
	var stony: bool = "earth" in d and d.earth and use_stone
	var many: bool = "earth" in d
	var ready = "ember"
	var free_at = 0.0
	var t = 0.0
	var before = 0.0
	var seen = -1.0
	var plan = ""
	var at = 0.0
	var hold = 0.0
	var nerve = 0.0
	var side = -1.0
	while d.result==0 and t<240.0:
		t += DT
		# A new wind-up: read it, sometimes wrongly, and decide when to answer.
		if d.warning>0 and (before<=0 or d.warning>before+.05):
			seen = t+maxf(.12,rng.randfn(who[0]*(.72 if before>0 or d.chain>0 and plan!="" else 1.0),who[1]))
			plan = ""
		before = d.warning
		if d.warning>0 and plan=="" and t>=seen:
			var quake: bool = "quaking" in d and d.quaking
			var full: bool = "gathering" in d and d.gathering
			var bolt: bool = "bolting" in d and d.bolting
			plan = "quake" if quake else "gather" if full else "run" if bolt else "evade" if d.heavy else "guard"
			if rng.randf()<who[3]: plan = ["none","guard","evade"][rng.randi()%3] if not quake and not full else "none"
			if full and plan=="gather" and ready!="lightning":
				ready = "lightning"
				free_at = t+FLICK
			at = maxf(.02,rng.randfn(.19,who[2]))
			if plan=="evade" and stony and ready=="earth" and d.stone_cd<=0 and rng.randf()<.5: plan = "stone"
			if quake and plan=="quake" and stony and ready!="earth":
				ready = "earth"
				free_at = t+FLICK
		d.guard = t<hold
		var gap = absf(d.player_x-d.enemy_x)
		if d.warning>0 and plan!="":
			match plan:
				"guard":
					if d.warning<=at: hold = maxf(hold,t+.16)
				"evade":
					if d.warning<=at and d.evade<=0:
						d.guard = false
						d.dodge()
						plan = "done"
				"run":
					# Be walking when it locks. With a wall behind, roll instead.
					d.guard = false
					if d.warning>d.BOLT_LOCK+.14: side = -d.direction()
					elif (d.player_x-85.0 if side<0.0 else 1195.0-d.player_x)<90.0 and absf(d.player_x-d.bolt_x)<d.BOLT_WIDE:
						if d.warning<=at and d.evade<=0: d.dodge()
					else: d.move_axis(side,DT)
				"gather":
					if d.jolt_cd<=0 and t>=free_at and gap<=420:
						d.guard = false
						d.jolt()
						plan = "done"
					elif gap>420: d.move_axis(d.direction(),DT)
				"stone","quake":
					if stony and (d.stone_cd<=0 or d.stone>0):
						if d.stone<=0 and d.warning<=.62 and t>=free_at: d.call_stone()
						if d.stone>0: hold = maxf(hold,t+.12)
					else: d.move_axis(-d.direction(),DT)
		elif d.warning<=0 or t<seen:
			# Between blows: close in, spend stamina, keep some for defence.
			nerve -= DT
			if nerve<=0:
				nerve = rng.randf_range(.5,1.1)
				plan = plan
			var rash: bool = rng.randf()<who[4]*DT*3.0
			var under: bool = "sunk" in d and d.sunk
			if d.hp<d.max_hp*.42 and d.can_use_core("core_earth"): d.use_core("core_earth")
			if under: pass
			elif gap>135: d.move_axis(d.direction(),DT)
			elif d.stamina>(34 if d.recovering>0 else 52) or rash: d.attack()
			if d.warning<=0 and t>=free_at and not under:
				var want = ""
				var shell: bool = d.shell>0
				if d.water and d.tide_cd<=0 and d.stamina>=54 and (shell or rng.randf()<.02): want = "water"
				elif d.fire and d.spell_cd<=0 and d.stamina>=50 and not shell: want = "ember"
				if want!="":
					if many and ready!=want:
						ready = want
						free_at = t+FLICK
					elif want=="water" and gap<420: d.tide()
					elif gap<470: d.command()
		d.step(DT)
	return [d.result==1,maxf(0,d.hp),t]

func _initialize() -> void:
	var runs = 40
	var only = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fights="): runs = int(a.trim_prefix("fights="))
		else: only.append(a)
	print("%-22s %-14s %s" % ["Opponent","F/W/E b a","  ".join(PEOPLE.keys().map(func(k): return "%-19s" % (k+" win hp time")))])
	for f in FIGHTS:
		if not only.is_empty() and not only.any(func(o): return f[0].contains(o)): continue
		var row = "%-22s %-14s " % [f[0],"%d/%d/%d %d %d" % [f[1],f[2],f[3],f[4],f[5]]]
		for name in PEOPLE:
			rng.seed = hash(f[0]+name)
			var won = 0;var left = 0.0;var time = 0.0
			for i in range(runs):
				var r = fight(f,PEOPLE[name])
				won += int(r[0]);left += r[1];time += r[2]
			row += "%3d%%  %3d  %3ds      " % [won*100/runs,left/runs,time/runs]
		print(row)
	quit()
