extends "res://tests/playthrough.gd"
## Plays Chapter Four the same way: from the end of a real v1.8.0 journey to the
## last line, with a thumb on the stick and taps on the drawn buttons.
## godot --headless --fixed-fps 30 --path . --script tests/playthrough_bell.gd
## Add `-- from=b_hum` to begin after that step of the hall, `-- plain` to leave
## out everything optional, or `-- shots=DIR` under a real display.
const Hall = preload("res://scripts/hall.gd")
var plain = false

func passable(kind: String) -> Callable:
	if kind=="hub": return super(kind)
	var solid = g.vault.blockers()
	return func(p): return g.vault.open_at(p,solid)

func has(key: String) -> bool:
	return g.model.marks.get(key,false)==true

## One errand at a time, in the order someone might find them.
func hall_errand() -> bool:
	if OS.is_stdout_verbose(): note("at %s, Tova %s" % [g.hero,g.vault.tova])
	await wait(.2)
	if not has("b_plates"):
		if g.vault.stand!=Hall.PLATES[1]: return await go_use("ask1","hall")
		await go(Hall.PLATES[0],"hall",16.0)
		await wait(1.0)
		return true
	if not has("b_arch"): return await go(Vector2(930,1800),"hall",16.0)
	if not has("b_trial"): return await go_use("construct","hall")
	if not has("b_vane"): return await go(Vector2(210,1560),"hall",16.0)
	if not has("b_ram"):
		if g.hero.y>1440.0:
			await wait(1.5)
			return await go(Hall.CALL_SPOT,"hall",18.0)
		if g.hero.y>1080.0:
			if g.vault.spin: await go_use("call","hall")
			await wait(1.6)
			return await go(Vector2(210,845),"hall",16.0)
		return await go_use("ram","hall") if has("b_goat") else await go(Vector2(210,845),"hall",16.0)
	if not has("b_awake"): return await go(Vector2(760,900),"hall",18.0)
	if not has("b_gate"):
		# Whichever jar is empty gets the next spark.
		var want = "jar1" if g.vault.jars[1]<=.0 else "jar0"
		if not plain and not has("b_short"): want = "short"
		if g.vault.turns[0]!=(0 if want=="jar0" else 1): await go_use("turn0","hall")
		if want!="jar0" and g.vault.turns[1]!=(0 if want=="jar1" else 1): await go_use("turn1","hall")
		await go_use("post","hall")
		await wait(1.3)
		return true
	if not plain:
		if not has("b_pell"):
			await go_use("east_post","hall")
			await wait(1.2)
			return true
		if not has("b_wound"): return await go_use("wound","hall")
		if not has("b_chest"): return await go_use("chest","hall")
	if not has("b_faced"): return await go(Vector2(930,450),"hall",16.0)
	return await go_use("proctor","hall")

