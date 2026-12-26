extends "res://scripts/vault.gd"
## The flooded hall beneath the river. Turning a wheel raises or lowers all of
## its water at once: low water opens the sunken floors, high water floats the
## rafts. Built on vault.gd, which supplies stone, light and movement.
const Terrain = preload("res://assets/woodland/terrain.webp")
const People = preload("res://assets/woodland/people.webp")
const HALL = [Rect2(9,2,11,8),Rect2(13,10,3,2),Rect2(8,12,13,3),Rect2(8,18,2,3),Rect2(8,24,13,6),Rect2(24,16,4,7),Rect2(1,9,3,9)]
const SUNK = [Rect2(8,15,13,9),Rect2(21,18,2,3),Rect2(5,12,2,3)]
const STAIRS = [Rect2(17,23,2,1),Rect2(23,18,1,3),Rect2(7,12,1,3),Rect2(4,12,1,3)]
const RAFTS = [Rect2(13,15,3,9),Rect2(10,19,3,1)]
const START = Vector2(870,1690)
const WHEELS = [Vector2(620,1520),Vector2(690,800)]
const SEALS = [Vector2(1560,1040),Vector2(150,625)]
const HUSK = Vector2(1530,1170)
const STALKER = Vector2(150,745)
const ISLET_CHEST = Vector2(535,1130)
const POOL = Vector2(870,300)
const WARDEN = Vector2(870,215)
const GREY = Vector2(1090,250)
const COLUMNS = [Vector2(640,250),Vector2(1100,480),Vector2(640,480),Vector2(560,1720),Vector2(1190,1720),Vector2(1190,1500)]
const MOTES = [Vector2(700,1180),Vector2(1080,1040),Vector2(1330,1140),Vector2(360,800),Vector2(620,150),Vector2(1130,150),Vector2(1240,1660),Vector2(500,1660),Vector2(1640,1350),Vector2(90,1040),Vector2(1210,760)]
const WATER = Color("#7cd3e8")
var level: float = 0.0
var spin: float = 0.0
var gate_open: float = 0.0
var surge: float = 0.0

func grid() -> Vector2i: return Vector2i(29,31)
func entry() -> Vector2: return START
func title() -> String: return "THE DROWNED HALL"
func steps_at() -> Vector2: return Vector2(870,1778)
func dark() -> Color: return Color(.070,.115,.150)

func high() -> bool: return marks.get("t_high",false)==true
func moving() -> bool: return absf(level-(1.0 if high() else 0.0))>.02
func seals() -> int: return int(has("t_seal1"))+int(has("t_seal2"))

func refresh() -> void:
	level = 1.0 if high() else 0.0
	gate_open = 1.0 if seals()==2 else 0.0

static func _in(list: Array, p: Vector2) -> bool:
	for area in list:
		if area.has_point(p/CELL): return true
	return false

## "." dry stone, "l" sunken floor, "s" stairs down, "r" raft lane, "" rock.
func kind_at(p: Vector2) -> String:
	# The layout never changes, so each cell is worked out only once.
	if kinds.is_empty(): _survey()
	var x = floori(p.x/CELL)
	var y = floori(p.y/CELL)
	return kinds[y*29+x] if x>=0 and y>=0 and x<29 and y<31 else ""

var kinds: PackedStringArray = PackedStringArray()

func _survey() -> void:
	for y in range(31):
		for x in range(29): kinds.append(_kind_of((Vector2(x,y)+Vector2(.5,.5))*CELL))

func _kind_of(p: Vector2) -> String:
	if _in(STAIRS,p): return "s"
	if _in(RAFTS,p): return "r"
	if _in(HALL,p): return "."
	return "l" if _in(SUNK,p) else ""

func floor_at(p: Vector2) -> bool:
	return kind_at(p)!=""

func cell_tone(x: int, y: int) -> Color:
	var kind = kind_at((Vector2(x,y)+Vector2(.5,.5))*CELL)
	if kind==".": return Color.WHITE
	return Color(.52,.66,.70) if kind!="s" else Color(.74,.82,.84)

func open_at(p: Vector2, solid: Array[Rect2]) -> bool:
	var under = {}
	for corner in [Vector2(-13,-10),Vector2(13,-10),Vector2(-13,6),Vector2(13,6)]: under[kind_at(p+corner)] = true
	if under.has(""): return false
	# Mid-change nobody steps off the stone they are on.
	if (under.has("l") or under.has("s")) and level>.05: return false
	if under.has("r") and level<.95: return false
	# A ledge can only be crossed by its stairs.
	if under.has("l") and under.has("."): return false
	for block in solid:
		if block.grow(11).has_point(p): return false
	return true

