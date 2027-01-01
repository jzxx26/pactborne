extends "res://scripts/vault.gd"
## The Trial Hall: an exam in slate and copper, and a room that was there first.
## Tova walks behind the player and can be asked to stand somewhere. Her kestrel
## turns the vane, and Vesper's Spark runs along the copper in the floor.
const QuestArt = preload("res://scripts/quest_art.gd")
const ACADEMY = preload("res://assets/woodland/academy.webp")
const SCHOOL = preload("res://scripts/academy_atlas.gd").PARTS
const HALL_ROOMS = [Rect2(9,2,13,7),Rect2(14,9,3,3),Rect2(11,12,9,8),Rect2(14,20,3,3),Rect2(8,23,15,8),Rect2(14,31,3,3),Rect2(8,34,15,7),Rect2(14,41,3,3),Rect2(13,44,5,5),
	Rect2(1,24,5,6),Rect2(6,26,2,2),Rect2(1,18,5,3),Rect2(1,6,7,9),Rect2(8,13,3,2),
	Rect2(23,26,2,2),Rect2(25,24,5,6),Rect2(26,21,3,3),Rect2(25,15,5,6)]
# Where the floor was left out on purpose, and what slides across it.
const GAPS = [Rect2(60,1260,300,180),Rect2(60,900,300,180)]
const SPANS = [Rect2(120,1260,180,180),Rect2(120,900,180,180)]
const SPAN_TIME = 1.1
const START_HALL = Vector2(930,2800)
const PLATES = [Vector2(600,2270),Vector2(1260,2270)]
const ARCH = Vector2(930,1850)
const TRIAL = Vector2(930,1600)
const VANE = Vector2(335,1350)
const VANE_SPOT = Vector2(252,1492)
const CALL_SPOT = Vector2(210,1170)
const RAM = Vector2(270,600)
const PIT = Vector2(930,950)
const PROCTOR = Vector2(930,300)
const SEAT = Vector2(930,196)
const STAIR = Vector2(1212,176)
const TUBE = Vector2(1146,822)
const PELL = Vector2(1700,1402)
const CHEST_AT = Vector2(1650,972)
const WOUND = Vector2(1650,1090)
# Every gate: [feet, which way it faces]. "side" ones are seen edge-on.
const GATES = {"plates":Vector2(930,2046),"north":Vector2(930,1386),"side":Vector2(662,900),"jars":Vector2(930,726),"east":Vector2(1650,1446)}
const POST = Vector2(930,1120)
const EAST_POST = Vector2(1545,1650)
const TURNS = [Vector2(760,1016),Vector2(1100,1016)]
const JARS = [Vector2(760,792),Vector2(1100,792)]
# A filled jar leaks. Long enough to turn one switch and come back.
const JAR_TIME = 7.5
const SPARK_SPEED = 900.0
const SPARK_REST = .9
const PRESS = 46.0
const FOLLOW = 78.0
const STORM = Color(.235,.255,.315)
const COPPER = Color("#b9743f")
const CHARGE = Color("#c9bcff")
var hero_at: Vector2 = START_HALL
var scene: String = ""
var scene_line: int = 0
var tova: Vector2 = START_HALL+Vector2(-60,30)
var stand: Vector2 = Vector2.INF
var trail: Array[Vector2] = []
var tova_stride: float = 0.0
var spin: bool = true
var turning: float = 0.0
var spun: float = 0.0
var spans: Array = [0.0,1.0]
var gates: Dictionary = {"plates":0.0,"north":0.0,"side":1.0,"jars":0.0,"east":.16}
var turns: Array[int] = [0,1]
var turn_show: Array[float] = [0.0,1.0]
var jars: Array = [0.0,0.0]
# Sparks on their way: {"path", "gone", "to"}.
var sparks: Array = []
var spark_rest: float = 0.0
var flash: float = 0.0
var storm: float = 4.0
var cast: Dictionary = {}

func _init() -> void: rests = true

func grid() -> Vector2i: return Vector2i(32,50)
func entry() -> Vector2: return START_HALL
func title() -> String: return "THE TRIAL HALL"
func steps_at() -> Vector2: return Vector2(930,2908)
func dark() -> Color: return STORM+Color(.62,.68,.86)*flash
func stone_sheet() -> Texture2D: return ACADEMY
func stone_part(name: String, number: int) -> Rect2: return SCHOOL["window" if name=="wall" and number%3==1 else name]
func surface(p: Vector2) -> String: return "wood" if SPANS.any(func(span): return span.has_point(p)) else "stone"

func paved(p: Vector2) -> bool:
	for room in HALL_ROOMS:
		if room.has_point(p/CELL): return true
	return false

func floor_at(p: Vector2) -> bool:
	if paved(p): return true
	for i in range(2):
		if spans[i]>=.97 and SPANS[i].has_point(p): return true
	return false

func refresh() -> void:
	for id in gates: gates[id] = gate_goal(id)
	if has("b_gate"): jars = [1.0,1.0]
	tova = entry()+Vector2(-60,30)
	trail.clear()
	stand = Vector2.INF
	spin = true
	spans = [1.0,1.0] if has("b_seen") else [1.0,0.0] if has("b_vane") else [0.0,1.0]

## Tova has to stay behind while Pigeon works the vane for the player.
func at_vane() -> bool:
	return has("b_vane") and not has("b_seen") and (stand==VANE_SPOT or Rect2(60,1440,300,360).has_point(hero_at))

func partnered() -> bool:
	return not has("b_pass")

func gate_goal(id: String) -> float:
	match id:
		"plates": return 1.0 if has("b_plates") else 0.0
		"north": return 1.0 if has("b_short") or has("b_pass") or scene=="alone" and scene_line<1 else 0.0
		"side": return 0.0 if has("b_seen") and not has("b_hum") and (scene=="doors" and scene_line>=1 or has("b_awake")) else 1.0
		"jars": return 1.0 if has("b_gate") else 0.0
		# Doorstop keeps this one from shutting.
		"east": return 1.0 if has("b_pell") or has("b_pass") else .16
	return 0.0

