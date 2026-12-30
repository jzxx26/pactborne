extends "res://scripts/vault.gd"
## The Rooted Cave beside the Root Stone. Nobody built it, so its walls are a
## smooth field cut into rock instead of rooms on a grid. Small Vesper can be
## steered through cracks the player cannot enter, while tipping slabs stay
## lifted only as long as somebody stands on their other end.
const CAVE = preload("res://assets/woodland/cave.webp")
const BITS = preload("res://scripts/cave_atlas.gd").PARTS
const PEOPLE = preload("res://assets/woodland/people.webp")
const WIDE = 34
const HIGH = 49
const FACE = 100.0
# Open ground: [centre, radii] for chambers, [from, to, half width] for ways.
const CHAMBERS = [[Vector2(1020,2330),Vector2(365,215)],[Vector2(1020,1690),Vector2(405,240)],[Vector2(330,1555),Vector2(255,225)],
	[Vector2(1705,1560),Vector2(195,165)],[Vector2(1020,1130),Vector2(435,192)],[Vector2(1650,1130),Vector2(160,140)],[Vector2(1020,555),Vector2(425,232)],[Vector2(1665,440),Vector2(125,95)]]
const WAYS = [[Vector2(1020,2480),Vector2(1020,3000),92.0],[Vector2(1020,2150),Vector2(1020,1900),78.0],[Vector2(690,1690),Vector2(480,1660),80.0],
	[Vector2(1380,1640),Vector2(1580,1605),78.0],[Vector2(1020,1480),Vector2(1020,1290),78.0],[Vector2(1410,1130),Vector2(1540,1130),66.0],[Vector2(1020,960),Vector2(1020,760),82.0],[Vector2(1400,460),Vector2(1600,445),62.0]]
# Where only a small snake fits.
const TUNNELS = [
	[[Vector2(1360,2330),Vector2(1480,2312),Vector2(1580,2268)],17.0],
	[[Vector2(1345,1800),Vector2(1470,1772),Vector2(1535,1712),Vector2(1545,1660)],17.0],
	[[Vector2(630,1150),Vector2(470,1150),Vector2(392,1070),Vector2(392,965)],18.0],
	[[Vector2(392,950),Vector2(560,962),Vector2(700,1010)],20.0],
	[[Vector2(1330,1025),Vector2(1330,872),Vector2(1240,864),Vector2(1110,862)],17.0]]
const NOOKS = [[Vector2(1580,2262),38.0],[Vector2(392,955),58.0],[Vector2(1236,864),34.0]]
const START_CAVE = Vector2(1020,2545)
const COLUMN = Vector2(1020,1705)
const ROOTBOUND = Vector2(1020,2150)
const SLAB = Vector2(1020,2046)
const STONEBACK = Vector2(515,1690)
const HOLLOW_BASIN = Vector2(300,1470)
const STRANGER_AT = Vector2(402,1486)
const NOOK_SLAB = Vector2(1482,1700)
const NOOK_WEDGE = Vector2(1542,1668)
const COIL = Vector2(1655,1605)
const EARTH_CHEST = Vector2(1790,1525)
const SHINY = Vector2(1582,2262)
const LOOSE = Vector2(392,936)
const ROLL = [Vector2(392,936),Vector2(560,962),Vector2(690,1004),Vector2(770,1022)]
const EAST_SLAB = Vector2(1488,1178)
const DROP_GATE = Vector2(1020,902)
const GATE_WEDGE = Vector2(1112,866)
const WARDEN_AT = Vector2(1020,500)
const ROCKFALL = Vector2(1440,540)
const LAMP_FELL = Vector2(1368,560)
# Slabs to stand on, and the lips their other ends lift: [plate, lip].
const TIPPING = [[Vector2(790,1235),Vector2(548,1170)],[Vector2(1600,1192),Vector2(1292,888)],[Vector2(1712,1078),Vector2(1178,884)]]
const HELD_PLATE = Vector2(770,1022)
const PRESS = 46.0
# The way out carries on past here, but only daylight does.
const MOUTH_Y = 2680.0
# Where the roof lets the day in: [spot, reach].
const DAY = [[Vector2(1020,2700),620.0],[Vector2(850,2330),300.0],[Vector2(1190,2270),290.0],[Vector2(790,1610),270.0],[Vector2(1240,1760),250.0],[Vector2(230,1560),250.0],
	[Vector2(1735,1530),230.0],[Vector2(860,1110),270.0],[Vector2(1210,1150),260.0],[Vector2(1665,1110),240.0],[Vector2(740,560),290.0],[Vector2(1300,640),270.0],[Vector2(1020,1250),190.0]]
const DAYLIGHT = Color(.80,.84,.74)
var hero_at: Vector2 = START_CAVE
var steer: bool = false
var snake: Vector2 = START_CAVE
# Vesper waits inside a crack while the player walks.
var away: bool = false
var lifts: Array[float] = [0.0,0.0,0.0]
var slab_down: float = 0.0
var nook_down: float = 0.0
var east_up: float = 0.0
var gate_down: float = 0.0
var rolled: float = 0.0
# The conversation on screen, so the people in it can be placed.
var scene: String = ""
var scene_line: int = 0
var swell: float = 0.0
var tremble: float = 0.0

func grid() -> Vector2i: return Vector2i(WIDE,HIGH)
func entry() -> Vector2: return START_CAVE
func title() -> String: return "THE ROOTED CAVE"
func steps_at() -> Vector2: return Vector2(1020,2640)
func dark() -> Color: return Color(.135,.125,.118)
func surface(_p: Vector2) -> String: return "grass"

func refresh() -> void:
	slab_down = 1.0 if has("e_slab") else 0.0
	nook_down = 1.0 if has("e_nook") else 0.0
	east_up = 1.0 if has("e_stone") else 0.0
	gate_down = 1.0 if has("e_wedge") else 0.0
	rolled = 1.0 if has("e_stone") else 0.0

# --- The shape of the place ----------------------------------------------------
## Below zero is open ground. Distances are close to real ones near the edge.
static func field(p: Vector2) -> float:
	var best = 1e9
	for room in CHAMBERS:
		var q = (p-room[0])/room[1]
		best = minf(best,(q.length()-1.0)*minf(room[1].x,room[1].y))
	for way in WAYS: best = minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,way[0],way[1]))-way[2])
	return best+8.0*sin(p.x*.023+p.y*.011)+6.0*sin(p.y*.041-p.x*.017)

func floor_at(p: Vector2) -> bool:
	return p.y<MOUTH_Y and field(p)<0.0

static func tunnel_at(p: Vector2, extra: float = 0.0) -> bool:
	for nook in NOOKS:
		if p.distance_to(nook[0])<nook[1]+extra: return true
	for tunnel in TUNNELS:
		for i in range(tunnel[0].size()-1):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,tunnel[0][i],tunnel[0][i+1]))<tunnel[1]+extra: return true
	return false