func blockers() -> Array[Rect2]:
	var list: Array[Rect2] = []
	for p in COLUMNS: list.append(Rect2(p-Vector2(24,24),Vector2(48,30)))
	for p in WHEELS+SEALS: list.append(Rect2(p-Vector2(24,20),Vector2(48,26)))
	list.append(Rect2(POOL-Vector2(58,42),Vector2(116,48)))
	list.append(Rect2(ISLET_CHEST-Vector2(36,34),Vector2(72,38)))
	if not has("t_husk"): list.append(Rect2(1440,1115,190,60))
	if not has("t_stalker"): list.append(Rect2(60,690,180,55))
	if seals()<2: list.append(Rect2(780,655,180,66))
	return list

func step(delta: float) -> String:
	clock += delta
	surge = maxf(0.0,surge-delta)
	var goal = 1.0 if high() else 0.0
	if absf(level-goal)>.001: spin += delta*(5.0 if goal>level else -5.0)
	level = move_toward(level,goal,delta*.55)
	gate_open = move_toward(gate_open,1.0 if seals()==2 else 0.0,delta*.45)
	return ""

func ambush(hero: Vector2) -> String:
	return "grey" if has("t_warden") and not has("t_stranger") and hero.y<620 else ""

func places() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var add = func(id,at,name,desc,verb,icon): list.append({"id":id,"type":"vault","at":at,"name":name,"desc":desc,"verb":verb,"icon":icon})
	add.call("exit",Vector2(870,1770),"Steps","Back up to the river bank.","Leave","door")
	for i in range(WHEELS.size()): add.call("wheel%d" % i,WHEELS[i]+Vector2(0,30),"Water wheel","It lets the river in." if not high() else "It drains the hall.","Raise" if not high() else "Lower","gear")
	if not has("t_husk"): add.call("husk",HUSK+Vector2(-70,10),"Drowned Husk","It has been down here too long.","Fight","sword")
	elif not has("t_seal1"): add.call("seal0",SEALS[0]+Vector2(0,30),"Sleeping seal","A bowl of black water.","Wake","tide")
	if not has("t_stalker"): add.call("stalker",STALKER+Vector2(40,60),"Silt Stalker","It moves like a current.","Fight","sword")
	elif not has("t_seal2"): add.call("seal1",SEALS[1]+Vector2(0,30),"Sleeping seal","A bowl of black water.","Wake","tide")
	if not has("t_chest"): add.call("chest",ISLET_CHEST+Vector2(14,26),"Dry chest","Somebody kept it above the water.","Open","pouch")
	if not has("t_awake"): add.call("pool",POOL+Vector2(0,44),"Still basin","The water does not move at all.","Approach","tide")
	elif not has("t_warden"): add.call("warden",POOL+Vector2(0,44),"Tide Warden","The water stands up.","Fight","sword")
	return list

## The glowing moss, remembered at every point of the grid it is asked about.
var moss_light: Dictionary = {}

func fixed_light(p: Vector2) -> Color:
	if moss_light.has(p): return moss_light[p]
	var sum = Color(0,0,0)
	for mote in MOTES:
		var u = 1.0-p.distance_squared_to(mote)/72900.0
		if u>0.0: sum += Color(.16,.52,.60)*(u*u)
	if fmod(p.x,30.0)==0.0 and fmod(p.y,30.0)==0.0: moss_light[p] = sum
	return sum

func _gather_lights(companion: Vector2, hero: Vector2) -> void:
	var beat = 1.0+.05*sin(clock*7.3)+.04*sin(clock*12.1)
	lights = [[companion,350.0*beat,Color(1.0,.62,.34)*.95],[hero,200.0,Color(.30,.34,.42)]]
	for i in range(2):
		if has("t_seal%d" % (i+1)): lights.append([SEALS[i],330.0,Color(.30,.75,.90)*.8])
	if seals()==2: lights.append([POOL,430.0,Color(.30,.70,.88)*(.7+.1*sin(clock*1.7))])

func _draw_murals(c: CanvasItem, view: Rect2) -> void:
	for mural in [["pourers",Vector2(690,120),182.0],["guard",Vector2(1080,120),182.0]]:
		if view.grow(200).has_point(mural[1]): part(c,mural[0],mural[1],mural[2],light(mural[1]+Vector2(0,20))*1.15)

