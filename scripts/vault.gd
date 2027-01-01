extends RefCounted
## The buried vault behind the Sentinel: rooms, light and what can be used.
## Shares the movement interface of world.gd. Story flags live in Progress.
const Woodland = preload("res://scripts/woodland_art.gd")
const Rig = preload("res://scripts/sprite_rig.gd")
const Art = preload("res://scripts/art.gd")
const TEX = preload("res://assets/woodland/vault.webp")
const PARTS = preload("res://scripts/vault_atlas.gd").PARTS
const CELL = 60.0
const SIZE = Vector2(1620,1920)
const ENTRY = Vector2(810,1770)
const HERO_SCALE = .36
# Columns and rows of floor, in cells.
const ROOMS = [Rect2(8,4,11,7),Rect2(12,11,3,4),Rect2(5,15,17,7),Rect2(1,17,4,3),Rect2(22,17,4,3),Rect2(12,22,3,4),Rect2(10,26,7,5)]
const BRAZIERS = [Vector2(390,1250),Vector2(1230,1250),Vector2(390,985)]
const PILLARS = [Vector2(600,1130),Vector2(1020,1130),Vector2(560,560),Vector2(1060,560),Vector2(560,330),Vector2(1060,330)]
const LAMPS = [Vector2(650,1600),Vector2(970,1600)]
const SENTRY = Vector2(810,1000)
const BASIN = Vector2(810,470)
const CHEST = Vector2(130,1110)
const CAMP = Vector2(1450,1100)
const INNER_THORNS = Vector2(810,1450)
const SIDE_THORNS = Vector2(272,1180)
# A draught puts single flames out again; all three together hold. Tight on
# purpose: starting with the far brazier works, leaving it for last does not.
const FLAME_TIME = 4.6
const WATCHER = Vector2(205,1112)
const HOLLOW = Vector2(810,560)
const HOLLOW_LINE = 640.0
const DARK = Color(.075,.085,.125)
var clock: float = 0.0
var origin: Vector2 = Vector2.ZERO
var flames: Dictionary = {}
# Seconds since each set of thorns caught fire.
var burns: Dictionary = {}
var door: float = 0.0
var map_glow: float = 0.0
var marks: Dictionary = {}
var lights: Array = []

func grid() -> Vector2i: return Vector2i(27,32)
func entry() -> Vector2: return ENTRY
func title() -> String: return "THE BURIED VAULT"
func steps_at() -> Vector2: return Vector2(810,1838)
func dark() -> Color: return DARK
## Where the floor and walls come from. Places built of something else say so.
func stone_sheet() -> Texture2D: return TEX
func stone_part(name: String, _seed: int) -> Rect2: return PARTS[name]
## Floor that is always there, which is what the room is built from.
func paved(p: Vector2) -> bool: return floor_at(p)
## Extra shade for one floor cell; sunken places override it.
func cell_tone(_x: int, _y: int) -> Color: return Color.WHITE
## Conversation that starts by itself where the player is standing.
func ambush(hero: Vector2) -> String:
	return "hollow" if hollow_waits() and hero.y<HOLLOW_LINE else ""

func refresh() -> void:
	door = 1.0 if has("v_sentry") else 0.0
	map_glow = 1.0 if has("v_map") else 0.0

func floor_at(p: Vector2) -> bool:
	for room in ROOMS:
		if room.has_point(p/CELL): return true
	return false

func has(key: String) -> bool:
	return marks.get(key,false)==true

func blockers() -> Array[Rect2]:
	var list: Array[Rect2] = []
	for p in BRAZIERS: list.append(Rect2(p-Vector2(24,22),Vector2(48,28)))
	for p in PILLARS: list.append(Rect2(p-Vector2(24,24),Vector2(48,30)))
	list.append(Rect2(BASIN-Vector2(58,42),Vector2(116,48)))
	list.append(Rect2(CHEST-Vector2(36,34),Vector2(72,38)))
	list.append(Rect2(CAMP+Vector2(2,-42),Vector2(62,40)))
	if not has("v_thorn1"): list.append(Rect2(720,1405,180,45))
	if not has("v_thorn2"): list.append(Rect2(255,1020,45,180))
	if watcher_stands(): list.append(Rect2(165,1020,80,180))
	if not has("v_sentry"):
		list.append(Rect2(SENTRY-Vector2(62,44),Vector2(124,50)))
		list.append(Rect2(720,840,180,66))
	return list