## Everything that stops the player and Vesper alike.
func _shared() -> Array[Rect2]:
	var list: Array[Rect2] = [Rect2(COLUMN-Vector2(78,46),Vector2(156,58)),Rect2(HOLLOW_BASIN-Vector2(92,56),Vector2(184,62)),Rect2(EARTH_CHEST-Vector2(36,34),Vector2(72,38)),
		Rect2(WARDEN_AT-Vector2(150,66),Vector2(300,72)),Rect2(1392,370,96,176)]
	if not has("e_root"): list.append(Rect2(925,2108,190,46))
	if slab_down<.9: list.append(Rect2(925,2006,190,34))
	if not has("e_stoneback"): list.append(Rect2(500,1380,46,420))
	if nook_down<.9: list.append(Rect2(1462,1510,38,220))
	if not has("e_coil"): list.append(Rect2(1625,1420,52,300))
	if east_up<.9: list.append(Rect2(1468,1050,38,160))
	if gate_down<.9: list.append(Rect2(925,856,190,40))
	return list

func blockers() -> Array[Rect2]: return _shared()

func open_at(p: Vector2, solid: Array[Rect2]) -> bool:
	for corner in [Vector2(-14,-6),Vector2(14,-6),Vector2(-14,8),Vector2(14,8)]:
		if p.y+corner.y>=MOUTH_Y or field(p+corner)>=0.0: return false
	for block in solid:
		if block.grow(11).has_point(p): return false
	return true

## Rock has no straight edges, so walking into it slides along it.
func advance_walk(from: Vector2, axis: Vector2, delta: float) -> Vector2:
	var p = super(from,axis,delta)
	if axis.length()<.3 or p.distance_to(from)>axis.length()*282.0*delta*.35: return p
	for turn in [.7,-.7]:
		var side = super(from,axis.rotated(turn)*.7,delta)
		if side.distance_to(from)>p.distance_to(from) and (side-from).dot(axis)>0.0: p = side
	return p

func lip(index: int) -> Rect2:
	return Rect2(TIPPING[index][1]-Vector2(22,48),Vector2(44,60))

func snake_open(p: Vector2, solid: Array[Rect2]) -> bool:
	if p.y>=MOUTH_Y or field(p)>=-6.0 and not tunnel_at(p,-5.0): return false
	for block in solid:
		if block.grow(5).has_point(p): return false
	for i in range(TIPPING.size()):
		if lifts[i]<.7 and lip(i).has_point(p): return false
	if rolled<=0.0 and Rect2(LOOSE+Vector2(20,-34),Vector2(40,70)).has_point(p): return false
	return true

## Low and quick, sliding along whatever it touches.
func advance_snake(axis: Vector2, delta: float) -> void:
	var left = clampf(delta,0.0,.15)
	var solid = _shared()
	while left>.00001:
		var dt = minf(left,1.0/60.0)
		var want = axis*250.0*dt
		var before = snake
		for i in range(2):
			var next = snake
			next[i] += want[i]
			if snake_open(next,solid): snake = next
		if snake.distance_to(before)<want.length()*.4 and want.length()>.1:
			# Feel for the way on, so a tunnel never needs exact steering.
			for turn in [.6,-.6,1.1,-1.1]:
				var next = before+want.rotated(turn)
				if snake_open(next,solid):
					snake = next
					break
		left -= dt

## Begin steering from wherever the companion is, or the nearest open spot.
func take_reins(from: Vector2, hero: Vector2) -> void:
	steer = true
	if away: return
	var solid = _shared()
	snake = hero+Vector2(0,10)
	for spot in [from,from.lerp(hero,.35),from.lerp(hero,.7)]:
		if snake_open(spot,solid):
			snake = spot
			break

## Hand control back. Vesper waits wherever the player can't simply walk up.
func drop_reins() -> void:
	steer = false
	away = not beside(hero_at)

## Open ground, and nothing standing, between Vesper and the player.
func beside(hero: Vector2) -> bool:
	if field(snake)>=-6.0: return false
	var solid = _shared()
	for i in range(1,12):
		var p = snake.lerp(hero,i/12.0)
		if field(p)>=0.0: return false
		for block in solid:
			# The column stands in the open. Vesper goes round it.
			if block.has_point(p) and not block.has_point(COLUMN): return false
	return true

func pressed(index: int) -> bool:
	return hero_at.distance_to(TIPPING[index][0])<PRESS

func plates_matter() -> bool:
	return has("e_quiet")

const MOUTHS = [Vector2(1372,2330),Vector2(1368,1796),Vector2(606,1152),Vector2(1330,1000)]

## True where a tap means "send Vesper in there".
func crack_near(p: Vector2) -> bool:
	return has("e_quiet") and MOUTHS.any(func(mouth): return p.distance_to(mouth-Vector2(0,16))<46.0)

## What the view should rest on during a conversation, or INF to leave it.
func focus() -> Vector2:
	match scene:
		"wedge": return SLAB+Vector2(0,30)
		"holding": return COLUMN+Vector2(0,30) if scene_line!=8 else DROP_GATE+Vector2(0,110)
		"offer","quiet": return HOLLOW_BASIN+Vector2(110,40)
		"facing","give": return WARDEN_AT+Vector2(0,110)
		"bit": return Vector2(1390,600) if scene_line>=1 else WARDEN_AT+Vector2(60,110)
		"roof": return COLUMN+Vector2(60,20)
		"gate": return DROP_GATE+Vector2(0,120)
	return Vector2.INF

func ambush(hero: Vector2) -> String:
	if steer: return ""
	if has("e_slab") and not has("e_met") and hero.y<1905.0: return "holding"
	if has("e_stoneback") and not has("e_awake") and hero.x<455.0 and hero.y>1300.0 and hero.y<1800.0: return "offer"
	if has("e_awake") and not has("e_quiet"): return "quiet"
	if has("e_wedge") and not has("e_faced") and hero.y<735.0: return "facing"
	if has("e_warden") and not has("e_bit") and hero.y<800.0: return "bit"
	return ""