func blockers() -> Array[Rect2]:
	var list: Array[Rect2] = [Rect2(790,1834,34,22),Rect2(1036,1834,34,22),Rect2(PIT-Vector2(112,62),Vector2(224,66)),Rect2(JARS[0]-Vector2(24,20),Vector2(48,24)),Rect2(JARS[1]-Vector2(24,20),Vector2(48,24)),
		Rect2(POST-Vector2(18,14),Vector2(36,18)),Rect2(EAST_POST-Vector2(18,14),Vector2(36,18)),Rect2(CHEST_AT-Vector2(36,34),Vector2(72,38)),Rect2(SEAT-Vector2(62,40),Vector2(124,44)),Rect2(RAM-Vector2(92,46),Vector2(184,54))]
	for p in TURNS: list.append(Rect2(p-Vector2(16,12),Vector2(32,16)))
	for bench in _benches(): list.append(Rect2(bench-Vector2(50,20),Vector2(100,24)))
	for p in _columns(): list.append(Rect2(p-Vector2(22,22),Vector2(44,28)))
	if gates.plates<.9: list.append(Rect2(840,1990,180,54))
	if gates.north<.9: list.append(Rect2(840,1330,180,54))
	if gates.jars<.9: list.append(Rect2(840,670,180,54))
	if gates.east<.9: list.append(Rect2(1560,1390,180,54))
	if has("b_arch") and not has("b_trial"): list.append(Rect2(TRIAL-Vector2(62,44),Vector2(124,50)))
	if not has("b_wound"): list.append(Rect2(WOUND-Vector2(150,40),Vector2(300,46)))
	if not has("b_pass"): list.append(Rect2(PROCTOR-Vector2(60,40),Vector2(120,46)))
	return list

func _benches() -> Array:
	return [Vector2(620,1480),Vector2(620,1760),Vector2(1240,1480),Vector2(1240,1760),Vector2(660,430),Vector2(1200,430),Vector2(1730,1750)]

func _columns() -> Array:
	return [Vector2(700,2130),Vector2(1160,2130),Vector2(700,2400),Vector2(1160,2400),Vector2(560,1560),Vector2(1300,1560)]

# --- Conversations ------------------------------------------------------------------
func ambush(hero: Vector2) -> String:
	if has("b_plates") and not has("b_arch") and hero.y<1828.0: return "arch"
	if has("b_trial") and not has("b_alone"): return "alone"
	if has("b_alone") and not has("b_vane") and hero.x<342.0 and hero.y>1440.0 and hero.y<1800.0: return "vane"
	if has("b_vane") and not has("b_goat") and hero.y<866.0 and hero.x<480.0: return "goat"
	if has("b_ram") and not has("b_seen"): return "seen"
	if has("b_seen") and not has("b_awake") and hero.x>704.0 and hero.x<1200.0 and hero.y>720.0 and hero.y<1200.0: return "doors"
	if has("b_awake") and not has("b_hum"): return "humming"
	if has("b_gate") and not has("b_faced") and hero.y<486.0: return "count"
	if has("b_proctor") and not has("b_pass"): return "pass"
	return ""

func focus() -> Vector2:
	match scene:
		"arch": return ARCH-Vector2(0,40) if scene_line<7 else TRIAL+Vector2(0,60)
		"alone": return Vector2(930,1560)
		"vane": return Vector2(230,1340)
		"goat": return Vector2(330,650)
		"seen": return Vector2(300,700)
		"doors","humming": return PIT+Vector2(0,40)
		"pell": return Vector2(1630,1490)
		"count","pass": return PROCTOR+Vector2(0,110)
	return Vector2.INF

# --- Every frame ---------------------------------------------------------------------
func step(delta: float) -> String:
	clock += delta
	var event = ""
	storm -= delta
	flash = maxf(0.0,flash-delta*(2.6 if flash>.45 else 1.1))
	if storm<=0.0:
		storm = 5.5+fposmod(clock*7.3,6.0)
		flash = 1.0
		event = "thunder"
	for id in gates:
		var goal = gate_goal(id)
		if gates[id]==0.0 and goal>0.0 or gates[id]==1.0 and goal<1.0: event = "gate"
		gates[id] = move_toward(gates[id],goal,delta*(2.6 if goal<gates[id] else 1.0))
	_advance_partner(delta)
	_advance_cast(delta)
	var there = at_vane()
	turning = move_toward(turning,1.0 if there and spin else 0.0,delta*1.6)
	spun += delta*turning*7.0
	var wanted = [1.0,1.0] if has("b_seen") else [1.0 if turning>.5 else 0.0,0.0 if turning>.5 else 1.0] if has("b_vane") else [0.0,1.0]
	for i in range(2):
		if spans[i]!=wanted[i] and (spans[i]==0.0 or spans[i]==1.0) and has("b_vane"): event = "span"
		spans[i] = move_toward(spans[i],wanted[i],delta/SPAN_TIME)
	for i in range(2): turn_show[i] = move_toward(turn_show[i],float(turns[i]),delta*6.0)
	spark_rest = maxf(0.0,spark_rest-delta)
	if not has("b_gate"):
		for i in range(2):
			if jars[i]>0.0:
				jars[i] = maxf(0.0,jars[i]-delta/JAR_TIME)
				if jars[i]<=0.0: event = "empty"
	for i in range(sparks.size()-1,-1,-1):
		sparks[i].gone += delta*SPARK_SPEED
		if sparks[i].gone>=sparks[i].long:
			event = sparks[i].to
			sparks.remove_at(i)
			if event.begins_with("jar"): jars[int(event.right(1))] = 1.0
	if not has("b_plates") and pressed(0) and pressed(1): event = "plates"
	return event

## She walks where the player walked, a few steps behind.
func _advance_partner(delta: float) -> void:
	if not partnered(): return
	if trail.is_empty() or trail[-1].distance_to(hero_at)>10.0:
		trail.append(hero_at)
		if trail.size()>400: trail.pop_front()
	if at_vane(): stand = VANE_SPOT
	elif has("b_seen") and stand==VANE_SPOT or has("b_plates") and stand in PLATES: stand = Vector2.INF
	var before = tova
	if stand!=Vector2.INF: tova = tova.move_toward(stand,delta*235.0)
	elif tova.distance_to(hero_at)>900.0:
		tova = hero_at+Vector2(-44,16)
		trail.clear()
	elif tova.distance_to(hero_at)>FOLLOW and not trail.is_empty():
		var left = delta*(318.0 if tova.distance_to(hero_at)>108.0 else 268.0)
		while left>0.0 and not trail.is_empty() and tova.distance_to(hero_at)>FOLLOW*.8:
			var gap = tova.distance_to(trail[0])
			if gap<=left:
				tova = trail.pop_front()
				left -= gap
			else:
				tova = tova.move_toward(trail[0],left)
				left = 0.0
	var moved = tova.distance_to(before)
	tova_stride = tova_stride+moved*.075 if moved>.05 else 0.0

## Osric, Pell and their beasts, wherever the scene wants them.
func _advance_cast(delta: float) -> void:
	var goals = {}
	if scene=="alone":
		var gone = scene_line>=7
		goals["osric"] = Vector2(945,1900) if gone and scene_line>7 or scene_line>=8 else Vector2(880,1560)
		goals["lynx"] = Vector2(960,1822) if gone else Vector2(945,1584)
		if not cast.has("osric"):
			cast["osric"] = Vector2(930,1396)
			cast["lynx"] = Vector2(960,1410)
	elif not has("b_pass"):
		goals["pell"] = Vector2(1606,1500) if scene=="pell" else Vector2(1716,1560) if has("b_pell") else PELL
		goals["tortoise"] = Vector2(1664,1524) if has("b_pell") else Vector2(1650,1450)
	for who in goals:
		if not cast.has(who): cast[who] = goals[who]
		var before: Vector2 = cast[who]
		cast[who] = before.move_toward(goals[who],delta*(16.0 if who=="tortoise" else 330.0 if scene=="alone" else 150.0))
		cast[who+"_step"] = cast.get(who+"_step",0.0)+before.distance_to(cast[who])*.075 if before!=cast[who] else 0.0
	if scene!="alone":
		for who in ["osric","lynx"]: cast.erase(who)
	if has("b_pass"): cast.clear()