func watcher_stands() -> bool:
	return not has("v_watch") and not has("v_chest")

## It rises when someone steps into the last room.
func hollow_waits() -> bool:
	return has("v_sentry") and not has("v_hollow") and not has("v_map")

func open_at(p: Vector2, solid: Array[Rect2]) -> bool:
	for corner in [Vector2(-13,-10),Vector2(13,-10),Vector2(-13,6),Vector2(13,6)]:
		if not floor_at(p+corner): return false
	for block in solid:
		if block.grow(11).has_point(p): return false
	return true

func advance_walk(from: Vector2, axis: Vector2, delta: float) -> Vector2:
	var left = clampf(delta,0.0,.15)
	var p = from
	var solid = blockers()
	while left>.00001:
		var dt = minf(left,1.0/60.0)
		for i in range(2):
			var next = p
			next[i] += axis[i]*282.0*dt
			if open_at(next,solid): p = next
		left -= dt
	return p

func surface(_p: Vector2) -> String:
	return "stone"

func camera(p: Vector2, view: Vector2) -> Vector2:
	# Free of the map's edge: beyond the walls there is only darkness.
	return p-view*.5

## Returns "lit" when the last flame joins, "out" when a draught wins.
func step(delta: float) -> String:
	clock += delta
	for key in burns: burns[key] += delta
	door = move_toward(door,1.0 if has("v_sentry") else 0.0,delta*.45)
	map_glow = move_toward(map_glow,1.0 if has("v_map") else 0.0,delta*.30)
	if has("v_lit"): return ""
	var event = ""
	for key in flames.keys():
		flames[key] -= delta
		if flames[key]<=0.0:
			flames.erase(key)
			event = "out"
	return event

func light_brazier(index: int) -> bool:
	if has("v_lit") or index<0 or index>=BRAZIERS.size(): return false
	flames[index] = FLAME_TIME
	return true

func all_lit() -> bool:
	return flames.size()==BRAZIERS.size()

func strength(index: int) -> float:
	if has("v_lit"): return 1.0
	return clampf(.30+.70*flames.get(index,0.0)/FLAME_TIME,0.0,1.0) if flames.has(index) else 0.0

func places() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var add = func(id,at,name,desc,verb,icon): list.append({"id":id,"type":"vault","at":at,"name":name,"desc":desc,"verb":verb,"icon":icon})
	add.call("exit",Vector2(810,1845),"Steps","Back up to the Wilds.","Leave","door")
	if not has("v_thorn1"): add.call("thorn1",Vector2(810,1490),"Dead thorns","Dry as paper.","Burn","ember")
	if not has("v_thorn2"): add.call("thorn2",Vector2(350,1130),"Dead thorns","Something glints behind them.","Burn","ember")
	elif watcher_stands(): add.call("watcher",WATCHER+Vector2(75,20),"Stone Watcher","It guards the chest behind it.","Fight","sword")
	elif not has("v_chest"): add.call("chest",CHEST+Vector2(48,24),"Iron-bound chest","Untouched for a very long time.","Open","pouch")
	if not has("v_lit"):
		for i in range(BRAZIERS.size()):
			if not flames.has(i): add.call("brazier%d" % i,BRAZIERS[i]+Vector2(0,24),"Cold brazier","A draught moves through the hall.","Light","ember")
	elif not has("v_sentry"): add.call("sentry",SENTRY+Vector2(0,50),"Vault Sentry","It is awake, and it is waiting.","Fight","sword")
	add.call("mural1",Vector2(600,935),"Carved wall","People, jars and sleeping beasts.","Look","door")
	add.call("mural2",Vector2(1080,935),"Carved wall","A serpent around a door.","Look","door")
	add.call("camp",CAMP+Vector2(-40,24),"Someone's camp","This isn't old.","Search","pouch")
	if has("v_hollow") and not has("v_map"): add.call("basin",BASIN+Vector2(0,44),"Empty basin","Scorched, a very long time ago.","Offer fire","ember")
	return list