func step(delta: float) -> String:
	clock += delta
	slab_down = move_toward(slab_down,1.0 if has("e_slab") or scene=="wedge" and scene_line>=4 else 0.0,delta*1.3)
	nook_down = move_toward(nook_down,1.0 if has("e_nook") else 0.0,delta*1.3)
	gate_down = move_toward(gate_down,1.0 if has("e_wedge") else 0.0,delta*.8)
	rolled = move_toward(rolled,1.0 if has("e_stone") else 0.0,delta*.62)
	east_up = move_toward(east_up,1.0 if has("e_stone") and rolled>=1.0 else 0.0,delta*1.1)
	tremble = maxf(0.0,tremble-delta)
	swell = move_toward(swell,1.0 if scene=="roof" and scene_line>=3 else 0.0,delta*.55)
	var event = ""
	# Nobody has to be fetched: Vesper slips back once the way is open, or once
	# the player has gone somewhere else.
	if away and not steer and (snake.distance_to(hero_at)>760.0 or beside(hero_at)):
		away = false
		event = "back"
	for i in range(TIPPING.size()):
		# A slab never comes down on Vesper.
		var up = pressed(i) or lip(i).grow(12).has_point(snake) and (steer or away)
		if up and lifts[i]<=0.0: event = "lift"
		elif not up and lifts[i]>=1.0: event = "drop"
		lifts[i] = move_toward(lifts[i],1.0 if up else 0.0,delta*3.2)
	return event

func places() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var add = func(id,at,name,desc,verb,icon): list.append({"id":id,"type":"vault","at":at,"name":name,"desc":desc,"verb":verb,"icon":icon})
	if steer:
		if not has("e_fetch"): add.call("fetch",SHINY,"Something shiny","Somebody dropped it a long time ago.","Fetch","pouch")
		if not has("e_nook"): add.call("nook_wedge",NOOK_WEDGE,"Wedged stone","It holds the fallen slab upright.","Push out","stone")
		if not has("e_stone"): add.call("loose",LOOSE,"Loose rock","It would roll, with a push.","Push","stone")
		if has("e_stone") and not has("e_wedge"): add.call("gate_wedge",GATE_WEDGE,"Wedged stone","All of the gate leans on it.","Pull out","stone")
		return list
	add.call("exit",Vector2(1020,2605),"Cave mouth","Back out to the grass.","Leave","door")
	if not has("e_root"): add.call("rootbound",ROOTBOUND+Vector2(0,40),"Rootbound Thornback","The roots grew through it. It didn't mind.","Fight","sword")
	elif not has("e_slab"): add.call("slab",SLAB+Vector2(0,34),"Fallen slab","Too heavy to lift. Something wedges it from behind.","Look","door")
	if has("e_met") and not has("e_stoneback"): add.call("stoneback",STONEBACK+Vector2(62,-8),"Stoneback","Half beast, half hill, and very much alive.","Fight","sword")
	if has("e_nook") and not has("e_coil"): add.call("coil",COIL+Vector2(-62,0),"Stone Coil","It sleeps around the chest behind it.","Fight","sword")
	elif has("e_coil") and not has("e_chest"): add.call("chest",EARTH_CHEST+Vector2(-28,28),"Dusty chest","Dragged in here by something that liked it.","Open","pouch")
	if has("e_faced") and not has("e_warden"): add.call("warden",WARDEN_AT+Vector2(0,74),"Hollow Warden","She doesn't know you're here. She doesn't know anything.","Fight","sword")
	if has("e_bit") and not has("e_rest"): add.call("give",WARDEN_AT+Vector2(0,74),"Hollow Warden","The core is still warm in your hand.","Give it back","heal")
	return list

# --- Light -----------------------------------------------------------------------
var day_light: Dictionary = {}

func fixed_light(p: Vector2) -> Color:
	if day_light.has(p): return day_light[p]
	var sum = Color(0,0,0)
	for shaft in DAY:
		var u = 1.0-p.distance_squared_to(shaft[0])/(shaft[1]*shaft[1])
		if u>0.0: sum += DAYLIGHT*(u*u*(.92 if shaft[1]>500 else .62))
	if fmod(p.x,60.0)==0.0 and fmod(p.y,60.0)==0.0: day_light[p] = sum
	return sum

func _gather_lights(companion: Vector2, hero: Vector2) -> void:
	var beat = 1.0+.04*sin(clock*7.3)+.03*sin(clock*12.1)
	var small = steer or away
	lights = [[snake if small else companion,(210.0 if small else 330.0)*beat,Color(1.0,.66,.38)*(.95 if small else .80)],[hero,210.0,Color(.34,.33,.33)]]
	if has("e_rest"): lights.append([COLUMN,430.0,DAYLIGHT*.85])
	if _stranger_sits(): lights.append([STRANGER_AT+Vector2(40,-6),250.0,Color(.95,.70,.32)*.8])
	if _stranger_leaves(): lights.append([_leaving_at(),300.0,Color(.95,.70,.32)*.9])
	if has("e_bit") and not has("e_rest"): lights.append([LAMP_FELL,190.0,Color(.95,.66,.30)*.8])

func _stranger_sits() -> bool:
	return has("e_stoneback") and not has("e_quiet") and not (scene=="quiet" and scene_line>=7)

func _stranger_leaves() -> bool:
	return has("e_warden") and not has("e_bit") and not (scene=="bit" and scene_line>=5)

func _leaving_at() -> Vector2:
	return Vector2(1600+minf(70.0,scene_line*14.0 if scene=="bit" else 0.0),470)

# --- Drawing ---------------------------------------------------------------------
static func bit(c: CanvasItem, name: String, feet: Vector2, width: float, tint: Color = Color.WHITE) -> void:
	var src: Rect2 = BITS[name]
	var size = src.size*(width/src.size.x)
	c.draw_texture_rect_region(CAVE,Rect2(feet-Vector2(size.x*.5,size.y),size),src,tint)