func pressed(index: int) -> bool:
	return hero_at.distance_to(PLATES[index])<PRESS or partnered() and stand==PLATES[index] and tova.distance_to(PLATES[index])<8.0

func ask(index: int) -> void:
	stand = PLATES[index]
	trail.clear()

func turn(index: int) -> void:
	turns[index] = 1-turns[index]

## Where the copper leads from here, and what is at the end of it.
func route() -> Dictionary:
	var path = [POST+Vector2(0,-4),Vector2(760,1116),TURNS[0]]
	if turns[0]==0: return {"path":path+[JARS[0]],"to":"jar0"}
	path.append(TURNS[1])
	if turns[1]==0: return {"path":path+[JARS[1]],"to":"jar1"}
	return {"path":path+[Vector2(1100,1160),Vector2(990,1160),Vector2(990,1196)],"to":"short"}

static func east_route() -> Dictionary:
	return {"path":[EAST_POST+Vector2(0,-4),Vector2(1545,1540),Vector2(1650,1540),Vector2(1650,1450)],"to":"east"}

func send_spark(where: Dictionary) -> bool:
	if spark_rest>0.0: return false
	spark_rest = SPARK_REST
	var long = 0.0
	for i in range(where.path.size()-1): long += where.path[i].distance_to(where.path[i+1])
	sparks.append({"path":where.path,"gone":0.0,"long":long,"to":where.to})
	return true

## Not while somebody is standing on what would move.
func can_call() -> bool:
	return at_vane() and not SPANS.any(func(span): return span.grow(8).has_point(hero_at))

func places() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var add = func(id,at,name,desc,verb,icon): list.append({"id":id,"type":"vault","at":at,"name":name,"desc":desc,"verb":verb,"icon":icon})
	add.call("exit",Vector2(930,2878),"Hall doors","Back out to the yard.","Leave","door")
	if has("b_in") and not has("b_plates"):
		for i in range(2):
			if stand!=PLATES[i]: add.call("ask%d" % i,PLATES[i],"Brass plate","It wants somebody standing on it.","Ask Tova","talk")
	if has("b_arch") and not has("b_trial"): add.call("construct",TRIAL+Vector2(0,54),"Trial Construct","This one is supposed to happen.","Fight","sword")
	if has("b_vane") and not has("b_seen") and can_call(): add.call("call",CALL_SPOT,"Call to Tova","Pigeon stops, and the other bridge comes." if spin else "Pigeon starts again.","Call","talk")
	if has("b_goat") and not has("b_ram"): add.call("ram",RAM+Vector2(40,58),"The goat","It is not a goat.","Fight","sword")
	if has("b_hum"):
		if not has("b_gate") or not has("b_short"):
			add.call("post",POST+Vector2(0,26),"Copper post","It feeds the lines in the floor.","Spark","jolt")
			for i in range(2): add.call("turn%d" % i,TURNS[i]+Vector2(0,26),"Brass switch","It points the copper another way.","Turn","turn")
	if not has("b_pass") and not has("b_pell"):
		if has("b_hum"): add.call("east_post",EAST_POST+Vector2(0,26),"Copper post","Its line runs to the gate.","Spark","jolt")
		if has("b_alone"): add.call("pell",Vector2(1650,1486),"Pell","He's on the other side of the gate.","Talk","talk")
	if has("b_pell") and not has("b_wound"): add.call("wound",WOUND+Vector2(0,54),"Wound Construct","Copper wire, wound tight. It was guarding the chest.","Fight","sword")
	elif has("b_wound") and not has("b_chest"): add.call("chest",CHEST_AT+Vector2(0,28),"Examiner's chest","The label says \"prizes\".","Open","pouch")
	if has("b_faced") and not has("b_proctor"): add.call("proctor",PROCTOR+Vector2(0,64),"The Proctor","It is waiting for four.","Fight","sword")
	if has("b_gate"): add.call("stair",STAIR+Vector2(0,30),"Chained stair","\"For the end of the year.\"","Look","lock")
	return list

# --- Light ---------------------------------------------------------------------------
var sky: Dictionary = {}

## Grey daylight comes straight down through the glass, strongest mid-room.
func fixed_light(p: Vector2) -> Color:
	if sky.has(p): return sky[p]
	var sum = Color(0,0,0)
	for room in HALL_ROOMS:
		if room.size.x<5: continue
		var box = Rect2(room.position*CELL,room.size*CELL)
		var q = (p-box.get_center())/(box.size*.72)
		var u = 1.0-q.length_squared()
		if u>0.0: sum += Color(.36,.40,.50)*u
	if fmod(p.x,60.0)==0.0 and fmod(p.y,60.0)==0.0: sky[p] = sum
	return sum

func _gather_lights(companion: Vector2, hero: Vector2) -> void:
	var beat = 1.0+.05*sin(clock*7.3)+.04*sin(clock*12.1)
	lights = [[companion,300.0*beat,Color(1.0,.66,.40)*.72],[hero,210.0,Color(.24,.26,.32)]]
	if not has("b_pass"): lights.append([PROCTOR-Vector2(0,60),330.0,Color(.95,.78,.46)*(.55 if has("b_gate") else .2)])
	if not has("b_awake") and has("b_ram"): lights.append([PIT,420.0,CHARGE*(.55+.25*sin(clock*17.0)*sin(clock*5.0))])
	if has("b_goat") or scene=="goat": lights.append([RAM-Vector2(0,40),250.0,CHARGE*(.18 if has("b_ram") else .5+.2*sin(clock*13.0))])
	for i in range(2):
		if jars[i]>0.0: lights.append([JARS[i],240.0,CHARGE*jars[i]*.9])
	for spark in sparks: lights.append([_along(spark.path,spark.gone),240.0,CHARGE])

static func _along(path: Array, gone: float) -> Vector2:
	for i in range(path.size()-1):
		var part = path[i].distance_to(path[i+1])
		if gone<=part: return path[i].lerp(path[i+1],gone/maxf(part,.01))
		gone -= part
	return path[-1]

# --- Drawing --------------------------------------------------------------------------
func _make_plan() -> void:
	super()
	# Nothing stands at the edge of a drop, so no wall is drawn there.
	for edge in plan.edges:
		if GAPS.any(func(gap): return gap.has_point(edge[0]-Vector2(0,CELL))): edge[3][0] = true