func near(p: Vector2, _looted: Dictionary = {}, _stage: int = 0) -> Dictionary:
	var best = {}
	var reach = 84.0
	for place in places():
		var d = p.distance_to(place.at)
		if d<reach:
			reach = d
			best = place
	return best

# --- Light -------------------------------------------------------------------
func _gather_lights(companion: Vector2, hero: Vector2) -> void:
	var beat = 1.0+.05*sin(clock*7.3)+.04*sin(clock*12.1)
	lights = [[companion,360.0*beat,Color(1.0,.62,.34)*1.05],[hero,200.0,Color(.30,.32,.40)]]
	for i in range(BRAZIERS.size()):
		var s = strength(i)
		if s>0.0: lights.append([BRAZIERS[i],(260.0+170.0*s)*beat,Color(1.0,.60,.30)*s])
	if has("v_thorn1"):
		for p in LAMPS: lights.append([p,230.0*beat,Color(.9,.52,.26)*.7])
	if map_glow>0.0:
		lights.append([BASIN,560.0*map_glow,Color(1.0,.66,.34)*map_glow])
		lights.append([Vector2(810,250),420.0*map_glow,Color(.9,.62,.36)*map_glow])
	for key in burns:
		if burns[key]<1.6: lights.append([INNER_THORNS if key=="v_thorn1" else SIDE_THORNS,420.0,Color(1.0,.55,.22)*(1.0-burns[key]/1.6)*1.4])

## Light that never changes, for places that have some.
func fixed_light(_p: Vector2) -> Color: return Color(0,0,0)

func light(p: Vector2) -> Color:
	var sum = dark()+fixed_light(p)
	for lamp in lights:
		var u = 1.0-p.distance_squared_to(lamp[0])/(lamp[1]*lamp[1])
		if u>0.0: sum += lamp[2]*(u*u)
	# Bright spots keep their colour instead of clipping toward green.
	var peak = maxf(sum.r,maxf(sum.g,sum.b))
	if peak>.85: sum *= (.85+(1.0-exp(-(peak-.85)))*.32)/peak
	return Color(sum.r,sum.g,sum.b)

func actor_light(p: Vector2) -> Color:
	var l = light(p)
	return Color(clampf(l.r*1.1,.34,1.15),clampf(l.g*1.1,.35,1.12),clampf(l.b*1.15,.42,1.12))

# --- Drawing -----------------------------------------------------------------
static func part(c: CanvasItem, name: String, feet: Vector2, width: float, tint: Color = Color.WHITE) -> void:
	var src: Rect2 = PARTS[name]
	var size = src.size*(width/src.size.x)
	c.draw_texture_rect_region(TEX,Rect2(feet-Vector2(size.x*.5,size.y),size),src,tint)

static func flame(c: CanvasItem, glow: Texture2D, p: Vector2, size: float, t: float) -> void:
	Woodland.glow(c,glow,p-Vector2(0,size*.5),Vector2(size*4.6,size*4.2),Color(1,.52,.18,.50))
	if size<3.0: return
	# Teardrops: round below, drawn to a flickering tip.
	for layer in range(3):
		var wide = size*[.44,.30,.16][layer]
		var tall = size*[1.40,1.00,.58][layer]
		var points = PackedVector2Array()
		for i in range(1,18):
			var side = 1.0 if i<=9 else -1.0
			var u = i/9.0 if i<=9 else (18-i)/9.0
			var lick = sin(t*(7.0+layer*2.0)+u*4.0+p.x)*size*.11*u*u
			points.append(p+Vector2(side*wide*sin(PI*pow(u,.62))+lick,-tall*u+size*.06))
		c.draw_colored_polygon(points,[Color(.95,.32,.08,.92),Color(1,.62,.18,.95),Color(1,.93,.62)][layer])