## Marching squares once over the field: ground, the rock around it, and the
## faces that look toward the player. Afterwards only colours change.
func _make_plan() -> void:
	var sheet = CAVE.get_size()
	var corners = PackedFloat32Array()
	for y in range(HIGH+1):
		for x in range(WIDE+1): corners.append(field(Vector2(x,y)*CELL))
	var rows = []
	var ground = {"points":PackedVector2Array(),"uvs":PackedVector2Array(),"index":PackedInt32Array(),"colors":PackedColorArray()}
	var mass = {"points":PackedVector2Array(),"uvs":PackedVector2Array(),"index":PackedInt32Array(),"colors":PackedColorArray()}
	var walls = []
	var rims = []
	for y in range(HIGH):
		var cells = []
		rows.append(cells)
		for x in range(WIDE):
			var ids = [y*(WIDE+1)+x,y*(WIDE+1)+x+1,(y+1)*(WIDE+1)+x+1,(y+1)*(WIDE+1)+x]
			var f = [corners[ids[0]],corners[ids[1]],corners[ids[2]],corners[ids[3]]]
			# Rock this deep never catches any light.
			if f.min()>118.0: continue
			var at = [Vector2(x,y),Vector2(x+1,y),Vector2(x+1,y+1),Vector2(x,y+1)]
			var cell = {"x":x*CELL,"ground":[],"mass":[]}
			var tile = Vector2(x%4,y%4)
			if f.min()<0.0:
				var src: Rect2 = BITS.floor
				var n = ground.points.size()
				for i in range(4):
					ground.points.append(at[i]*CELL)
					ground.uvs.append((src.position+(tile+(at[i]-Vector2(x,y)))*src.size*.25)/sheet)
					ground.colors.append(Color.BLACK)
					cell.ground.append([n+i,ids[i]])
				ground.index.append_array([n,n+1,n+2,n,n+2,n+3])
			if f.max()>=0.0:
				# The rocky part of the cell, walked around its edge.
				var ring = []
				var cut = []
				for i in range(4):
					var j = (i+1)%4
					if f[i]>=0.0: ring.append([at[i],ids[i],ids[i],0.0])
					if (f[i]>=0.0)!=(f[j]>=0.0):
						var t = clampf(f[i]/(f[i]-f[j]),.06,.94)
						ring.append([at[i].lerp(at[j],t),ids[i],ids[j],t])
						cut.append(ring.back())
				var src: Rect2 = BITS.rock
				var n = mass.points.size()
				for v in ring:
					mass.points.append(v[0]*CELL)
					mass.uvs.append((src.position+(tile+(v[0]-Vector2(x,y)))*src.size*.25)/sheet)
					mass.colors.append(Color.BLACK)
					var deep = lerpf(corners[v[1]],corners[v[2]],v[3])
					var shows = .78*(1.0-smoothstep(10.0,118.0,deep))
					if shows>0.0: cell.mass.append([mass.points.size()-1,v[1],v[2],v[3],shows])
				for i in range(1,ring.size()-1): mass.index.append_array([n,n+i,n+i+1])
				for k in range(0,cut.size()-1,2):
					var a = cut[k]
					var b = cut[k+1]
					if a[0].x>b[0].x:
						var swap = a
						a = b
						b = swap
					var mid = (a[0]+b[0])*.5*CELL
					var up = field(mid-Vector2(0,14))>field(mid+Vector2(0,14))
					var piece = {"a":a[0]*CELL,"b":b[0]*CELL,"ids":[a[1],a[2],b[1],b[2]],"t":[a[3],b[3]],"x":x,"y":mid.y,"seed":posmod(x*7+y*13,17)}
					# A cut running straight away from the viewer has no face to show.
					if up and absf(b[0].x-a[0].x)>.30*absf(b[0].y-a[0].y): walls.append(piece)
					else: rims.append(piece)
			cells.append(cell)
	walls.sort_custom(func(p,q): return p.y<q.y)
	plan = {"rows":rows,"ground":ground,"mass":mass,"walls":walls,"rims":rims}

var lit: PackedColorArray = PackedColorArray()

func _light_corners(view: Rect2) -> void:
	if lit.size()!=(WIDE+1)*(HIGH+1): lit.resize((WIDE+1)*(HIGH+1))
	var x0 = clampi(floori(view.position.x/CELL)-1,0,WIDE)
	var x1 = clampi(ceili(view.end.x/CELL)+1,0,WIDE)
	# Faces stand above their feet, so look a little further down.
	var y0 = clampi(floori(view.position.y/CELL)-1,0,HIGH)
	var y1 = clampi(ceili((view.end.y+FACE)/CELL)+1,0,HIGH)
	for y in range(y0,y1+1):
		for x in range(x0,x1+1): lit[y*(WIDE+1)+x] = light(Vector2(x,y)*CELL)

# Light is worked out one frame and laid on the rock the next. It moves slowly
# enough that nobody can see it, and a phone does half the work.
var turn: int = 0
var lit_view: Rect2 = Rect2()

func _draw_stone(c: CanvasItem, view: Rect2) -> void:
	if plan.is_empty(): _make_plan()
	var jumped = not lit_view.grow(CELL*.5).encloses(view)
	turn += 1
	if jumped or turn%2==0:
		_light_corners(view)
		lit_view = view
	if jumped or turn%2==1:
		var under: PackedColorArray = plan.ground.colors
		var over: PackedColorArray = plan.mass.colors
		# Drop the plan's own hold first, or every write copies the whole array.
		plan.ground.colors = null
		plan.mass.colors = null
		var left = view.position.x-CELL*2.0
		var right = view.end.x+CELL
		for y in range(clampi(floori(view.position.y/CELL)-1,0,HIGH),clampi(ceili(view.end.y/CELL)+1,0,HIGH)):
			for cell in plan.rows[y]:
				if cell.x<left or cell.x>right: continue
				for v in cell.ground: under[v[0]] = lit[v[1]]
				for v in cell.mass:
					var tone = (lit[v[1]] if v[3]==0.0 else lit[v[1]].lerp(lit[v[2]],v[3]))*v[4]
					tone.a = 1.0
					over[v[0]] = tone
		plan.ground.colors = under
		plan.mass.colors = over
	for layer in [plan.ground,plan.mass]: RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),layer.index,layer.points,layer.colors,layer.uvs,PackedInt32Array(),PackedFloat32Array(),CAVE.get_rid())

func _draw_walls(c: CanvasItem, view: Rect2) -> void:
	var sheet = CAVE.get_size()
	var src: Rect2 = BITS.face
	var points = PackedVector2Array()
	var uvs = PackedVector2Array()
	var colors = PackedColorArray()
	var index = PackedInt32Array()
	var seen = []
	var near_view = view.grow_individual(80,20,80,FACE+60)
	for rim in plan.rims:
		if not near_view.has_point(rim.a): continue
		var tone = lit[rim.ids[0]].lerp(lit[rim.ids[1]],rim.t[0])
		c.draw_line(rim.a,rim.b,Color(.05,.04,.04),9.0,true)
		c.draw_line(rim.a+Vector2(0,3),rim.b+Vector2(0,3),Color(.44,.39,.35)*tone,2.4,true)
	for wall in plan.walls:
		if not near_view.has_point(wall.a): continue
		var ta = lit[wall.ids[0]].lerp(lit[wall.ids[1]],wall.t[0])*1.12
		var tb = lit[wall.ids[2]].lerp(lit[wall.ids[3]],wall.t[1])*1.12
		ta.a = 1.0
		tb.a = 1.0
		var n = points.size()
		var u = (wall.x%4)*CELL
		var ua = u+wall.a.x-floorf(wall.a.x/CELL)*CELL
		var ub = ua+wall.b.x-wall.a.x
		points.append_array([wall.a-Vector2(0,FACE),wall.b-Vector2(0,FACE),wall.b,wall.a])
		for q in [Vector2(ua,0),Vector2(ub,0),Vector2(ub,240),Vector2(ua,240)]: uvs.append((src.position+Vector2(q.x/240.0*src.size.x,q.y/240.0*src.size.y))/sheet)
		colors.append_array([ta,tb,tb*Color(.86,.84,.86),ta*Color(.86,.84,.86)])
		index.append_array([n,n+1,n+2,n,n+2,n+3])
		seen.append(wall)
	if points.size()>0: RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),index,points,colors,uvs,PackedInt32Array(),PackedFloat32Array(),CAVE.get_rid())
	for wall in seen:
		var tone = lit[wall.ids[0]].lerp(lit[wall.ids[1]],wall.t[0])
		c.draw_line(wall.a-Vector2(0,FACE),wall.b-Vector2(0,FACE),Color(.66,.60,.50)*tone,2.6,true)
		c.draw_line(wall.a+Vector2(0,2),wall.b+Vector2(0,2),Color(.03,.02,.02,.50),7.0,true)
		if wall.seed%5==0 and absf(wall.b.x-wall.a.x)>30:
			tone.a = 1.0
			var hang = BITS["hang%d" % (wall.seed%2)]
			var wide = 62.0+wall.seed*1.6
			c.draw_texture_rect_region(CAVE,Rect2(wall.a+Vector2(-8,-FACE-12),Vector2(wide,wide*hang.size.y/hang.size.x*.78)),hang,tone*1.1)