func _draw_stone(c: CanvasItem, view: Rect2) -> void:
	for gap in GAPS:
		if not view.grow(20).intersects(gap): continue
		_draw_gap(c,gap)
	super(c,view)

## Cut stone going down, and rain falling past it into the dark.
func _draw_gap(c: CanvasItem, gap: Rect2) -> void:
	var tone = light(gap.get_center())
	c.draw_rect(gap,Color(.025,.03,.045))
	var src: Rect2 = SCHOOL.wall
	for i in range(5):
		var at = Rect2(gap.position.x+i*60,gap.position.y,60,112)
		c.draw_texture_rect_region(ACADEMY,at,Rect2(src.position+Vector2(src.size.x/3.0*(i%3),0),Vector2(src.size.x/3.0,src.size.y)),tone*Color(.50,.52,.60))
	c.draw_polygon(PackedVector2Array([gap.position,gap.position+Vector2(gap.size.x,0),gap.position+Vector2(gap.size.x,122),gap.position+Vector2(0,122)]),PackedColorArray([Color(.02,.025,.04,.10),Color(.02,.025,.04,.10),Color(.02,.025,.04,1),Color(.02,.025,.04,1)]))
	for i in range(18):
		var u = fposmod(clock*1.5+i*.618,1.0)
		var at = gap.position+Vector2(fposmod(i*67.0,gap.size.x),u*gap.size.y)
		c.draw_line(at,at+Vector2(0,13.0*(1.0-u*.6)),Color(.70,.80,.95,.34*(1.0-u)),1.4,true)
	for i in range(6):
		var ring = fposmod(clock*.8+i*.29,1.0)
		c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.35),origin+gap.position+Vector2(fposmod(i*97.0+40,gap.size.x),gap.size.y-34+i%3*10)))
		c.draw_arc(Vector2.ZERO,3+13*ring,0,TAU,18,Color(.55,.68,.85,.26*(1.0-ring)),1.5,true)
	c.draw_set_transform(origin)

func _draw_murals(c: CanvasItem, view: Rect2) -> void:
	if view.grow(200).has_point(STAIR): QuestArt.piece(c,"stair",STAIR-Vector2(0,36),118.0,actor_light(STAIR))
	if view.grow(160).has_point(TUBE): QuestArt.piece(c,"tube",Vector2(TUBE.x,712),40.0,actor_light(TUBE))
	# Names of everyone who ever came first, and a clock with one hand.
	for p in [Vector2(640,2022),Vector2(1220,2022),Vector2(640,1362),Vector2(1220,1362)]:
		if view.grow(100).has_point(p):
			var tone = light(p+Vector2(0,30))*1.1
			c.draw_rect(Rect2(p-Vector2(44,66),Vector2(88,56)),Color(.10,.08,.07))
			c.draw_rect(Rect2(p-Vector2(41,63),Vector2(82,50)),Color(.33,.24,.17)*tone)
			for i in range(5): c.draw_line(p+Vector2(-33,-55+i*9),p+Vector2(-33+40+fposmod(p.x+i*23.0,26.0),-55+i*9),Color(.86,.70,.42)*tone,1.8,true)

func _line(c: CanvasItem, path: Array, hot: float) -> void:
	var points = PackedVector2Array(path)
	c.draw_polyline(points,Color(.05,.05,.07,.75),9.0,true)
	var tone = light(path[path.size()/2])
	c.draw_polyline(points,COPPER*Color(tone.r+.22,tone.g+.22,tone.b+.22),5.0,true)
	if hot>0.0: c.draw_polyline(points,Color(CHARGE,hot),3.0,true)

func _draw_under(c: CanvasItem, view: Rect2, t: float, glow: Texture2D) -> void:
	# Copper joints: every line in the building ends at the pit.
	for path in [[Vector2(930,2760),Vector2(930,2060)],[Vector2(930,2000),Vector2(930,1880)],[Vector2(930,1820),Vector2(930,1400)],[PLATES[0]+Vector2(40,0),Vector2(780,2270),Vector2(780,2080),Vector2(880,2060)],[PLATES[1]-Vector2(40,0),Vector2(1080,2270),Vector2(1080,2080),Vector2(980,2060)],[Vector2(930,640),Vector2(930,400)],[Vector2(240,700),Vector2(240,840),Vector2(700,840),Vector2(820,930)]]:
		_line(c,path,.35 if has("b_plates") and path[0] in [PLATES[0]+Vector2(40,0),PLATES[1]-Vector2(40,0)] else 0.0)
	if view.grow(300).has_point(PIT): _draw_circuit(c,t,glow)
	if view.grow(260).has_point(Vector2(1600,1560)): _line(c,east_route().path,.5 if has("b_pell") else 0.0)
	for i in range(2):
		var down: bool = pressed(i) or has("b_plates")
		var p: Vector2 = PLATES[i]
		if not view.grow(100).has_point(p): continue
		QuestArt.piece(c,"plate",p+Vector2(0,34+(5 if down else 0)),110.0,actor_light(p))
		if down: Woodland.glow(c,glow,p+Vector2(0,2),Vector2(190,110),Color(1.0,.84,.52,.30+.05*sin(t*4)))
	for i in range(2): _draw_span(c,i)
	if view.grow(200).has_point(PIT): _draw_pit(c,t,glow)
	for spark in sparks:
		var at = _along(spark.path,spark.gone)
		var tail = PackedVector2Array()
		for k in range(9): tail.append(_along(spark.path,maxf(0.0,spark.gone-k*16.0))+Vector2(sin(t*70.0+k*2.0),cos(t*61.0+k*3.0))*2.4)
		c.draw_polyline(tail,Color(CHARGE,.9),5.0,true)
		c.draw_polyline(tail,Color(1,1,1,.95),2.0,true)
		Woodland.glow(c,glow,at,Vector2(120,90),Color(CHARGE,.75))

func _draw_circuit(c: CanvasItem, t: float, glow: Texture2D) -> void:
	_line(c,[POST+Vector2(0,-4),Vector2(760,1116),TURNS[0]],0.0)
	_line(c,[TURNS[0],JARS[0]],jars[0]*.6)
	_line(c,[TURNS[0],TURNS[1]],0.0)
	_line(c,[TURNS[1],JARS[1]],jars[1]*.6)
	_line(c,[TURNS[1],Vector2(1100,1160),Vector2(990,1160),Vector2(990,1196)],.4 if has("b_short") else 0.0)
	_line(c,[JARS[0]+Vector2(20,-6),Vector2(850,770),Vector2(880,728)],jars[0]*.6)
	_line(c,[JARS[1]+Vector2(-20,-6),Vector2(1010,770),Vector2(980,728)],jars[1]*.6)
	if has("b_hum") and (not has("b_gate") or not has("b_short")):
		# Small arrows creep along the way the copper is set now.
		var way = route().path
		var long = 0.0
		for i in range(way.size()-1): long += way[i].distance_to(way[i+1])
		for k in range(int(long/70.0)):
			var at = _along(way,fposmod(t*52.0,70.0)+k*70.0)
			c.draw_circle(at,2.6,Color(CHARGE,.75))
		Woodland.glow(c,glow,way[-1],Vector2(90,64),Color(CHARGE,.28+.10*sin(t*4)))