static func thorn_wall(c: CanvasItem, glow: Texture2D, feet: Vector2, width: float, age: float, tint: Color, t: float) -> void:
	# age<0 is a standing thicket; from 0 it burns away over a second and a half.
	if age>=1.6: return
	var gone = clampf(age/1.5,0.0,1.0)
	var src: Rect2 = PARTS.thorns
	var tall = src.size.y*(width/src.size.x)
	var keep = 1.0-gone
	if keep>0.0:
		# Burns from the top down, with a glowing edge.
		var cut = Rect2(src.position+Vector2(0,src.size.y*gone),Vector2(src.size.x,src.size.y*keep))
		c.draw_texture_rect_region(TEX,Rect2(feet-Vector2(width*.5,tall*keep),Vector2(width,tall*keep)),cut,tint.lerp(Color(1.9,.8,.35),smoothstep(0.0,.25,age) if age>=0 else 0.0))
	if age<0: return
	for i in range(7): flame(c,glow,feet+Vector2((i/6.0-.5)*width*.9,-tall*keep*(.45+.5*fposmod(i*.618,1.0))+8),(26.0+i%3*9)*sin(clampf(age/1.6,0,1)*PI),t+i)
	for i in range(22):
		var u = fposmod(t*.9+i*.618,1.0)
		c.draw_circle(feet+Vector2(sin(i*4.1+t)*width*.5,-u*150),2.2*(1.0-u)+.5,Color(1,.65,.28,(1.0-u)*sin(clampf(age/1.6,0,1)*PI)))

func shadow_size(item: Dictionary) -> float:
	return {"brazier":58.0,"pillar":76.0,"sentry":130.0,"watcher":110.0,"hollow":100.0,"hero":50.0,"companion":34.0,"basin":130.0,"chest":82.0,"wheel":56.0,"seal":60.0,"warden":180.0,"person":54.0}.get(item.kind,0.0)

## Whatever hangs between the room and the player.
func _draw_over(_c: CanvasItem, _view: Rect2, _t: float, _glow: Texture2D) -> void: pass

func draw(c: CanvasItem, cam: Vector2, hero: Vector2, t: float, bounds: Rect2, actors: Dictionary, glow: Texture2D, shade: Texture2D) -> void:
	c.draw_rect(bounds,Color("#06070b"))
	origin = bounds.position-cam
	_gather_lights(actors.companion,hero)
	c.draw_set_transform(origin)
	var view = Rect2(cam,bounds.size)
	# Lamps that cannot reach the screen cost nothing.
	lights = lights.filter(func(lamp): return view.grow(lamp[1]).has_point(lamp[0]))
	_draw_stone(c,view)
	_draw_walls(c,view)
	_draw_under(c,view,t,glow)
	# Steps up to the surface, with a little daylight on them.
	var out = steps_at()
	for i in range(4): c.draw_rect(Rect2(out.x-60,out.y+i*8,120,6),Color(.42,.46,.52)*(.5+.18*i))
	Woodland.glow(c,glow,out+Vector2(0,12),Vector2(300,150),Color(.62,.76,.90,.26))
	var layers = _layers(hero,actors)
	for item in layers:
		var wide = shadow_size(item)
		if wide>0.0: Woodland.shadow(c,shade,item.at+Vector2(2,1),Vector2(wide,wide*.36),.85)
	if not actors.focus.is_empty():
		c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.42),origin+actors.focus.at))
		c.draw_arc(Vector2.ZERO,24+3*sin(t*4.5),0,TAU,40,Color(1,.88,.63,.75),3,true)
		c.draw_set_transform(origin)
	for item in layers: _draw_item(c,item,actors,t,glow)
	_draw_over(c,view,t,glow)
	for i in range(26):
		var p = view.position+Vector2(fposmod(i*197.0+t*9.0-view.position.x,view.size.x),fposmod(i*131.0-t*6.0-view.position.y,view.size.y))
		if floor_at(p): c.draw_circle(p,1.2,Color(light(p),.40))
	c.draw_set_transform(Vector2.ZERO)