## A strip through the rock, drawn as if it had been cut open.
func _draw_tunnels(c: CanvasItem, view: Rect2, t: float) -> void:
	var show = 0.0 if not has("e_quiet") else 1.0 if steer or away else .55
	for i in range(TUNNELS.size()):
		var path: Array = TUNNELS[i][0]
		var around = Rect2(path[0],Vector2.ZERO)
		for p in path: around = around.expand(p)
		if show>0.0 and around.grow(90).intersects(view):
			for pass_index in range(2):
				var grow = [6.0,0.0][pass_index]
				var r: float = TUNNELS[i][1]+grow
				for k in range(path.size()-1):
					var tone = light((path[k]+path[k+1])*.5)*1.1+Color(.05,.04,.03)
					var col = Color(.05,.04,.04,show) if pass_index==0 else Color(.46*tone.r,.38*tone.g,.31*tone.b,show)
					c.draw_line(path[k],path[k+1],col,r*2.0,true)
					c.draw_circle(path[k+1],r,col)
				for nook in NOOKS:
					if nook[0].distance_to(path[-1])<60.0 or nook[0].distance_to(path[0])<20.0 or nook[0]==NOOKS[2][0] and i==4:
						var tone = light(nook[0])*1.1+Color(.05,.04,.03)
						c.draw_circle(nook[0],nook[1]+grow,Color(.05,.04,.04,show) if pass_index==0 else Color(.46*tone.r,.38*tone.g,.31*tone.b,show))
	# The way in is always visible: a crack about two fingers wide.
	for mouth in [[Vector2(1372,2330),1.0],[Vector2(1368,1796),1.0],[Vector2(606,1152),1.0],[Vector2(1330,1012),1.0],[Vector2(690,1008),1.2],[Vector2(1108,2030),.9]]:
		var p: Vector2 = mouth[0]
		var s: float = mouth[1]
		Art.poly(c,[p+Vector2(-13,4)*s,p+Vector2(-9,-18)*s,p+Vector2(-2,-40)*s,p+Vector2(5,-24)*s,p+Vector2(12,-9)*s,p+Vector2(11,5)*s],Color(.03,.02,.02))
		if has("e_quiet") and not steer: Woodland.glow(c,_glow,p-Vector2(0,14),Vector2(70,70),Color(.95,.80,.50,.16+.08*sin(t*2.4+p.x)))

var _glow: Texture2D

func _draw_under(c: CanvasItem, view: Rect2, t: float, glow: Texture2D) -> void:
	_glow = glow
	_draw_tunnels(c,view,t)
	if plates_matter():
		for i in range(TIPPING.size()): _draw_tipping(c,i,t)
		_draw_taut(c,[HELD_PLATE+Vector2(40,6),Vector2(1010,1086),Vector2(1290,1150),EAST_SLAB+Vector2(-22,-30)],rolled if rolled>=1.0 else 0.0)
		_plate(c,HELD_PLATE,rolled if rolled>=1.0 else 0.0)
	for spot in [[Vector2(760,2390),1.0],[Vector2(1250,2240),-1.0],[Vector2(720,1780),1.0],[Vector2(1200,1580),-1.0],[Vector2(1180,1230),1.0],[Vector2(720,640),-1.0],[Vector2(250,1660),1.0]]:
		if not view.grow(150).has_point(spot[0]): continue
		var src: Rect2 = BITS.floor_root
		c.draw_set_transform_matrix(Transform2D(Vector2(spot[1],0),Vector2(0,1),origin+spot[0]))
		c.draw_texture_rect_region(CAVE,Rect2(-84,-34,168,70),src,light(spot[0])*Color(.95,.92,.9))
		c.draw_set_transform(origin)

func _plate(c: CanvasItem, p: Vector2, down: float) -> void:
	var tone = actor_light(p)
	c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,1),origin+p+Vector2(0,down*5)))
	c.draw_texture_rect_region(CAVE,Rect2(-58,-32,116,65),BITS.plate,tone*Color(1.0,.97,.92))
	c.draw_set_transform(origin)
	if down>0.0:
		c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.5),origin+p+Vector2(0,4)))
		c.draw_arc(Vector2.ZERO,62,0,TAU,44,Color(1.0,.84,.52,.65*down),3.0,true)
		c.draw_set_transform(origin)

## An old root runs from each slab to what it lifts, and pulls tight.
func _draw_taut(c: CanvasItem, path: Array, tight: float) -> void:
	var line = PackedVector2Array()
	for k in range(path.size()-1):
		for i in range(9):
			var u = i/8.0
			var p: Vector2 = path[k].lerp(path[k+1],u)
			line.append(p+(path[k+1]-path[k]).normalized().orthogonal()*sin(u*TAU+k*2.0)*lerpf(9.0,1.5,tight))
	c.draw_polyline(line,Color(.06,.045,.04,.9),13.0,true)
	var shade = light(path[1])
	c.draw_polyline(line,Color(.50,.38,.27)*Color(shade.r+.10,shade.g+.10,shade.b+.10),8.0,true)
	if tight>0.0: c.draw_polyline(line,Color(1.0,.82,.50,.55*tight),2.6,true)

func _draw_tipping(c: CanvasItem, i: int, _t: float) -> void:
	var a: Vector2 = TIPPING[i][0]
	var b: Vector2 = TIPPING[i][1]
	var path = [[a,Vector2(700,1190),b+Vector2(24,2)],[a+Vector2(-40,-10),Vector2(1500,1012),Vector2(1395,905),b+Vector2(14,2)],[a+Vector2(-30,-14),Vector2(1520,968),Vector2(1400,835),b+Vector2(10,-34)]][i]
	_draw_taut(c,path,lifts[i])
	_plate(c,a,lifts[i])