func _draw_pit(c: CanvasItem, t: float, glow: Texture2D) -> void:
	QuestArt.piece(c,"pit",PIT+Vector2(0,18),236.0,actor_light(PIT))
	if has("b_awake"): return
	var strong = 1.0 if has("b_seen") else .35
	for i in range(7):
		var a = i*TAU/7.0+t*.3
		var from = PIT-Vector2(0,34)+Vector2(cos(a)*88,sin(a)*26)
		_arc(c,from,PIT-Vector2(0,34),t*9.0+i*3.0,strong*(.35+.45*maxf(0.0,sin(t*11.0+i*2.1))))
	Woodland.glow(c,glow,PIT-Vector2(0,30),Vector2(330,170),Color(CHARGE,.38*strong))

## A short crooked thread of lightning between two points.
static func _arc(c: CanvasItem, from: Vector2, to: Vector2, seed_value: float, alpha: float, jag: float = 9.0) -> void:
	if alpha<=.02: return
	var points = PackedVector2Array([from])
	var side = (to-from).normalized().orthogonal()
	for i in range(1,6): points.append(from.lerp(to,i/6.0)+side*sin(floorf(seed_value)*12.9+i*4.7)*jag)
	points.append(to)
	c.draw_polyline(points,Color(CHARGE,alpha*.6),4.0,true)
	c.draw_polyline(points,Color(1,1,1,alpha),1.6,true)

func _draw_span(c: CanvasItem, index: int) -> void:
	var out = smoothstep(0.0,1.0,spans[index])
	if out<=.02: return
	var span: Rect2 = SPANS[index]
	# It runs out from the south side, plank by plank.
	var tall = (span.size.y+8)*out
	var top = span.end.y+2-tall
	c.draw_rect(Rect2(span.position.x+4,top+10,span.size.x-8,tall+6),Color(0,0,0,.45))
	var rows = ceili(tall/24.0)
	for i in range(rows):
		var y = top+i*24.0
		var high = minf(24.0,span.end.y+2-y)
		var tone = light(Vector2(span.get_center().x,y))*1.15
		c.draw_rect(Rect2(span.position.x,y,span.size.x,high),Color(.12,.09,.08))
		c.draw_rect(Rect2(span.position.x+2,y+1,span.size.x-4,high-3),[Color(.46,.34,.24),Color(.42,.30,.21),Color(.50,.37,.26)][(i+index)%3]*tone)
		c.draw_line(Vector2(span.position.x+6,y+4),Vector2(span.end.x-6,y+4),Color(.66,.50,.35,.6)*tone,1.4,true)
	for x in [span.position.x-3,span.end.x+3]:
		var rail = light(Vector2(x,top+20))+Color(.2,.2,.2)
		c.draw_line(Vector2(x,top),Vector2(x,span.end.y+2),Color(.08,.06,.06),11.0,true)
		c.draw_line(Vector2(x,top),Vector2(x,span.end.y+2),COPPER*rail,7.0,true)

func shadow_size(item: Dictionary) -> float:
	return {"hero":50.0,"companion":34.0,"tova":50.0,"student":50.0,"lynx":70.0,"tortoise":54.0,"bench":110.0,"column":74.0,"construct":130.0,"ram":170.0,"wound":130.0,"proctor":120.0,"post":38.0,"jar":50.0,"chest":82.0,"turn":36.0,"arch_leg":44.0,"glass":1.0}.get(item.kind,0.0)

func _layers(hero: Vector2, actors: Dictionary) -> Array:
	var list = []
	for p in _benches(): list.append({"kind":"bench","at":p})
	for p in _columns(): list.append({"kind":"column","at":p})
	list.append({"kind":"arch","at":ARCH})
	for id in GATES:
		if gates[id]<.98: list.append({"kind":"gate","at":GATES[id],"id":id})
	list.append({"kind":"vane","at":VANE})
	for i in range(2):
		list.append({"kind":"turn","at":TURNS[i],"i":i})
		list.append({"kind":"jar","at":JARS[i],"i":i})
	for p in [POST,EAST_POST]: list.append({"kind":"post","at":p})
	list.append({"kind":"ram","at":RAM})
	list.append({"kind":"chest","at":CHEST_AT})
	list.append({"kind":"seat","at":SEAT})
	if not has("b_trial"): list.append({"kind":"construct","at":TRIAL})
	if not has("b_wound"): list.append({"kind":"wound","at":WOUND})
	list.append({"kind":"proctor","at":PROCTOR+(Vector2(-210,-20) if has("b_pass") or scene=="pass" and scene_line>=5 else Vector2.ZERO)})
	for p in [Vector2(1010,1190),Vector2(700,1720),Vector2(160,760)]: list.append({"kind":"glass","at":p})
	for who in ["osric","pell"]:
		if cast.has(who): list.append({"kind":"student","at":cast[who],"who":who})
	for who in ["lynx","tortoise"]:
		if cast.has(who): list.append({"kind":who,"at":cast[who]})
	if partnered():
		list.append({"kind":"tova","at":tova})
		list.append({"kind":"kestrel","at":VANE+Vector2(0,4) if turning>.02 else tova+Vector2(0,1)})
	list.append({"kind":"hero","at":hero})
	if not (scene=="humming" and scene_line<1): list.append({"kind":"companion","at":actors.companion})
	list.sort_custom(func(a,b): return a.at.y<b.at.y)
	return list