# The rooms never change, so their mesh and edges are built once. Each frame
# only relights the corners that are on screen.
var plan: Dictionary = {}

func _make_plan() -> void:
	var points = PackedVector2Array()
	var uvs = PackedVector2Array()
	var index = PackedInt32Array()
	var shades = []
	var owners = PackedInt32Array()
	var corners = PackedVector2Array()
	var known = {}
	var edges = []
	var src: Rect2 = stone_part("floor",0)
	var third = src.size/3.0
	for x in range(grid().x):
		for y in range(grid().y):
			var mid = (Vector2(x,y)+Vector2(.5,.5))*CELL
			if not paved(mid): continue
			var n = points.size()
			for corner in [Vector2.ZERO,Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var at = Vector2(x,y)+corner
				if not known.has(at):
					known[at] = corners.size()
					corners.append(at*CELL)
				points.append(at*CELL)
				owners.append(known[at])
				uvs.append((src.position+(Vector2(x%3,y%3)+corner)*third)/stone_sheet().get_size())
			index.append_array([n,n+1,n+2,n,n+2,n+3])
			shades.append(cell_tone(x,y))
			var open = [paved(mid-Vector2(0,CELL)),paved(mid-Vector2(CELL,0)),paved(mid+Vector2(CELL,0)),paved(mid+Vector2(0,CELL))]
			if false in open: edges.append([mid,Vector2(x,y)*CELL,x%3,open])
	plan = {"points":points,"uvs":uvs,"index":index,"shades":shades,"owners":owners,"corners":corners,"edges":edges}

# A place with many lamps can light its floor on every other frame. The light
# moves too slowly for anyone to see it, and a phone does half the work.
var rests: bool = false
var held: PackedColorArray = PackedColorArray()
var held_view: Rect2 = Rect2()

func _draw_stone(c: CanvasItem, view: Rect2) -> void:
	if plan.is_empty(): _make_plan()
	if rests and held_view.encloses(view):
		held_view = Rect2()
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),plan.index,plan.points,held,plan.uvs,PackedInt32Array(),PackedFloat32Array(),stone_sheet().get_rid())
		return
	var near_view = view.grow(CELL)
	var lit = PackedColorArray()
	for corner in plan.corners: lit.append(light(corner) if near_view.has_point(corner) else Color.BLACK)
	var colors = PackedColorArray()
	var owners: PackedInt32Array = plan.owners
	var n = 0
	for shade in plan.shades:
		for k in range(4): colors.append(lit[owners[n+k]]*shade)
		n += 4
	held = colors
	held_view = view.grow(CELL*.5)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),plan.index,plan.points,colors,plan.uvs,PackedInt32Array(),PackedFloat32Array(),stone_sheet().get_rid())

func _draw_walls(c: CanvasItem, view: Rect2) -> void:
	var near_view = view.grow(140)
	for edge in plan.edges:
		var mid: Vector2 = edge[0]
		if not near_view.has_point(mid): continue
		var top: Vector2 = edge[1]
		var tone = light(mid)
		if not edge[3][0]:
			var src: Rect2 = stone_part("wall",int(top.x/CELL/3.0)*7+int(top.y/CELL))
			var third = src.size.x/3.0
			c.draw_texture_rect_region(stone_sheet(),Rect2(top-Vector2(0,104),Vector2(CELL,104)),Rect2(src.position+Vector2(third*edge[2],0),Vector2(third,src.size.y)),tone*Color(.95,.95,1.0))
			c.draw_rect(Rect2(top,Vector2(CELL,12)),Color(0,0,0,.30))
		for side in range(1,4):
			if edge[3][side]: continue
			var strip = Rect2(top-Vector2(14,0),Vector2(14,CELL)) if side==1 else Rect2(top+Vector2(CELL,0),Vector2(14,CELL)) if side==2 else Rect2(top+Vector2(0,CELL),Vector2(CELL,16))
			c.draw_rect(strip,Color(.40,.42,.48)*tone)
			c.draw_rect(strip.grow(-4) if side<3 else strip.grow_individual(0,-9,0,0),Color(.20,.21,.26)*tone)
	_draw_murals(c,view)