func _decor() -> Array:
	return [["stal0",Vector2(690,2270),54.0],["stal1",Vector2(1340,2420),50.0],["boulder",Vector2(720,2440),66.0],["boulder",Vector2(1300,2190),52.0],["stal1",Vector2(655,1800),56.0],["stal0",Vector2(1330,1570),58.0],["boulder",Vector2(760,1530),58.0],["boulder",Vector2(1310,1850),70.0],
		["stal0",Vector2(128,1480),52.0],["boulder",Vector2(180,1690),60.0],["stal1",Vector2(1850,1610),46.0],["boulder",Vector2(1250,1268),54.0],["stal1",Vector2(1400,1210),46.0],["stal0",Vector2(1770,1190),46.0],["stal0",Vector2(640,620),62.0],["boulder",Vector2(720,450),64.0],["stal1",Vector2(1390,690),58.0],["boulder",Vector2(830,745),56.0]]

func _layers(hero: Vector2, actors: Dictionary) -> Array:
	var list = []
	for prop in _decor(): list.append({"kind":"prop","at":prop[1],"name":prop[0],"wide":prop[2]})
	list.append({"kind":"held","at":COLUMN})
	list.append({"kind":"hollow_basin","at":HOLLOW_BASIN+Vector2(0,6)})
	list.append({"kind":"strongbox","at":EARTH_CHEST})
	list.append({"kind":"rockfall","at":ROCKFALL})
	list.append({"kind":"wardenshape","at":WARDEN_AT})
	if not has("e_root"): list.append({"kind":"rootbound","at":ROOTBOUND})
	list.append({"kind":"fallen","at":SLAB,"down":slab_down})
	if not has("e_stoneback"): list.append({"kind":"stoneback","at":STONEBACK})
	list.append({"kind":"sideslab","at":NOOK_SLAB,"down":nook_down})
	list.append({"kind":"sideslab","at":EAST_SLAB,"down":east_up})
	if not has("e_coil"): list.append({"kind":"coil","at":COIL})
	if gate_down<1.0: list.append({"kind":"dropgate","at":DROP_GATE})
	if has("e_quiet"):
		if not has("e_nook"): list.append({"kind":"small_rock","at":NOOK_WEDGE,"name":"wedge","wide":36.0})
		if not has("e_wedge"): list.append({"kind":"small_rock","at":GATE_WEDGE+Vector2(-8,4),"name":"wedge","wide":36.0})
		if not has("e_fetch"): list.append({"kind":"shiny","at":SHINY})
		list.append({"kind":"small_rock","at":_rolling(),"name":"stone","wide":60.0})
		for i in range(TIPPING.size()): list.append({"kind":"lip","at":TIPPING[i][1],"up":lifts[i]})
	if _stranger_sits(): list.append({"kind":"grey","at":STRANGER_AT,"lamp":Vector2(46,2)})
	if _stranger_leaves(): list.append({"kind":"grey","at":_leaving_at(),"lamp":Vector2(26,-12)})
	if has("e_bit") and not has("e_rest"): list.append({"kind":"fallen_lamp","at":LAMP_FELL})
	var son = _son_at()
	if son!=Vector2.INF: list.append({"kind":"son","at":son})
	list.append({"kind":"hero","at":hero})
	var hidden: bool = scene=="bit" and scene_line>=5 or swell>0.0
	if steer or away: list.append({"kind":"small","at":snake})
	elif not hidden: list.append({"kind":"companion","at":actors.companion})
	if swell>0.0: list.append({"kind":"huge","at":COLUMN+Vector2(0,30)})
	list.sort_custom(func(a,b): return a.at.y<b.at.y)
	return list

func _rolling() -> Vector2:
	if rolled<=0.0: return LOOSE+Vector2(34,6)
	var u = clampf(rolled,0.0,1.0)*(ROLL.size()-1)
	var i = mini(int(u),ROLL.size()-2)
	return ROLL[i].lerp(ROLL[i+1],u-i)

func _son_at() -> Vector2:
	if has("e_rest"): return Vector2.INF
	if scene=="wedge" and scene_line>=1: return SLAB+Vector2(44,-26)
	if not has("e_root"): return Vector2(1140,2300)
	return SLAB+Vector2(62,36) if not has("e_slab") else Vector2(1150,1762)

func shadow_size(item: Dictionary) -> float:
	return {"prop":item.get("wide",0.0)*.9,"held":190.0,"strongbox":82.0,"rockfall":170.0,"wardenshape":290.0,"rootbound":110.0,"stoneback":150.0,"coil":130.0,"son":40.0,"hero":50.0,"companion":34.0,"small":18.0,"small_rock":item.get("wide",0.0)*.9,"grey":54.0,"fallen_lamp":30.0}.get(item.kind,0.0)

func draw(c: CanvasItem, cam: Vector2, hero: Vector2, t: float, bounds: Rect2, actors: Dictionary, glow: Texture2D, shade: Texture2D) -> void:
	c.draw_rect(bounds,Color.BLACK)
	if tremble>0.0 or swell>0.0:
		var power = minf(1.0,tremble)*7.0+(3.0*(1.0-swell)+1.2 if swell>0.0 else 0.0)
		cam += Vector2(sin(t*71.0),cos(t*59.0)*.7)*power
	origin = bounds.position-cam
	_gather_lights(actors.companion,hero)
	c.draw_set_transform(origin)
	var view = Rect2(cam,bounds.size)
	lights = lights.filter(func(lamp): return view.grow(lamp[1]).has_point(lamp[0]))
	_draw_stone(c,view)
	_draw_walls(c,view)
	_draw_under(c,view,t,glow)
	if view.end.y>2520:
		# The day outside, so bright after the dark that nothing in it has edges.
		Woodland.glow(c,glow,Vector2(1020,2800),Vector2(760,620),Color(.93,.97,.80,.80))
		Woodland.glow(c,glow,Vector2(1020,2770),Vector2(420,360),Color(1,1,.92,.9))
	var layers = _layers(hero,actors).filter(func(item): return view.grow_individual(260,60,260,330).has_point(item.at))
	for item in layers:
		var wide = shadow_size(item)
		if wide>0.0: Woodland.shadow(c,shade,item.at+Vector2(2,0),Vector2(wide,wide*.34),.95)
	if not actors.focus.is_empty():
		c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.42),origin+actors.focus.at))
		c.draw_arc(Vector2.ZERO,(15.0 if steer else 24.0)+3*sin(t*4.5),0,TAU,40,Color(1,.88,.63,.80),3,true)
		c.draw_set_transform(origin)
	for item in layers: _draw_item(c,item,actors,t,glow)
	_draw_day(c,view,t)
	c.draw_set_transform(Vector2.ZERO)