func _draw_item(c: CanvasItem, item: Dictionary, actors: Dictionary, t: float, glow: Texture2D) -> void:
	var p: Vector2 = item.at
	var tone = actor_light(p)
	var parent = Transform2D(0.0,origin)
	match item.kind:
		"bench": QuestArt.piece(c,"bench",p+Vector2(0,4),108.0,tone)
		"column":
			# Slate, with copper running up it.
			for box in [[Rect2(p.x-25,p.y-150,50,152),Color(.07,.07,.09)],[Rect2(p.x-22,p.y-147,44,146),Color(.36,.40,.47)],[Rect2(p.x-22,p.y-147,14,146),Color(.47,.52,.60)],[Rect2(p.x-28,p.y-12,56,14),Color(.30,.33,.40)],[Rect2(p.x-28,p.y-156,56,13),Color(.44,.48,.56)]]: c.draw_rect(box[0],box[1]*tone)
			c.draw_line(p+Vector2(5,-142),p+Vector2(5,-12),COPPER*tone*1.2,4.0,true)
		"arch":
			QuestArt.piece(c,"arch",p+Vector2(0,2),262.0,tone)
			if scene=="arch" and scene_line in [0,3]: Woodland.glow(c,glow,p-Vector2(0,178),Vector2.ONE*(150+40*sin(t*9)),Color(1,.86,.52,.55))
		"gate": _draw_gate(c,item.id,p,tone)
		"vane": _draw_vane(c,p,tone,t)
		"turn":
			c.draw_circle(p,19,Color(.06,.06,.08))
			c.draw_circle(p,16.5,Color(.72,.56,.30)*tone)
			c.draw_circle(p-Vector2(1,2),12.5,Color(.50,.36,.20)*tone)
			var a = lerpf(-PI*.5,[0.0,PI*.5][item.i],turn_show[item.i])
			c.draw_line(p-Vector2.from_angle(a)*11,p+Vector2.from_angle(a)*15,Color(.10,.08,.08),9.0,true)
			c.draw_line(p-Vector2.from_angle(a)*10,p+Vector2.from_angle(a)*14,Color(1.0,.84,.50)*tone,5.5,true)
			c.draw_circle(p+Vector2.from_angle(a)*14,4.5,Color(CHARGE,.95) if has("b_hum") else Color(.9,.8,.6)*tone)
		"jar":
			QuestArt.piece(c,"jar",p+Vector2(0,3),60.0,tone)
			var full: float = jars[item.i]
			if full>0.0:
				Woodland.glow(c,glow,p-Vector2(0,34),Vector2(170,170),Color(CHARGE,.75*full))
				for k in range(3): _arc(c,p+Vector2(0,-62),p+Vector2((k-1)*14,-16),t*14.0+k*5.0,full)
				if not has("b_gate"):
					c.draw_arc(p-Vector2(0,104),13,0,TAU,30,Color(.03,.05,.08,.8),7,true)
					c.draw_arc(p-Vector2(0,104),13,-PI*.5,-PI*.5+TAU*full,30,CHARGE,4,true)
		"post":
			QuestArt.piece(c,"post",p+Vector2(0,3),46.0,tone)
			if has("b_hum"): Woodland.glow(c,glow,p-Vector2(0,70),Vector2.ONE*(74+8*sin(t*5)),Color(CHARGE,.6 if spark_rest<=0.0 else .2))
		"glass": QuestArt.piece(c,"glass",p,92.0,tone)
		"seat":
			for box in [[Rect2(p.x-64,p.y-118,128,120),Color(.07,.06,.06)],[Rect2(p.x-60,p.y-114,120,112),Color(.36,.25,.18)],[Rect2(p.x-50,p.y-104,100,60),Color(.28,.19,.14)],[Rect2(p.x-70,p.y-44,140,46),Color(.42,.30,.21)]]: c.draw_rect(box[0],box[1]*tone)
			c.draw_rect(Rect2(p.x-58,p.y-36,116,5),Color(.80,.60,.34)*tone)
			if has("b_proctor"): c.draw_rect(Rect2(p.x+26,p.y-28,28,20),Color(.95,.92,.82)*tone)
		"chest": part(c,"chest",p,74.0,tone*(Color(.72,.72,.76) if has("b_chest") else Color(.94,.96,1.05)))
		"construct":
			var up = has("b_arch") or scene=="arch" and scene_line>=7
			var eye = Rig.beast(c,"construct",p,.42,-1,Rig.beast_idle(t) if up else Rig.beast_pose(),t if up else 0.0,tone*(Color.WHITE if up else Color(.72,.74,.80)),parent)
			c.draw_set_transform(origin)
			if up: Woodland.glow(c,glow,eye,Vector2.ONE*70.0,Color(1.0,.80,.42,.7+.2*sin(t*5)))
		"wound":
			var up = has("b_pell")
			var eye = Rig.beast(c,"wound",p,.44,-1,Rig.beast_idle(t) if up else Rig.beast_pose(),t if up else 0.0,tone*(Color.WHITE if up else Color(.74,.76,.84)),parent)
			c.draw_set_transform(origin)
			if up:
				Woodland.glow(c,glow,eye,Vector2.ONE*64.0,Color(CHARGE,.8))
				_arc(c,p+Vector2(-40,-60),p+Vector2(40,-70),t*8.0,.5+.4*sin(t*9))
		"ram": _draw_ram(c,p,tone,t,glow,parent)
		"proctor": _draw_proctor(c,p,tone,t,glow,parent)
		"student":
			QuestArt.student(c,item.who,p,.345,t,tone,cast.get(item.who+"_step",0.0),parent)
			c.draw_set_transform(origin)
		"lynx": QuestArt.piece(c,"lynx",p+Vector2(0,3-absf(sin(cast.get("lynx_step",0.0)))*4.0),62.0,tone)
		"tortoise":
			if gates.east<.9: c.draw_rect(Rect2(p.x-22,p.y-34,44,6),Color(0,0,0,.35))
			QuestArt.piece(c,"tortoise",p+Vector2(0,4),58.0,tone)
		"tova":
			QuestArt.student(c,"tova",p,.345,t,tone,tova_stride,parent)
			c.draw_set_transform(origin)
		"kestrel": _draw_pigeon(c,tone,t,parent)
		_: super(c,item,actors,t,glow)

func _draw_pigeon(c: CanvasItem, tone: Color, t: float, parent: Transform2D) -> void:
	if turning>.02:
		var a = spun*.55
		Rig.kestrel(c,VANE+Vector2(cos(a)*56,-96+sin(a)*17),.30,-1.0 if sin(a)>0 else 1.0,Rig.wingbeat(t,15.0),0.0,0.0,tone,parent)
	elif tova_stride!=0.0 or stand!=Vector2.INF and not at_vane():
		Rig.kestrel(c,tova+Vector2(-22,-106+4*sin(t*3)),.27,1.0 if hero_at.x>=tova.x else -1.0,Rig.wingbeat(t),0.0,-.1,tone,parent)
	else: Rig.kestrel(c,tova+Vector2(21,-61+sin(t*1.9)*.6),.25,1.0 if hero_at.x>=tova.x else -1.0,0.0,1.0,0.0,tone,parent)
	c.draw_set_transform(origin)

