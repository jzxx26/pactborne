extends SceneTree
## Plays Chapter Three from the finished river to the last line, through the
## screen: a thumb on the stick, taps on the drawn buttons, and nothing else.
## Slower than the smoke test, so run it before a release:
## godot --headless --fixed-fps 30 --path . --script tests/playthrough.gd
## Add `-- from=e_quiet` to begin after that step of the cave, or `-- shots=DIR` under a real display to keep pictures of the way.
const Progress = preload("res://scripts/progress.gd")
const Quests = preload("res://scripts/quests.gd")
const World = preload("res://scripts/world.gd")
const Cave = preload("res://scripts/cave.gd")
const Touch = preload("res://scripts/touch_controls.gd")
const DT = 1.0/30.0
var g
var clock = 0.0
var stick = false
var shots = ""
var shot_ids = {}
var log_lines = []
var losses = 0
var from_step = ""
var heard = ""
var ground = {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): shots = a.trim_prefix("shots=")
		if a.begins_with("from="): from_step = a.trim_prefix("from=")
	call_deferred("play")

func note(text: String) -> void:
	log_lines.append(text)
	print("%4d s  %s" % [clock,text])

func touch(at: Vector2, index: int, down: bool) -> void:
	var e = InputEventScreenTouch.new()
	e.index = index
	e.pressed = down
	e.position = g.get_global_transform()*at
	g._input(e)

func slide(at: Vector2, index: int) -> void:
	var e = InputEventScreenDrag.new()
	e.index = index
	e.position = g.get_global_transform()*at
	g._input(e)

func button(action: String):
	for h in g.hits:
		if h.action==action and h.get("enabled",true): return h.center if h.has("center") else h.rect.get_center()
	return null

func tap(action: String) -> bool:
	var at = button(action)
	if at==null: return false
	touch(at,5,true)
	touch(at,5,false)
	return true

func lean(way: Vector2) -> void:
	var rest: Vector2 = g.joy_center()
	if way.length()<.05:
		if stick: touch(rest,0,false)
		stick = false
		return
	if not stick or g.joy_index!=0:
		touch(rest,0,true)
		stick = true
	slide(rest+way.limit_length(1.0)*Touch.STICK_RADIUS*g.settings.stick_size,0)

func frame() -> void:
	g._process(DT)
	clock += DT
	await process_frame
	if shots!="":
		var key = g.mode+g.talk_id if g.mode=="talk" else "fight "+g.round_kind if g.mode=="fight" and g.duel.warning>0 else ""
		if key!="" and not shot_ids.has(key) and (g.mode!="talk" or g.talk_line>=2):
			shot_ids[key] = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%02d_%s.png" % [shots,shot_ids.size(),key.replace(" ","_").to_lower()])

# --- Finding a way -----------------------------------------------------------------
func passable(kind: String) -> Callable:
	if kind=="hub":
		# The open world is large and never changes, so look at it only once.
		if ground.is_empty():
			for x in range(int(World.SIZE.x/20.0)+1):
				for y in range(int(World.SIZE.y/20.0)+1): ground[Vector2i(x,y)] = x>2 and y>2 and x*20<World.SIZE.x-45 and y*20<World.SIZE.y-45
			for wall in g.world.collision_cache:
				var box: Rect2 = wall.grow(4)
				for x in range(ceili(box.position.x/20.0),floori(box.end.x/20.0)+1):
					for y in range(ceili(box.position.y/20.0),floori(box.end.y/20.0)+1): ground[Vector2i(x,y)] = false
		return func(p): return ground.get(Vector2i((p/20.0).round()),false)
	var solid = g.vault._shared()
	if kind=="snake": return func(p): return g.vault.snake_open(p,solid)
	return func(p): return g.vault.open_at(p,solid)

func find_way(from: Vector2, to: Vector2, kind: String, reach: float) -> Array:
	var size = 20.0 if kind=="hub" else 6.0 if kind=="snake" else 12.0
	var open = passable(kind)
	var known = {}
	var ok = func(p):
		if not known.has(p): known[p] = open.call(p)
		return known[p]
	var start = Vector2i((from/size).round())
	var came = {start:start}
	var queue = [start]
	var i = 0
	while i<queue.size():
		var at: Vector2i = queue[i]
		i += 1
		if (Vector2(at)*size).distance_to(to)<reach:
			var way = [to] if reach<14.0 else []
			while at!=start:
				way.push_front(Vector2(at)*size)
				at = came[at]
			return way
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
			var n: Vector2i = at+d
			if came.has(n) or not ok.call(Vector2(n)*size): continue
			if d.x!=0 and d.y!=0 and not (ok.call(Vector2(at.x+d.x,at.y)*size) and ok.call(Vector2(at.x,at.y+d.y)*size)): continue
			came[n] = at
			queue.append(n)
	return []