## Thin shafts where roots have split the roof, with dust turning in them.
func _draw_day(c: CanvasItem, view: Rect2, t: float) -> void:
	var shafts = DAY.slice(1)
	if has("e_rest"): shafts.append([COLUMN+Vector2(0,20),420.0])
	for shaft in shafts:
		var p: Vector2 = shaft[0]
		if not view.grow(180).has_point(p): continue
		var wide: float = shaft[1]*.15
		var a = .13+.02*sin(t*.7+p.x)
		var none = Color(.96,.98,.82,0)
		var full = Color(.96,.98,.82,a)
		# Three strips, so the sides and both ends melt into the dark.
		var high = Vector2(98,-330)
		var mid = Vector2(20,-70)
		for side in [-1.0,1.0]:
			c.draw_polygon(PackedVector2Array([p+high,p+high+Vector2(side*wide*.5,0),p+mid+Vector2(side*wide*1.45,0),p+mid]),PackedColorArray([none,none,none,full]))
			c.draw_polygon(PackedVector2Array([p+mid,p+mid+Vector2(side*wide*1.45,0),p+Vector2(side*wide*1.6,26),p+Vector2(0,26)]),PackedColorArray([full,none,none,none]))
		Woodland.glow(c,_glow,p+Vector2(0,-8),Vector2(wide*4.6,wide*2.0),Color(.96,.98,.82,a*1.5))
		for i in range(5):
			var u = fposmod(t*.045+i*.2+p.x*.01,1.0)
			c.draw_circle(p+Vector2(sin(i*2.7+t*.4)*wide*1.2+60*(1-u),-250*(1-u)),1.5,Color(1,1,.86,.55*sin(u*PI)))
	if tremble>0.0 or swell>0.0 or not has("e_rest") and view.has_point(COLUMN):
		# Grit runs from the roof whenever the column shifts.
		var many = 26 if tremble>0.0 or swell>0.0 else 6
		for i in range(many):
			var u = fposmod(t*(.7+i%4*.13)+i*.618,1.0)
			var x = view.position.x+fposmod(i*197.0,view.size.x) if many>6 else COLUMN.x-70+i*28
			var y = view.position.y+u*view.size.y if many>6 else COLUMN.y-230+u*220
			c.draw_rect(Rect2(x,y,2.4+i%3,4.0+i%3*2),Color(.70,.62,.50,.65*(1.0-u*.6)))

func _draw_item(c: CanvasItem, item: Dictionary, actors: Dictionary, t: float, glow: Texture2D) -> void:
	var p: Vector2 = item.at
	var tone = actor_light(p)
	var parent = Transform2D(0.0,origin)
	match item.kind:
		"prop": bit(c,item.name,p,item.wide,tone)
		"small_rock": bit(c,item.name,p,item.wide,tone)
		"held":
			if has("e_rest"): bit(c,"rubble",p+Vector2(0,14),260.0,tone)
			elif swell<=0.0: bit(c,"column" if scene=="roof" and scene_line>=3 else "column_held",p+Vector2(sin(t*31.0)*.8,10),232.0,tone)
		"hollow_basin": bit(c,"basin",p+Vector2(0,12),208.0,tone)
		"strongbox": part(c,"chest",p,74.0,tone*(Color(.72,.72,.76) if has("e_chest") else Color(1.0,.94,.86)))
		"rockfall": bit(c,"rockfall",p,186.0,tone)
		"rootbound":
			var eye = Rig.beast(c,"rootbound",p,.42,-1,Rig.beast_idle(t),t,tone,parent)
			c.draw_set_transform(origin)
			Woodland.glow(c,glow,eye,Vector2.ONE*44.0,Color(.80,1.0,.45,.6))
		"stoneback":
			var eye = Rig.beast(c,"stoneback",p,.52,1,Rig.beast_idle(t*.6),t,tone,parent)
			c.draw_set_transform(origin)
			Woodland.glow(c,glow,eye,Vector2.ONE*46.0,Color(1.0,.76,.36,.65+.1*sin(t*2)))
		"coil":
			Rig.serpent(c,p+Vector2(6,6),.36,-1,Rig.serpent_pose(t*.5),t*.5,tone*Color(.92,.80,.66),parent)
			c.draw_set_transform(origin)
		"wardenshape": _draw_warden(c,p,t,glow,parent,tone)
		"fallen":
			# It leans over and lies down across the way.
			var u = smoothstep(0.0,1.0,item.down)
			var size = Vector2(206,lerpf(148,46,u))
			c.draw_texture_rect_region(CAVE,Rect2(p-Vector2(size.x*.5,size.y+2),size),BITS.slab,tone*lerpf(1.0,.82,u))
		"sideslab":
			var u = smoothstep(0.0,1.0,item.down)
			var wide = lerpf(74.0,190.0,u) if item.at==NOOK_SLAB else 74.0
			var tall = lerpf(176.0,40.0,u) if item.at==NOOK_SLAB else lerpf(176.0,58.0,u)
			c.draw_texture_rect_region(CAVE,Rect2(p-Vector2(wide*.5,tall+(118.0*u if item.at==EAST_SLAB else 0.0)),Vector2(wide,tall)),BITS.slab,tone*(.98 if u<1 else .86))
		"dropgate":
			var u = smoothstep(0.0,1.0,gate_down)
			var src: Rect2 = BITS.slab
			var tall = 160.0*(1.0-u)
			c.draw_texture_rect_region(CAVE,Rect2(p-Vector2(104,tall),Vector2(208,tall)),Rect2(src.position,Vector2(src.size.x,src.size.y*(1.0-u))),tone)
		"lip": bit(c,"lip",p-Vector2(0,item.up*30.0),46.0,tone*lerpf(1.0,1.25,item.up))
		"shiny":
			c.draw_circle(p+Vector2(-6,2),5,Color("#c99b4a"))
			c.draw_circle(p+Vector2(5,4),5,Color("#e6c06a"))
			c.draw_circle(p+Vector2(0,-3),5,Color("#f3d98c"))
			Woodland.glow(c,glow,p,Vector2(64,50),Color(1,.86,.45,.35+.25*sin(t*3.0)))
		"grey":
			var lamp: Vector2 = p+item.lamp
			Woodland.glow(c,glow,lamp-Vector2(0,16),Vector2(230,190),Color(.95,.70,.30,.50+.05*sin(t*5)))
			c.draw_texture_rect_region(PEOPLE,Rect2(p-Vector2(80,254)*.345,Vector2(160,264)*.345),Rect2(480,0,160,264),tone.lerp(Color(1.1,1.0,.86),.5))
			bit(c,"lamp",lamp,24.0,Color(1.1,1.05,.95))
			Woodland.glow(c,glow,lamp-Vector2(0,13),Vector2(54,54),Color(1,.86,.5,.75))
		"fallen_lamp":
			bit(c,"lamp_broken",p,26.0,tone)
			Woodland.glow(c,glow,p+Vector2(30,-6),Vector2(120,96),Color(.98,.72,.34,.6+.1*sin(t*2.6)))
			Art.poly(c,[p+Vector2(30,-18),p+Vector2(39,-8),p+Vector2(30,3),p+Vector2(21,-8)],Color("#7a5226"))
			Art.poly(c,[p+Vector2(30,-18),p+Vector2(39,-8),p+Vector2(30,-7),p+Vector2(21,-8)],Color("#e9b867"))
		"son":
			Rig.snake(c,p+Vector2(0,4),.29,-1.0 if hero_at.x<p.x else 1.0,false,t,1.4,0.0,tone*Color(1.55,2.15,1.75),parent)
			c.draw_set_transform(origin)
		"small":
			Woodland.glow(c,glow,p-Vector2(0,8),Vector2(120,96),Color(1,.60,.28,.42))
			Rig.snake(c,p+Vector2(0,3),.155,actors.facing,true,t,2.0 if actors.get("snake_moving",false) else 1.0,0.0,Color(1.25,1.12,1.0),parent)
			c.draw_set_transform(origin)
			if steer:
				c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.42),origin+p))
				c.draw_arc(Vector2.ZERO,20,0,TAU,32,Color(.70,1.0,.86,.55),2.0,true)
				c.draw_set_transform(origin)
		"huge":
			var u = smoothstep(0.0,1.0,swell)
			Woodland.glow(c,glow,p-Vector2(0,120),Vector2(900,620)*u,Color(1,.62,.28,.30))
			Rig.snake(c,p+Vector2(40*u,30+40*u),lerpf(.27,4.3,u),1,true,t,.8,0.0,Color(1.1,1.02,.95)*tone,parent)
			c.draw_set_transform(origin)
		_: super(c,item,actors,t,glow)