func _draw_vane(c: CanvasItem, p: Vector2, tone: Color, _t: float) -> void:
	# A pier of stone rises out of the drop to hold it.
	c.draw_rect(Rect2(p.x-34,p.y-6,68,98),Color(.05,.05,.07))
	c.draw_rect(Rect2(p.x-31,p.y-4,62,92),Color(.34,.37,.44)*tone)
	c.draw_polygon(PackedVector2Array([p+Vector2(-34,20),p+Vector2(34,20),p+Vector2(34,92),p+Vector2(-34,92)]),PackedColorArray([Color(.02,.025,.04,0),Color(.02,.025,.04,0),Color(.02,.025,.04,1),Color(.02,.025,.04,1)]))
	QuestArt.piece(c,"vane",p+Vector2(0,2),92.0,tone)
	var hub = p+Vector2(0,-72)
	for i in range(4):
		# Four cups going round on a flat circle, so they swing wide and narrow.
		var a = spun+i*PI*.5
		var tip = hub+Vector2(cos(a)*40,sin(a)*9)
		c.draw_line(hub,tip,Color(.08,.06,.06),6.0,true)
		c.draw_line(hub,tip,COPPER*tone*1.1,3.5,true)
		c.draw_circle(tip,8.5,Color(.08,.06,.06))
		c.draw_circle(tip,6.5,Color(.84,.64,.36)*tone*(1.0+.15*sin(a)))
	c.draw_circle(hub,5,Color(.94,.76,.44)*tone)

func _draw_gate(c: CanvasItem, id: String, p: Vector2, tone: Color) -> void:
	var up = smoothstep(0.0,1.0,gates[id])
	if id=="side":
		# Edge-on: a tall thin comb of bars across the passage.
		for i in range(7):
			var foot = Vector2(p.x,792+i*18)
			c.draw_line(foot-Vector2(0,4),foot-Vector2(0,112*(1.0-up)+4),Color(.08,.06,.05),9.0,true)
			c.draw_line(foot-Vector2(0,4),foot-Vector2(0,112*(1.0-up)+4),COPPER*tone*1.1,5.5,true)
		return
	var src: Rect2 = SCHOOL.gate
	var wide = 186.0
	var tall = src.size.y*wide/src.size.x
	# It lifts into the wall: the top goes first.
	var keep = 1.0-up
	c.draw_texture_rect_region(ACADEMY,Rect2(p-Vector2(wide*.5,tall),Vector2(wide,tall*keep)),Rect2(src.position+Vector2(0,src.size.y*up),Vector2(src.size.x,src.size.y*keep)),tone)

func _draw_ram(c: CanvasItem, p: Vector2, tone: Color, t: float, glow: Texture2D, parent: Transform2D) -> void:
	# Straw, and most of a coat.
	for i in range(34):
		var q = p+Vector2(sin(i*3.7)*(60+i%5*14),8+cos(i*2.3)*13)
		c.draw_line(q,q+Vector2.from_angle(i*1.9)*Vector2(20,7),Color([Color("#c9a65a"),Color("#a98542"),Color("#dcbf78")][i%3])*tone,2.2,true)
	Art.poly(c,[p+Vector2(-108,10),p+Vector2(-76,-6),p+Vector2(-62,10),p+Vector2(-86,20)],Color("#54617a")*tone)
	var awake = (has("b_goat") or scene=="goat" and scene_line>=2) and not has("b_ram")
	var pose = Rig.beast_idle(t) if awake else Rig.beast_pose()
	if not awake:
		pose.crouch = 40.0+2.5*sin(t*1.2)
		pose.head = .34
		pose.squash = .84
	elif scene=="goat": pose.head = -.12
	var eye = Rig.beast(c,"ram",p,.56,1,pose,t if awake else t*.3,tone,parent)
	c.draw_set_transform(origin)
	if awake:
		Woodland.glow(c,glow,eye,Vector2.ONE*56.0,Color(CHARGE,.85))
		for i in range(4): _arc(c,p+Vector2(30+i*14,-86-i%2*12),p+Vector2(62+i*10,-62+i*4),t*12.0+i*7.0,.3+.6*maxf(0.0,sin(t*8.0+i*1.7)),6.0)
	elif not has("b_ram"): Woodland.glow(c,glow,eye,Vector2.ONE*36.0,Color(CHARGE,.25))
	else:
		for i in range(3):
			var u = fposmod(t*.28+i/3.0,1.0)
			Art.centered(c,eye+Vector2(14+u*22,-16-u*46),"z",13+int(u*8),Color(.88,.90,1.0,sin(u*PI)*.8))
	if scene=="seen" and scene_line<3: _core(c,p+Vector2(118,44),t,glow)

## The strong Lightning core.
func _core(c: CanvasItem, p: Vector2, t: float, glow: Texture2D) -> void:
	Woodland.glow(c,glow,p,Vector2(150,120),Color(CHARGE,.6+.1*sin(t*9)))
	Art.poly(c,[p+Vector2(0,-18),p+Vector2(13,-3),p+Vector2(0,15),p+Vector2(-13,-3)],Color("#6a54b0"))
	Art.poly(c,[p+Vector2(0,-18),p+Vector2(13,-3),p,p+Vector2(-13,-3)],Color("#e6dfff"))
	_arc(c,p+Vector2(-20,4),p+Vector2(20,-6),t*15.0,.8,7.0)

func _draw_proctor(c: CanvasItem, p: Vector2, tone: Color, t: float, glow: Texture2D, parent: Transform2D) -> void:
	var done = has("b_proctor")
	var waking: bool = has("b_faced") or scene=="count"
	var pose = Rig.proctor_pose(t if waking or done else 0.0)
	if scene=="count":
		# One lift of the rod for every number.
		if scene_line in [3,4,5,7]: pose.rod = .34+1.1*absf(sin(t*2.0))
		pose.head = .10*sin(t*7.0) if scene_line in [3,4,5,7] else .02
	if scene=="pass" and scene_line==2: pose.head = .22
	var shown = Rig.proctor(c,p+Vector2(0,4),.46,1.0 if hero_at.x>=p.x-20 else -1.0,pose,tone*(Color.WHITE if waking or done else Color(.82,.84,.88)),parent)
	c.draw_set_transform(origin)
	if waking or done: Woodland.glow(c,glow,shown.eye,Vector2(96,60),Color(1.0,.80,.42,.35+.10*sin(t*3)))

## Rain on the roof, seen from underneath, and daylight slanting through it.
func _draw_over(c: CanvasItem, view: Rect2, t: float, glow: Texture2D) -> void:
	for spot in [Vector2(780,2300),Vector2(1120,2240),Vector2(760,1640),Vector2(1150,1600),Vector2(930,2780),Vector2(1060,980),Vector2(760,300),Vector2(1120,330),Vector2(260,720),Vector2(210,1620),Vector2(1650,1620)]:
		if not view.grow(220).has_point(spot): continue
		var a = .075+.02*sin(t*.6+spot.x)+.20*flash
		var none = Color(.78,.86,1.0,0)
		var full = Color(.78,.86,1.0,a)
		for side in [-1.0,1.0]:
			c.draw_polygon(PackedVector2Array([spot+Vector2(70,-320),spot+Vector2(70+side*40,-320),spot+Vector2(side*74,20),spot+Vector2(0,20)]),PackedColorArray([none,none,none,full]))
		Woodland.glow(c,glow,spot,Vector2(210,84),Color(.78,.86,1.0,a*1.3))
		for i in range(3):
			# Drops that found a way in.
			var u = fposmod(t*1.1+i*.37+spot.x*.013,1.0)
			var q = spot+Vector2(-34+i*33,-250+270*u*u)
			if u<.94: c.draw_line(q,q-Vector2(0,12),Color(.86,.93,1.0,.55),1.6,true)
			else:
				c.draw_arc(spot+Vector2(-34+i*33,20),(u-.94)*130,0,TAU,14,Color(.86,.93,1.0,.5*(1.0-(u-.94)/.06)),1.3,true)
	if flash>0.0: c.draw_rect(view.grow(20),Color(.80,.84,1.0,.13*flash))