func _draw_murals(c: CanvasItem, view: Rect2) -> void:
	for mural in [["pourers",Vector2(600,900),182.0],["guard",Vector2(1080,900),182.0],["relief",Vector2(810,240),252.0]]:
		if view.grow(200).has_point(mural[1]): part(c,mural[0],mural[1],mural[2],light(mural[1]+Vector2(0,20))*1.15)

func _draw_under(c: CanvasItem, _view: Rect2, t: float, _glow: Texture2D) -> void:
	_draw_map_lines(c,t)

## Fire runs from the basin along the floor and wakes the carving.
func _draw_map_lines(c: CanvasItem, t: float) -> void:
	if map_glow<=0.0: return
	var col = Color(1,.66,.28)
	for s in [-1.0,1.0]:
		var path = [BASIN+Vector2(60*s,-10),Vector2(810+190*s,470),Vector2(810+300*s,400),Vector2(810+300*s,262),Vector2(810+130*s,262)]
		var reach = clampf(map_glow*1.7,0.0,1.0)*4.0
		for i in range(4):
			var u = clampf(reach-i,0.0,1.0)
			if u<=0.0: continue
			var b = path[i].lerp(path[i+1],u)
			c.draw_line(path[i],b,Color(col,.30),13,true)
			c.draw_line(path[i],b,Color(1,.90,.62,.80+.15*sin(t*6+i)),3.5,true)
	var wake = smoothstep(.55,1.0,map_glow)
	if wake>0.0: part(c,"relief_lines",Vector2(810,240),252.0,Color(1.0,.74,.38,wake*(.85+.15*sin(t*3.0))))

func _layers(hero: Vector2, actors: Dictionary) -> Array:
	var list = []
	for i in range(BRAZIERS.size()): list.append({"kind":"brazier","at":BRAZIERS[i],"i":i})
	for p in PILLARS: list.append({"kind":"pillar","at":p})
	if has("v_thorn1"): for p in LAMPS: list.append({"kind":"brazier","at":p,"i":-1})
	else: for p in LAMPS: list.append({"kind":"brazier","at":p,"i":-2})
	list.append({"kind":"basin","at":BASIN})
	list.append({"kind":"chest","at":CHEST})
	list.append({"kind":"camp","at":CAMP})
	if door<1.0: list.append({"kind":"door","at":Vector2(810,901)})
	if not has("v_sentry"): list.append({"kind":"sentry","at":SENTRY})
	if watcher_stands(): list.append({"kind":"watcher","at":WATCHER})
	if hollow_waits(): list.append({"kind":"hollow","at":HOLLOW})
	for pair in [["v_thorn1",INNER_THORNS,196.0],["v_thorn2",SIDE_THORNS,150.0]]:
		if not has(pair[0]) or burns.get(pair[0],9.0)<1.6: list.append({"kind":"thorns","at":pair[1],"key":pair[0],"wide":pair[2]})
	list.append({"kind":"hero","at":hero})
	list.append({"kind":"companion","at":actors.companion})
	list.sort_custom(func(a,b): return a.at.y<b.at.y)
	return list