func _draw_warden(c: CanvasItem, p: Vector2, t: float, glow: Texture2D, parent: Transform2D, tone: Color) -> void:
	if has("e_rest"):
		# Stone now, all the way through.
		Rig.serpent(c,p+Vector2(0,8),.74,1,Rig.serpent_rest(1.0),0.0,tone*Color(.82,.80,.78),parent)
		c.draw_set_transform(origin)
		return
	var still: bool = has("e_warden")
	var turned = 1.0 if scene=="give" and scene_line>=7 else 0.0
	var alive: bool = scene=="give" and scene_line>=1 and scene_line<7
	var pose = Rig.serpent_rest(1.0) if still and not alive else Rig.serpent_pose(t*(.8 if alive else .45))
	var tint = (Color(1.0,1.02,.94) if alive else Color(.66,.64,.80)).lerp(Color(.82,.80,.78),turned)
	var eye = Rig.serpent(c,p+Vector2(0,8),.74,1,pose,0.0 if still and not alive else t,tone*tint,parent)
	c.draw_set_transform(origin)
	if alive and turned<.5: Woodland.glow(c,glow,eye,Vector2.ONE*90.0,Color(1.0,.80,.42,.8))
	elif not still: Woodland.glow(c,glow,eye,Vector2.ONE*60.0,Color(.72,.62,1.0,.45+.15*sin(t*1.6)))

## The cave as a backdrop for fights: rough rock, hanging roots, daylight.
static func cave_arena(c: CanvasItem, bounds: Rect2, t: float, glow: Texture2D, deep: bool = false) -> void:
	var cast = Color(.80,.80,.95) if deep else Color(1.02,.98,.90)
	c.draw_rect(bounds,Color("#0b0908"))
	var src: Rect2 = BITS.face
	var size = Vector2(420,262)
	for row in range(2,-1,-1):
		var fade: float = [1.0,.62,.34][row]
		var left = bounds.position.x-fposmod(bounds.position.x+row*170.0,size.x)-(size.x if row else 0.0)
		for i in range(ceili(bounds.size.x/size.x)+3):
			var at = Vector2(left+i*size.x,440-size.y*(row+1)+row*58)
			c.draw_texture_rect_region(CAVE,Rect2(at,size+Vector2(1,0)),src,Color(.66,.63,.62)*fade*cast)
	var earth: Rect2 = BITS.floor
	for row in range(6):
		# Rows deepen toward the viewer.
		var y = 436.0+[0,30,72,128,200,288][row]
		var tall = [30,42,56,72,88,120][row]
		var wide = 300.0+row*52.0
		var start = 640.0-wide*8.0-row*83.0
		for i in range(18):
			var tile = Rect2(start+i*wide,y,wide+1,tall+1)
			if tile.intersects(bounds.grow(60)): c.draw_texture_rect_region(CAVE,tile,Rect2(earth.position+Vector2(0,earth.size.y/4*(row%4)),Vector2(earth.size.x,earth.size.y/4)),Color(.86,.83,.80)*(.66+.07*row)*cast)
	c.draw_rect(Rect2(bounds.position.x-30,428,bounds.size.x+60,18),Color(0,0,0,.42))
	for x in [-210.0,170.0,520.0,905.0,1290.0]:
		var hang: Rect2 = BITS["hang%d" % (int(absf(x))%2)]
		var tall = 300.0+fposmod(x*1.7,90.0)
		var sway = sin(t*.7+x)*3.0
		c.draw_texture_rect_region(CAVE,Rect2(x+sway,bounds.position.y+64,tall*.56,tall),hang,Color(.70,.66,.62)*cast)
	for prop in [["stal0",40.0,452.0,84.0],["boulder",352.0,458.0,96.0],["stal1",1188.0,452.0,92.0],["boulder",790.0,452.0,72.0],["rubble",1420.0,468.0,250.0],["rubble",-150.0,468.0,250.0]]:
		bit(c,prop[0],Vector2(prop[1],prop[2]),prop[3],Color(.70,.67,.64)*cast)
	for beam in [[250.0,150.0],[930.0,190.0]]:
		var a = (.11 if deep else .19)+.02*sin(t*.6+beam[0])
		var top = bounds.position.y
		c.draw_polygon(PackedVector2Array([Vector2(beam[0]+150,top),Vector2(beam[0]+150+beam[1]*.55,top),Vector2(beam[0]+beam[1],560),Vector2(beam[0]-beam[1]*.4,560)]),
			PackedColorArray([Color(.97,.97,.80,a),Color(.97,.97,.80,a),Color(.97,.97,.80,.02),Color(.97,.97,.80,.02)]))
		Woodland.glow(c,glow,Vector2(beam[0]+beam[1]*.3,560),Vector2(430,120),Color(.95,.94,.74,a*1.6))
		for i in range(9):
			var u = fposmod(t*.04+i*.111,1.0)
			c.draw_circle(Vector2(beam[0]+130*(1-u)+sin(i*2.7+t*.4)*60,top+60+u*440),1.7,Color(1,1,.86,.5*sin(u*PI)))