func _draw_under(c: CanvasItem, view: Rect2, t: float, glow: Texture2D) -> void:
	var wall: Rect2 = PARTS.wall
	var low = 1.0-level
	var wide_view = view.grow(70)
	var points = PackedVector2Array()
	var uvs = PackedVector2Array()
	var colors = PackedColorArray()
	var index = PackedInt32Array()
	var sheet = Terrain.get_size()
	for area in SUNK+STAIRS:
		for x in range(int(area.position.x),int(area.end.x)):
			for y in range(int(area.position.y),int(area.end.y)):
				var cell = Rect2(Vector2(x,y)*CELL,Vector2(CELL,CELL))
				if not wide_view.intersects(cell): continue
				var tone = light(cell.get_center())
				var above = kind_at(cell.get_center()-Vector2(0,CELL))
				var kind = kind_at(cell.get_center())
				if kind=="s":
					# Broad steps, running down from whichever side is dry.
					var across = x>0 and (kind_at(cell.get_center()-Vector2(CELL,0)) in [".","l"]) and (kind_at(cell.get_center()+Vector2(CELL,0)) in [".","l"])
					for i in range(4):
						var strip = Rect2(cell.position+(Vector2(i*15,0) if across else Vector2(0,i*15)),Vector2(4,CELL) if across else Vector2(CELL,4))
						c.draw_rect(strip,Color(.13,.17,.20)*tone*1.4)
				elif above=="." and low>.02:
					# The face of the ledge, uncovered as the water falls.
					c.draw_texture_rect_region(TEX,Rect2(cell.position,Vector2(CELL,34)),Rect2(wall.position+Vector2(wall.size.x/3.0*(x%3),28),Vector2(wall.size.x/3.0,60)),tone*Color(.62,.72,.76)*Color(1,1,1,low))
					c.draw_rect(Rect2(cell.position,Vector2(CELL,3)),Color(.70,.78,.80,low)*tone)
				if level>.01:
					c.draw_rect(cell,Color(.03,.13,.18,.80*level))
					var src = Woodland.terrain_region(3).position+Vector2((x%2)*300.0+fposmod(t*7.0,26.0),(y%2)*300.0+8.0+7.0*sin(t*.5))
					var n = points.size()
					for corner in [Vector2.ZERO,Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
						points.append(cell.position+corner*CELL)
						uvs.append((src+corner*290.0)/sheet)
						colors.append(Color(tone.r*.9+.10,tone.g+.18,tone.b+.22,.66*level))
					index.append_array([n,n+1,n+2,n,n+2,n+3])
					if above==".": c.draw_line(cell.position+Vector2(0,4+sin(t*2.0+x)*2),cell.position+Vector2(CELL,4+sin(t*2.0+x+1)*2),Color(.80,.95,1.0,.40*level),2.5,true)
	if points.size()>0: RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),index,points,colors,uvs,PackedInt32Array(),PackedFloat32Array(),Terrain.get_rid())
	for area in RAFTS:
		for x in range(int(area.position.x),int(area.end.x)):
			for y in range(int(area.position.y),int(area.end.y)):
				var bob = (2.0*sin(t*1.7+y*.7)*level)+16.0*low
				var deck = Rect2(Vector2(x,y)*CELL+Vector2(1,3+bob),Vector2(CELL-2,CELL-7))
				if not view.grow(70).intersects(deck): continue
				var tone = light(deck.get_center())*(.62+.38*level)
				c.draw_rect(Rect2(deck.position+Vector2(0,5),deck.size),Color(.02,.05,.07,.75))
				for i in range(4):
					var plank = Rect2(deck.position+Vector2(0,i*deck.size.y/4),Vector2(deck.size.x,deck.size.y/4-1.5))
					c.draw_rect(plank,Color([.56,.50,.60,.53][i],[.40,.36,.43,.38][i],[.27,.24,.29,.25][i])*tone)
					c.draw_line(plank.position+Vector2(0,1),plank.position+Vector2(plank.size.x,1),Color(.80,.62,.44,.5)*tone,1.2)
				for side in [8.0,CELL-14.0]: c.draw_rect(Rect2(deck.position+Vector2(side,0),Vector2(5,deck.size.y)),Color(.27,.19,.14)*tone)
	for i in range(MOTES.size()):
		Woodland.glow(c,glow,MOTES[i],Vector2(120,90),Color(.30,.85,.90,.22+.05*sin(t*1.4+i)))
		for k in range(5): c.draw_circle(MOTES[i]+Vector2(sin(k*2.6+i)*18,cos(k*3.3+i)*10),2.0+k%2,Color(.55,.98,.95,.75+.2*sin(t*2.0+k+i)))

func _layers(hero: Vector2, actors: Dictionary) -> Array:
	var list = []
	for p in COLUMNS: list.append({"kind":"pillar","at":p})
	for p in WHEELS: list.append({"kind":"wheel","at":p})
	for i in range(2): list.append({"kind":"seal","at":SEALS[i],"on":has("t_seal%d" % (i+1))})
	list.append({"kind":"still","at":POOL})
	list.append({"kind":"box","at":ISLET_CHEST})
	if gate_open<1.0: list.append({"kind":"gate","at":Vector2(870,721)})
	if not has("t_husk"): list.append({"kind":"husk","at":HUSK})
	if not has("t_stalker"): list.append({"kind":"stalker","at":STALKER})
	if has("t_awake") and not has("t_warden"): list.append({"kind":"warden","at":WARDEN})
	if has("t_warden") and not has("t_stranger"): list.append({"kind":"person","at":GREY})
	list.append({"kind":"hero","at":hero})
	list.append({"kind":"companion","at":actors.companion})
	list.sort_custom(func(a,b): return a.at.y<b.at.y)
	return list