func _draw_item(c: CanvasItem, item: Dictionary, actors: Dictionary, t: float, glow: Texture2D) -> void:
	var p: Vector2 = item.at
	var tone = light(p+Vector2(0,14))
	var lit = actor_light(p)
	var parent = Transform2D(0.0,origin)
	match item.kind:
		"brazier":
			var small = item.i<0
			part(c,"brazier",p,48.0 if small else 66.0,lit)
			var s = strength(item.i) if not small else (.6 if item.i==-1 else 0.0)
			if s>0.0: flame(c,glow,p-Vector2(0,40 if small else 55),(20.0 if small else 34.0)*(.45+.55*s),t+p.x)
		"pillar": part(c,"pillar",p,70.0,tone*1.08)
		"basin":
			part(c,"basin",p,120.0,lit)
			if map_glow>0.0: for i in range(5): flame(c,glow,p+Vector2((i-2)*20,-44),25.0*minf(1.0,map_glow*3.0)*(1.0-.12*absf(i-2)),t+i)
		"chest": part(c,"chest",p,74.0,lit*(Color(.72,.72,.76) if has("v_chest") else Color.WHITE))
		"camp": part(c,"camp",p,168.0,lit)
		"door":
			# Slides up into the wall.
			var src: Rect2 = PARTS.door
			var tall = 146.0*(1.0-smoothstep(0.0,1.0,door))
			var cut = src.size.y*(1.0-tall/146.0)
			c.draw_texture_rect_region(TEX,Rect2(720,901-tall,180,tall) if door>0.0 else Rect2(720,755,180,146),Rect2(src.position+Vector2(0,cut),src.size-Vector2(0,cut)),tone*1.05)
		"thorns": thorn_wall(c,glow,p,item.wide,burns.get(item.key,-1.0),lit,t)
		"sentry":
			var awake = has("v_lit")
			var eye = Rig.beast(c,"construct",p,.42,-1,Rig.beast_idle(t) if awake else Rig.beast_pose(),t if awake else 0.0,lit*(Color(.80,.90,1.05) if awake else Color(.62,.66,.74)),parent)
			c.draw_set_transform(origin)
			if awake: Woodland.glow(c,glow,eye,Vector2.ONE*70.0,Color(.45,.80,1.0,.75+.2*sin(t*5)))
		"watcher":
			var up = has("v_thorn2")
			var look = Rig.beast(c,"construct",p,.36,1,Rig.beast_idle(t) if up else Rig.beast_pose(),t if up else 0.0,lit*(Color(.80,.90,1.05) if up else Color(.62,.66,.74)),parent)
			c.draw_set_transform(origin)
			if up: Woodland.glow(c,glow,look,Vector2.ONE*58.0,Color(.45,.80,1.0,.75+.2*sin(t*5)))
		"hollow":
			var stare = Rig.beast(c,"thornback",p,.36,-1,Rig.beast_idle(t*.5),t*.5,lit*Color(.50,.46,.66),parent)
			c.draw_set_transform(origin)
			Woodland.glow(c,glow,stare,Vector2.ONE*46.0,Color(.68,.52,1.0,.6+.3*sin(t*2.0)))
		"hero":
			var phase = Woodland.gait_phase(actors.walk_time)
			if absf(actors.direction.x)>absf(actors.direction.y):
				Rig.hero(c,p,HERO_SCALE,signf(actors.direction.x),Rig.walk_pose(phase,t) if actors.moving else Rig.idle_pose(t),t,lit,parent)
			else: Rig.hero_front(c,p,HERO_SCALE,actors.direction.y<0,actors.moving,phase,t,lit,parent)
			c.draw_set_transform(origin)
		"companion":
			Woodland.glow(c,glow,p-Vector2(0,16),Vector2(190,150),Color(1,.55,.22,.30+.05*sin(t*6.0)))
			Rig.snake(c,p+Vector2(0,4),.27,actors.facing,true,t,2.0 if actors.moving else 1.0,0.0,Color(1.15,1.05,.95),parent)
			c.draw_set_transform(origin)