## Walk (or crawl) there with the stick. False if there is no way or it takes too long.
func go(to: Vector2, kind: String, reach: float = 40.0) -> bool:
	var mode: String = g.mode
	var here = func(): return g.vault.snake if kind=="snake" else g.hero
	var way = find_way(here.call(),to,kind,reach)
	if way.is_empty() and here.call().distance_to(to)>reach+14.0: return false
	var stuck = 0
	var late = clock+60.0
	while not way.is_empty() and clock<late:
		if g.mode!=mode:
			lean(Vector2.ZERO)
			return true
		var at: Vector2 = here.call()
		while way.size()>1 and at.distance_to(way[0])<(9.0 if kind=="snake" else 16.0): way.pop_front()
		if way.size()==1 and at.distance_to(way[0])<(8.0 if kind=="snake" else 12.0): break
		var gap: Vector2 = way[0]-at
		lean(gap.normalized()*clampf(gap.length()/(12.0 if kind=="snake" else 14.0),.45,1.0))
		await frame()
		stuck = stuck+1 if here.call().distance_to(at)<.4 else 0
		if stuck>12:
			way = find_way(here.call(),to,kind,reach)
			stuck = 0
			if way.is_empty(): break
	lean(Vector2.ZERO)
	await frame()
	return true

func use(id: String) -> bool:
	for i in range(8):
		await frame()
		if g.near_site().get("id","")==id: return tap("interact")
	note("could not use "+id+" at "+str(g.hero)+", near "+str(g.near_site().get("id","nothing")))
	return false

func go_use(id: String, kind: String) -> bool:
	for place in g.vault.places():
		if place.id==id:
			await go(place.at,kind,46.0 if kind!="snake" else 26.0)
			return await use(id)
	note("no place called "+id)
	return false

func wait(seconds: float) -> void:
	for i in range(ceili(seconds/DT)): await frame()

# --- Everything that is not walking ---------------------------------------------------
func flick_to(element: String) -> void:
	var way = g.loadout().find(element)
	if way<0 or g.ready_element==element: return
	var at: Vector2 = Touch.cluster(g.safe).element[0]
	touch(at,6,true)
	await frame()
	slide(at+Touch.PETALS[way]*60.0,6)
	await frame()
	touch(at+Touch.PETALS[way]*60.0,6,false)

func tap_element() -> void:
	var at: Vector2 = Touch.cluster(g.safe).element[0]
	touch(at,6,true)
	touch(at,6,false)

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
			lean(Vector2.ZERO)
			if d.quaking and d.earth:
				await flick_to("earth")
				if d.stone<=0 and d.warning<.9: tap_element()
				want = d.warning<.5
			elif d.quaking: lean(Vector2(-d.direction(),0))
			elif d.heavy:
				if d.warning<.24 and d.evade<=0: tap("evade")
			else: want = d.warning<.26
		elif d.warning<=0 or clock<read:
			if d.sunk: lean(Vector2.ZERO)
			elif gap>130: lean(Vector2(d.direction(),0))
			else:
				lean(Vector2.ZERO)
				if d.stamina>(34 if d.recovering>0 else 50) and d.attack_cd<=0: tap("strike")
			if d.warning<=0 and d.spell_cd<=0 and d.stamina>52 and gap<440 and not d.sunk:
				await flick_to("ember")
				tap_element()
			elif d.warning<=0 and d.water and d.tide_cd<=0 and d.stamina>70 and gap<400 and not d.sunk:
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
	note("%s: %s with %d health left, %d s, Stone held %d" % [kind,"won" if won else "lost",maxf(0,d.hp),clock-from,d.stones])

## Let whatever is on screen finish, reading at a normal pace.
func settle() -> void:
	var guard = 0
	while guard<20000:
		guard += 1
		match g.mode:
			"talk":
				if g.talk_id!=heard:
					heard = g.talk_id
					note("scene: "+heard)
				if g.talk_lines[g.talk_line][0]=="choice": tap("choice_1")
				elif g.talk_age>.5:
					# Anywhere on the screen turns the page.
					touch(Vector2(640,600),5,true)
					touch(Vector2(640,600),5,false)
			"awakening":
				if g.awaken_age>4.5: tap("return")
			"result":
				if g.result_elapsed>1.2: tap("return")
			"fight": await fight()
			"hub","vault": return
		await frame()