func _draw_item(c: CanvasItem, item: Dictionary, actors: Dictionary, t: float, glow: Texture2D) -> void:
	var p: Vector2 = item.at
	var lit = actor_light(p)
	var parent = Transform2D(0.0,origin)
	match item.kind:
		"wheel":
			var hub = p-Vector2(0,44)
			c.draw_rect(Rect2(p-Vector2(7,46),Vector2(14,48)),Color(.12,.13,.16))
			c.draw_rect(Rect2(p-Vector2(5,44),Vector2(10,45)),Color(.44,.46,.50)*lit)
			for ring in [[8.5,Color(.10,.08,.08)],[5.0,Color(.72,.50,.28)*lit]]:
				c.draw_arc(hub,25,0,TAU,40,ring[1],ring[0],true)
				for i in range(4):
					var spoke = Vector2.from_angle(spin+i*PI/4.0)*25
					c.draw_line(hub-spoke,hub+spoke,ring[1],ring[0]*.72,true)
			c.draw_circle(hub,6,Color(.92,.72,.42)*lit)
		"seal":
			part(c,"brazier",p,66.0,lit*Color(.72,.90,1.0))
			var bowl = p-Vector2(0,54)
			if item.on:
				Woodland.glow(c,glow,bowl-Vector2(0,14),Vector2(170,150),Color(.36,.82,1.0,.55+.08*sin(t*2.4)))
				for i in range(14):
					var u = fposmod(t*.42+i*.0714,1.0)
					c.draw_circle(bowl+Vector2(sin(t*2.6+i*2.2)*(17.0-9.0*u),-u*46),3.6*(1.0-u)+.8,Color(.70,.95,1.0,1.0-u))
			c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.24),origin+bowl))
			c.draw_circle(Vector2.ZERO,23,Color(.40,.84,.98) if item.on else Color(.05,.09,.13))
			c.draw_set_transform(origin)
		"still":
			part(c,"basin",p,120.0,lit*Color(.80,.95,1.05))
			c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.20),origin+p-Vector2(0,45)))
			c.draw_circle(Vector2.ZERO,47,Color(.22,.60,.74))
			c.draw_circle(Vector2.ZERO,38,Color(.42,.80,.92,.7))
			c.draw_set_transform(origin)
			Woodland.glow(c,glow,p-Vector2(0,48),Vector2(230,130),Color(.40,.85,1.0,.34+.06*sin(t*1.7)))
		"box": part(c,"chest",p,74.0,lit*(Color(.72,.72,.76) if has("t_chest") else Color.WHITE))
		"gate":
			var src: Rect2 = PARTS.door
			var tall = 146.0*(1.0-smoothstep(0.0,1.0,gate_open))
			var cut = src.size.y*(1.0-tall/146.0)
			if tall>1.0: c.draw_texture_rect_region(TEX,Rect2(780,721-tall,180,tall),Rect2(src.position+Vector2(0,cut),src.size-Vector2(0,cut)),light(p+Vector2(0,14))*Color(.86,1.0,1.08))
		"husk","stalker":
			var husk = item.kind=="husk"
			var eye = Rig.beast(c,"cinderback" if husk else "thornback",p,.34,-1 if husk else 1,Rig.beast_idle(t*.8),t,lit*(Color(.52,.78,.84) if husk else Color(.62,.92,.98)),parent)
			c.draw_set_transform(origin)
			Woodland.glow(c,glow,eye,Vector2.ONE*48.0,Color(.45,.95,1.0,.7+.2*sin(t*3)))
		"warden":
			var stare = Rig.beast(c,"sentinel",p,.58,-1,Rig.beast_idle(t*.7),t,lit*Color(.50,.82,.96),parent)
			c.draw_set_transform(origin)
			Woodland.glow(c,glow,p-Vector2(0,60),Vector2(330,260),Color(.30,.75,1.0,.32))
			Woodland.glow(c,glow,stare,Vector2.ONE*60.0,Color(.70,.98,1.0,.8))
		"person":
			c.draw_texture_rect_region(People,Rect2(p-Vector2(80,254)*.345,Vector2(160,264)*.345),Rect2(480,0,160,264),lit.lerp(Color(1.05,1.08,1.08),.55))
			Woodland.glow(c,glow,p+Vector2(-11,-18),Vector2(130,110),Color(.75,1.0,.92,.55+.05*sin(t*4)))
		_: super(c,item,actors,t,glow)