## The hall as a backdrop for fights, lit by its own braziers.
static func arena(c: CanvasItem, bounds: Rect2, t: float, glow: Texture2D, wet: bool = false) -> void:
	var cast = Color(.72,.98,1.10) if wet else Color.WHITE
	c.draw_rect(bounds,Color("#090b11"))
	var src: Rect2 = PARTS.wall
	var size = Vector2(384,240)
	var left = bounds.position.x-fposmod(bounds.position.x,size.x)
	for i in range(ceili(bounds.size.x/size.x)+2):
		for row in range(3):
			var at = Vector2(left+(i-1)*size.x+row%2*150,430-size.y*(row+1)+row*36)
			var fade = [1.0,.60,.32][row]
			c.draw_texture_rect_region(TEX,Rect2(at,size),src if row==0 else Rect2(src.position+Vector2(0,24),src.size-Vector2(0,24)),Color(.50,.52,.60)*fade*cast)
	var stone: Rect2 = PARTS.floor
	for row in range(6):
		# Rows deepen toward the viewer, like real flagstones would.
		var y = 430.0+[0,34,78,134,204,290][row]
		var tall = [34,44,56,70,86,110][row]
		var wide = 220.0+row*46.0
		var start = 640.0-wide*8.0-row*31.0
		for i in range(18): 
			var tile = Rect2(start+i*wide,y,wide,tall)
			if tile.intersects(bounds.grow(60)): c.draw_texture_rect_region(TEX,tile,Rect2(stone.position+Vector2(0,stone.size.y/4*(row%4)),Vector2(stone.size.x,stone.size.y/4)),Color(.66,.67,.74)*(.72+.07*row)*cast)
	c.draw_rect(Rect2(bounds.position.x-30,424,bounds.size.x+60,16),Color(0,0,0,.45))
	for x in [250.0,1030.0]: part(c,"guard" if x>640 else "pourers",Vector2(x,430),384.0,Color(.62,.62,.68))
	for x in [30.0,640.0,1250.0]:
		part(c,"pillar",Vector2(x,452),138.0,Color(.60,.61,.68))
	if wet:
		_arena_water(c,bounds,t,glow)
		return
	for x in [150.0,1130.0]:
		Woodland.glow(c,glow,Vector2(x,330),Vector2(760,560),Color(1,.52,.20,.34+.03*sin(t*7.0+x)))
		part(c,"brazier",Vector2(x,470),92.0,Color(1.0,.92,.86))
		flame(c,glow,Vector2(x,394),50.0,t+x)

## Falling water, cold light and a shallow flood across the floor.
static func _arena_water(c: CanvasItem, bounds: Rect2, t: float, glow: Texture2D) -> void:
	for x in [150.0,1130.0]:
		Woodland.glow(c,glow,Vector2(x,330),Vector2(700,560),Color(.25,.75,.95,.30+.03*sin(t*2.0+x)))
		for i in range(16):
			var lane = x-52+i*7
			c.draw_rect(Rect2(lane,bounds.position.y,5,436-bounds.position.y),Color(.42,.78,.92,.16+.10*sin(i*2.3)))
			var drop = fposmod(t*520.0+i*137.0,436.0-bounds.position.y)
			c.draw_rect(Rect2(lane+1,bounds.position.y+drop,2,54),Color(.88,.98,1.0,.55))
		Woodland.glow(c,glow,Vector2(x,440),Vector2(260,80),Color(.80,.96,1.0,.55))
	c.draw_rect(Rect2(bounds.position.x,440,bounds.size.x,bounds.end.y-440),Color(.08,.34,.44,.34))
	for i in range(54):
		var y = 452.0+i*i*.10
		var x = bounds.position.x+fposmod(i*211.0+t*(10.0+i%5*7.0)*(1.0 if i%2 else -1.0),bounds.size.x)
		var wide = 26.0+i%6*14.0+y*.05
		c.draw_line(Vector2(x,y),Vector2(x+wide,y+sin(t+i)*1.5),Color(.72,.94,1.0,.16+.12*sin(t*1.6+i*1.3)),1.6,true)