func small(on: bool) -> void:
	if g.steering()!=on: tap("small")
	await frame()

## What is left to do in the cave, one errand at a time.
func cave_errand() -> bool:
	var m = g.model.marks
	if OS.is_stdout_verbose(): note("at %s, Vesper %s" % [g.hero,g.vault.snake])
	var has = func(key): return m.get(key,false)==true
	if not has.call("e_root"): return await go_use("rootbound","cave")
	if not has.call("e_slab"): return await go_use("slab","cave")
	if not has.call("e_met"): return await go(Vector2(1020,1880),"cave",16.0)
	if not has.call("e_stoneback"): return await go_use("stoneback","cave")
	if not has.call("e_awake"): return await go(Vector2(430,1560),"cave",16.0)
	if not has.call("e_quiet"):
		await frame()
		return true
	if not has.call("e_nook"):
		await go(Vector2(1240,1800),"cave",16.0)
		await small(true)
		if not has.call("e_fetch"): await go_use("fetch","snake")
		await go_use("nook_wedge","snake")
		await small(false)
		return true
	if not has.call("e_coil"): return await go_use("coil","cave")
	if not has.call("e_chest"): return await go_use("chest","cave")
	if not has.call("e_stone"):
		await go(Cave.TIPPING[0][0],"cave",13.0)
		await wait(.6)
		await small(true)
		return await go_use("loose","snake")
	if not has.call("e_wedge"):
		await small(false)
		await wait(3.0)
		await go(Cave.TIPPING[1][0],"cave",13.0)
		await wait(.6)
		await small(true)
		await go(Vector2(1236,864),"snake",8.0)
		await small(false)
		await go(Cave.TIPPING[2][0],"cave",13.0)
		await wait(.6)
		await small(true)
		return await go_use("gate_wedge","snake")
	if not has.call("e_faced"): return await go(Vector2(1020,700),"cave",16.0)
	if not has.call("e_warden"): return await go_use("warden","cave")
	if not has.call("e_bit"): return await go(Vector2(1020,700),"cave",16.0)
	return await go_use("give","cave")

func site(id: String) -> Vector2:
	return World.SITES.filter(func(s): return s.id==id)[0].at

func play() -> void:
	root.size = Vector2i(1600,720)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.touch_mode = true
	seed(7)
	g.model = Progress.from_code(FileAccess.get_file_as_string("res://tests/fixtures/v1.7.0-code.txt"))
	g.world = World.new()
	g.hero = g.world.free_spot(Vector2(g.model.location.x,g.model.location.y))
	g.settle_view()
	g.mode = "hub"
	note("a v1.7.0 journey, mastery %d, blade %d, armour %d" % [g.model.mastery,g.model.blade,g.model.armour])
	if from_step!="":
		g.model.roots = "cave"
		g.surface_spot = Vector2(2324,1850)
		g.hero = g.surface_spot
		for key in Quests.ROOTS_NEEDS:
			g.model.marks[key] = true
			if key==from_step: break
		g.model.earth_mastery = 1 if g.model.marks.has("e_awake") else 0
		g.enter_vault("cave")
	var tries = 0
	while g.model.in_roots() and tries<80:
		tries += 1
		await settle()
		if not g.model.in_roots(): break
		if g.mode=="vault":
			await cave_errand()
			continue
		if g.model.hp<60:
			# A real player rests before going back in.
			await go(site("heal"),"hub",50.0)
			g.model.hp = g.model.max_hp()
			g.model.injury = 0
		match g.model.roots:
			"scratch": 
				await go(site("heal"),"hub",50.0)
				if g.mode=="hub": tap("interact")
			"hill","cave":
				await go(Quests.CAVE,"hub",50.0)
				if g.mode=="hub": tap("interact")
			"lamp":
				await go(site("lab"),"hub",50.0)
				if g.mode=="hub": tap("interact")
		await frame()
	await settle()
	var done: bool = not g.model.in_roots() and g.model.earth and g.model.marks.get("e_rest",false)==true
	note("chapter complete" if done else "STOPPED at %s with %s" % [g.model.roots,g.model.marks.keys()])
	print("PLAYTHROUGH %s: %d min %02d s of play, %d losses, Earth %d, Water %d" % ["PASSED" if done else "FAILED",int(clock)/60,int(clock)%60,losses,g.model.earth_mastery,g.model.water_mastery])
	quit(0 if done else 1)