func fight() -> void:
	var d = g.duel
	var kind: String = g.round_kind
	var from = clock
	var guard = false
	var read = 0.0
	var before = 0.0
	var spots = Touch.cluster(g.safe)
	while g.mode=="fight":
		if d.warning>before: read = clock+.27
		before = d.warning
		var gap = absf(d.player_x-d.enemy_x)
		var want = false
		if d.warning>0 and clock>=read:
			if d.bolting:
				# Be walking when the mark stops, and roll when there is a wall.
				var back = -d.direction()
				var room = d.player_x-85.0 if back<0.0 else 1195.0-d.player_x
				if d.warning<.56 and room>100.0: lean(Vector2(back,0))
				else: lean(Vector2.ZERO)
				if room<=100.0 and d.warning<.22 and d.evade<=0: tap("evade")
			elif d.gathering and d.lightning:
				lean(Vector2(d.direction(),0) if gap>400 else Vector2.ZERO)
				await flick_to("lightning")
				if d.jolt_cd<=0 and gap<=420: tap_element()
			elif d.heavy:
				lean(Vector2.ZERO)
				if d.warning<.24 and d.evade<=0: tap("evade")
			else:
				lean(Vector2.ZERO)
				want = d.warning<.26
		elif d.warning<=0 or clock<read:
			if gap>130: lean(Vector2(d.direction(),0))
			else:
				lean(Vector2.ZERO)
				if d.stamina>(34 if d.recovering>0 else 54) and d.attack_cd<=0: tap("strike")
			if d.warning<=0 and d.spell_cd<=0 and d.stamina>56 and gap<440:
				await flick_to("ember")
				tap_element()
			elif d.warning<=0 and d.water and d.tide_cd<=0 and d.stamina>74 and gap<400:
				await flick_to("water")
				tap_element()
		if want!=guard:
			touch(spots.guard[0],7,want)
			guard = want
		if d.hp<d.max_hp*.45: tap("heal_core")
		await frame()
		if clock-from>240.0:
			note("stuck in a fight: him %d, me %d, gap %d, stamina %d, warning %.2f" % [d.enemy_hp,d.hp,gap,d.stamina,d.warning])
			quit(1)
			return
	if guard: touch(spots.guard[0],7,false)
	lean(Vector2.ZERO)
	var won: bool = d.result==1
	if not won: losses += 1
	note("%s: %s with %d health left, %d s, Jolt landed %d, Pigeon dived %d" % [kind,"won" if won else "lost",maxf(0,d.hp),clock-from,d.jolts,d.dives])

func play() -> void:
	plain = OS.get_cmdline_user_args().has("plain")
	root.size = Vector2i(1600,720)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.touch_mode = true
	seed(11)
	g.model = Progress.from_code(FileAccess.get_file_as_string("res://tests/fixtures/v1.8.0-code.txt"))
	g.world = World.new()
	g.hero = g.world.free_spot(Vector2(g.model.location.x,g.model.location.y))
	g.settle_view()
	g.mode = "hub"
	note("a v1.8.0 journey, mastery %d, blade %d, armour %d" % [g.model.mastery,g.model.blade,g.model.armour])
	if from_step!="":
		g.model.bell = "trial"
		g.surface_spot = Quests.HALL
		g.hero = Quests.HALL
		for key in Quests.BELL_NEEDS:
			g.model.marks[key] = true
			if key==from_step: break
		g.model.lightning_mastery = 1 if g.model.marks.has("b_awake") else 0
		g.enter_vault("hall")
	var tries = 0
	while g.model.in_bell() and tries<120:
		tries += 1
		await settle()
		if not g.model.in_bell(): break
		if g.mode=="vault":
			await hall_errand()
			continue
		if g.model.hp<70:
			await go(site("heal"),"hub",50.0)
			g.model.hp = g.model.max_hp()
			g.model.injury = 0
		match g.model.bell:
			"term": await go(site("mentor"),"hub",50.0)
			"line","dry": await go(site("lab"),"hub",50.0)
			"yard","marks": await go(Quests.YARD,"hub",40.0)
			"trial": await go(Quests.HALL,"hub",30.0)
		if g.mode=="hub": tap("interact")
		await frame()
	await settle()
	var done: bool = not g.model.in_bell() and g.model.lightning and has("b_pass")
	if done:
		# And a word with Tova, now that it is over.
		await go(Quests.BENCH,"hub",50.0)
		if g.mode=="hub": tap("interact")
		await frame()
		done = g.talk_id.begins_with("tova")
		await settle()
		done = done and has("b_close")
	note("chapter complete" if done else "STOPPED at %s with %s" % [g.model.bell,g.model.marks.keys().filter(func(k): return k.begins_with("b_"))])
	print("PLAYTHROUGH %s: %d min %02d s of play, %d losses, Lightning %d, cores %d" % ["PASSED" if done else "FAILED",int(clock)/60,int(clock)%60,losses,g.model.lightning_mastery,g.model.count_item("core_lightning")])
	quit(0 if done else 1)