# --- The hall as a backdrop for fights ---------------------------------------------------
static func hall_arena(c: CanvasItem, bounds: Rect2, t: float, glow: Texture2D, high: bool = false) -> void:
	c.draw_rect(bounds,Color("#10141d"))
	var beat = fposmod(t,7.3)
	var spark = maxf(0.0,1.0-beat*3.2)+.6*maxf(0.0,1.0-absf(beat-.34)*6.0)
	# The sky through the glass, with cloud moving over it.
	var top = bounds.position.y
	c.draw_polygon(PackedVector2Array([bounds.position,Vector2(bounds.end.x,top),Vector2(bounds.end.x,300),Vector2(bounds.position.x,300)]),PackedColorArray([Color("#2a3346").lerp(Color("#c8d2f4"),spark*.6),Color("#2a3346").lerp(Color("#c8d2f4"),spark*.6),Color("#59647c").lerp(Color("#e8edff"),spark*.5),Color("#59647c").lerp(Color("#e8edff"),spark*.5)]))
	for i in range(9):
		var x = bounds.position.x+fposmod(i*211.0+t*(7.0+i%3*3.0),bounds.size.x+500.0)-250.0
		Woodland.glow(c,glow,Vector2(x,top+60+i%4*44),Vector2(560,190),Color(.13,.16,.23,.55))
	for i in range(70):
		var u = fposmod(t*1.9+i*.618,1.0)
		var at = Vector2(bounds.position.x+fposmod(i*97.0,bounds.size.x),top+u*300.0)
		c.draw_line(at,at+Vector2(-4,20),Color(.82,.89,1.0,.30),1.3,true)
	# Ribs of the roof, and the panes between them.
	for x in range(floori(bounds.position.x/150.0),ceili(bounds.end.x/150.0)+1):
		c.draw_line(Vector2(x*150.0,top-10),Vector2(640+(x*150.0-640)*.86,212),Color(.09,.11,.15),9.0,true)
		c.draw_line(Vector2(x*150.0+2,top-10),Vector2(642+(x*150.0-640)*.86,212),Color(.40,.45,.54,.5),2.0,true)
	for y in [top+70.0,top+140.0]: c.draw_line(Vector2(bounds.position.x,y),Vector2(bounds.end.x,y),Color(.10,.12,.16,.85),5.0,true)
	var wall: Rect2 = SCHOOL.wall
	var window: Rect2 = SCHOOL.window
	var size = Vector2(345,230)
	var cool = Color(.66,.70,.80)*(1.0+.55*spark)
	cool.a = 1.0
	var left = bounds.position.x-fposmod(bounds.position.x-20.0,size.x)
	for i in range(ceili(bounds.size.x/size.x)+2):
		c.draw_texture_rect_region(ACADEMY,Rect2(Vector2(left+i*size.x,440-size.y),size+Vector2(1,0)),window if posmod(i,2)==1 else wall,cool)
	c.draw_rect(Rect2(bounds.position.x,204,bounds.size.x,12),Color(.10,.11,.14))
	c.draw_rect(Rect2(bounds.position.x,207,bounds.size.x,4),COPPER*Color(.85,.85,.9))
	var stone: Rect2 = SCHOOL.floor
	for row in range(6):
		var y = 438.0+[0,30,70,122,190,276][row]
		var tall = [30,40,52,68,86,122][row]
		var wide = 250.0+row*52.0
		var start = 640.0-wide*8.0-row*47.0
		for i in range(18):
			var tile = Rect2(start+i*wide,y,wide+1,tall+1)
			if tile.intersects(bounds.grow(60)): c.draw_texture_rect_region(ACADEMY,tile,Rect2(stone.position+Vector2(0,stone.size.y/3*(row%3)),Vector2(stone.size.x,stone.size.y/3)),Color(.70,.73,.82)*(.74+.06*row)*Color(1+.3*spark,1+.3*spark,1+.3*spark,1))
	c.draw_rect(Rect2(bounds.position.x-30,430,bounds.size.x+60,16),Color(0,0,0,.42))
	# Copper in the floor, running to both ends of the room.
	for y in [474.0,604.0]:
		c.draw_line(Vector2(bounds.position.x,y),Vector2(bounds.end.x,y),Color(.05,.05,.07,.7),7.0 if y<500 else 11.0,true)
		c.draw_line(Vector2(bounds.position.x,y),Vector2(bounds.end.x,y),COPPER*Color(.80,.80,.86),3.5 if y<500 else 6.0,true)
	for x in [120.0,1160.0]:
		for box in [[Rect2(x-38,150,76,300),Color(.07,.07,.09)],[Rect2(x-34,150,68,296),Color(.34,.38,.45)],[Rect2(x-34,150,20,296),Color(.44,.49,.57)],[Rect2(x-44,432,88,20),Color(.28,.31,.38)]]: c.draw_rect(box[0],box[1]*Color(1+.4*spark,1+.4*spark,1+.4*spark,1))
		c.draw_line(Vector2(x+8,156),Vector2(x+8,434),COPPER*Color(.95,.95,1.0),5.0,true)
	if high:
		QuestArt.piece(c,"gate",Vector2(640,446),230.0,Color(.60,.62,.70))
		for x in [330.0,950.0]: QuestArt.piece(c,"stair" if x>640 else "arch",Vector2(x,452),[200.0,170.0][int(x>640)],Color(.60,.64,.74))
		for x in [-70.0,1350.0]: QuestArt.piece(c,"bench",Vector2(x,470),150.0,Color(.64,.66,.74))
	else:
		for spot in [[330.0,"jar",74.0],[520.0,"bench",140.0],[950.0,"bench",140.0],[-60.0,"bench",150.0],[1330.0,"jar",74.0]]: QuestArt.piece(c,spot[1],Vector2(spot[0],462),spot[2],Color(.66,.69,.78))
	for x in [250.0,1010.0]:
		for side in [-1.0,1.0]:
			var a = .10+.25*spark
			c.draw_polygon(PackedVector2Array([Vector2(x+110,top),Vector2(x+110+side*70,top),Vector2(x+side*130,600),Vector2(x,600)]),PackedColorArray([Color(.80,.87,1.0,a),Color(.80,.87,1.0,0),Color(.80,.87,1.0,0),Color(.80,.87,1.0,a*.5)]))
