extends RefCounted
## One continuous explorable district. Coordinates are world-space; camera
## only affects presentation. Encounters and pickups are optional interactions.
const Art = preload("res://scripts/art.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
const SIZE = Vector2(3200, 2000)
const SPAWN = Vector2(655, 780)
const SITES = [
	{"name":"Training arena","at":Vector2(400,550),"house":Vector2(307,405),"roof":Color("#856047"),"id":"arena","desc":"Practice drills without risking injuries."},
	{"name":"Research lab","at":Vector2(970,550),"house":Vector2(877,405),"roof":Color("#466c82"),"id":"lab","desc":"Study cores and unlock affinities."},
	{"name":"Sensei Ivara","at":Vector2(400,1120),"house":Vector2(307,975),"roof":Color("#827154"),"id":"mentor","desc":"Learn timed counters."},
	{"name":"Infirmary","at":Vector2(970,1120),"house":Vector2(877,975),"roof":Color("#507963"),"id":"heal","desc":"Restore vitality and treat injuries."}
]
const ENCOUNTERS = [
	{"id":"thorn_1","at":Vector2(1780,810),"name":"Thornback","kind":"Thornback"},
	{"id":"thorn_2","at":Vector2(2180,1350),"name":"Thornback","kind":"Thornback"},
	{"id":"thorn_3","at":Vector2(2720,1020),"name":"Thornback","kind":"Thornback"},
	{"id":"thorn_4","at":Vector2(1870,1550),"name":"Thornback","kind":"Thornback"},
	{"id":"sentinel","at":Vector2(2740,350),"name":"Ember Sentinel","kind":"Ember Sentinel"}
]
const PICKUPS = [
	{"id":"t1","at":Vector2(1515,685),"kind":"twig","name":"Weathered twig"},
	{"id":"h1","at":Vector2(1665,1130),"kind":"herb","name":"Wildleaf herb"},
	{"id":"t2","at":Vector2(1990,920),"kind":"twig","name":"Weathered twig"},
	{"id":"c1","at":Vector2(2300,565),"kind":"core","name":"Abandoned beast core"},
	{"id":"t3","at":Vector2(2400,1530),"kind":"twig","name":"Weathered twig"},
	{"id":"h2","at":Vector2(1980,1660),"kind":"herb","name":"Wildleaf herb"},
	{"id":"t4","at":Vector2(2890,1450),"kind":"twig","name":"Weathered twig"},
	{"id":"h3","at":Vector2(2940,680),"kind":"herb","name":"Wildleaf herb"},
	{"id":"coin1","at":Vector2(2560,1750),"kind":"coins","name":"Lost coin pouch"},
	{"id":"t5","at":Vector2(1810,400),"kind":"twig","name":"Weathered twig"},
	{"id":"h4","at":Vector2(2440,950),"kind":"herb","name":"Wildleaf herb"},
	{"id":"t6","at":Vector2(3080,1070),"kind":"twig","name":"Weathered twig"}
]
var trees: Array[Vector2] = []
var stones: Array[Vector2] = []
var blockers: Array[Rect2] = []
var defeated: Dictionary = {}
var clock: float = 0
var path_cells: Array[Vector2] = []
const TRAILS = [
	[Vector2(180,780),Vector2(655,780),Vector2(1100,850),Vector2(1510,850),Vector2(2180,850),Vector2(2980,850)],
	[Vector2(400,550),Vector2(400,1120)],
	[Vector2(970,550),Vector2(970,1120)],
	[Vector2(2180,430),Vector2(2180,1620)],
	[Vector2(2180,430),Vector2(2480,340),Vector2(2740,350)]
]
const PATH_WIDTHS = [68.0,48.0,48.0,45.0,40.0]


func _init() -> void:
	# Precompute paving cells once; exploration draw only visits visible tiles.
	var paving: Dictionary = {}
	for i in range(TRAILS.size()):
		var path = TRAILS[i]
		for j in range(path.size()-1):
			var a: Vector2=path[j]
			var b: Vector2=path[j+1]
			var radius: float=PATH_WIDTHS[i]*.5
			var box=Rect2(a.min(b),a.max(b)-a.min(b)).grow(radius+16)
			for x in range(floori(box.position.x/16),ceili(box.end.x/16)):
				for y in range(floori(box.position.y/16),ceili(box.end.y/16)):
					var cell=Vector2(x,y)*16
					var center=cell+Vector2(8,8)
					if center.distance_to(Geometry2D.get_closest_point_to_segment(center,a,b))<=radius:
						paving[cell]=true
	for cell in paving:
		path_cells.append(cell)
	for site in SITES:
		blockers.append(Rect2(site.house + Vector2(5,10),Vector2(176,112)))
	# Two river bank segments; the bridge is a real, passable gap.
	blockers.append(Rect2(1260,0,145,760))
	blockers.append(Rect2(1260,940,145,1060))
	var rng = RandomNumberGenerator.new()
	rng.seed = 81399
	for i in range(190):
		var p = Vector2(rng.randf_range(1480,3120),rng.randf_range(80,1910))
		# Open trails, clearings, and encounter locations remain readable.
		if absf(p.y-850)<80 or absf(p.x-2180)<85 or (p.distance_to(Vector2(2740,350))<245): continue
		var good = true
		for obj in PICKUPS+ENCOUNTERS:
			if p.distance_to(obj.at)<105: good = false
		for t in trees:
			if p.distance_to(t)<58: good = false
		if good:
			trees.append(p)
			blockers.append(Rect2(p-Vector2(15,18),Vector2(30,36)))
	for i in range(42):
		var p = Vector2(rng.randf_range(130,1170),rng.randf_range(100,1900))
		if absf(p.x-655)<155 or absf(p.y-780)<165 or absf(p.x-400)<105 or absf(p.x-970)<105: continue
		trees.append(p)
		blockers.append(Rect2(p-Vector2(12,14),Vector2(24,28)))
	for i in range(30):
		var p = Vector2(rng.randf_range(1500,3120),rng.randf_range(120,1900))
		if absf(p.y-850)<80 or absf(p.x-2180)<85: continue
		var good = true
		for obj in PICKUPS+ENCOUNTERS:
			if p.distance_to(obj.at)<80: good = false
		if good:
			stones.append(p)
			blockers.append(Rect2(p-Vector2(12,9),Vector2(24,18)))

func move(from: Vector2, motion: Vector2) -> Vector2:
	var p = from
	for axis in [0, 1]:
		var next = p
		next[axis] += motion[axis]
		next = next.clamp(Vector2(42,42), SIZE-Vector2(42,42))
		var clear = true
		for block in blockers:
			if block.grow(12).has_point(next):
				clear = false
				break
		if clear: p = next
	return p

func step(delta: float) -> void:
	clock += delta

func encounter_position(obj: Dictionary) -> Vector2:
	if obj.id=="sentinel": return obj.at
	return obj.at+Vector2(sin(clock*.57+obj.at.x)*36,cos(clock*.41+obj.at.y)*25)

func encounter_available(id: String) -> bool:
	return clock >= float(defeated.get(id,0.0))

func mark_encounter(id: String, won: bool) -> void:
	if not id.is_empty():
		defeated[id] = clock + (50.0 if won else 10.0)

func near(p: Vector2, inventory: Dictionary, stage: int) -> Dictionary:
	var best: Dictionary = {}
	var radius = 88.0
	for site in SITES:
		var d = p.distance_to(site.at)
		if d<radius:
			best = site.duplicate()
			best["type"] = "facility"
			radius = d
	for obj in PICKUPS:
		if inventory.has(obj.id): continue
		var d = p.distance_to(obj.at)
		if d<radius:
			best = obj.duplicate()
			best["type"] = "pickup"
			radius = d
	for obj in ENCOUNTERS:
		if not encounter_available(obj.id) or (obj.id=="sentinel" and stage>=4): continue
		var d = p.distance_to(encounter_position(obj))
		if d<radius:
			best = obj.duplicate()
			best["type"] = "encounter"
			radius = d
	return best

func camera(p: Vector2, viewport_size: Vector2 = Vector2(1280,720)) -> Vector2:
	return (p-viewport_size*.5).clamp(Vector2.ZERO,(SIZE-viewport_size).max(Vector2.ZERO))

func _tree(c: CanvasItem,p:Vector2,variant:int) -> void:
	c.draw_circle(p+Vector2(7,-2),25,Color(.025,.055,.035,.34))
	var index = 2 if variant==4 else variant%2
	Woodland.prop(c,index,p,126.0+float(variant)*9.0)

func _house(c:CanvasItem,site:Dictionary) -> void:
	var index = {"arena":4,"lab":5,"mentor":6,"heal":7}[site.id]
	var feet: Vector2=site.house+Vector2(93,125)
	c.draw_circle(feet-Vector2(0,16),76,Color(.02,.05,.035,.22))
	Woodland.prop(c,index,feet,175.0)

func _house_marker(c: CanvasItem,site: Dictionary) -> void:
	c.draw_circle(site.at,14,Color("#263a32"))
	c.draw_arc(site.at,13,0,TAU,32,Color("#d2b978"),2)
	c.draw_circle(site.at,4,Color("#e7c77d"))
	var label_rect=Rect2(site.at+Vector2(-102,23),Vector2(204,30))
	c.draw_rect(label_rect,Color(.025,.065,.055,.84))
	Art.centered(c,site.at+Vector2(0,46),site.name,18,Color("#f2e5c4"))

func _pickup(c:CanvasItem,obj:Dictionary,t:float) -> void:
	var p:Vector2=obj.at
	var pulse=0.5+0.5*sin(t*3.0+p.x)
	c.draw_circle(p,18+pulse*3,Color(.88,.77,.40,.08))
	if obj.kind=="twig":
		Art.line(c,p+Vector2(-11,6),p+Vector2(11,-8),Color("#b19561"),4)
		Art.line(c,p+Vector2(1,-3),p+Vector2(1,-12),Color("#a58d5d"),2)
	elif obj.kind=="herb":
		Art.line(c,p+Vector2(0,10),p+Vector2(0,-13),Color("#8ebf6d"),3)
		for i in [-1,1]:
			Art.poly(c,[p,p+Vector2(i*13,-13),p+Vector2(i*15,1)],Color("#a3c57b"))
	elif obj.kind=="core":
		Art.poly(c,[p+Vector2(0,-15),p+Vector2(11,-3),p+Vector2(0,13),p+Vector2(-11,-3)],Color("#e5a66b"))
		c.draw_circle(p+Vector2(-2,-4),4,Color("#fff0b9"))
	else:
		c.draw_circle(p,11,Color("#bb9f63"))
		c.draw_circle(p,7,Color("#e7c27b"))
	c.draw_circle(p+Vector2(0,-20-pulse*4),2,Color("#e8ce85"))

func _beast(c:CanvasItem,obj:Dictionary,t:float) -> void:
	var p:Vector2=encounter_position(obj)
	var boss=obj.kind=="Ember Sentinel"
	var h=140.0 if boss else 67.0
	c.draw_circle(p,35 if boss else 22,Color(.02,.04,.025,.45))
	Woodland.actor(c,11,p+Vector2(0,sin(t*3.5+p.x)*1.5),h,Color.WHITE if boss else Color("#b5c6a2"))
	c.draw_circle(p-Vector2(0,h+8),4,Color("#efb079"))

func draw(c:CanvasItem,cam:Vector2,hero:Vector2,t:float,looted:Dictionary,stage:int,bounds:Rect2=Rect2(0,0,1280,720)) -> void:
	var visible=Rect2(cam-Vector2(160,220),bounds.size+Vector2(320,440))
	c.draw_set_transform(bounds.position-cam)
	c.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("#263b2b"))
	var tile=Woodland.TILE
	for x in range(maxi(0,floori(cam.x/tile)-1),mini(17,ceili((cam.x+bounds.size.x)/tile)+1)):
		for y in range(maxi(0,floori(cam.y/tile)-1),mini(11,ceili((cam.y+bounds.size.y)/tile)+1)):
			var p=Vector2(x,y)*tile
			Woodland.terrain(c,0 if p.x<1260 else 1,Rect2(p,Vector2(tile,tile)),Color.WHITE.darkened(float((x*13+y*7)%5)*.018))
	for p in path_cells:
		if visible.has_point(p):
			Woodland.terrain_patch(c,2,Rect2(p,Vector2(16,16)))
	# River and stone bridge retain the precise existing collision gap.
	c.draw_rect(Rect2(1240,0,185,2000),Color("#544d3b"))
	for y in range(maxi(0,floori(cam.y/tile)-1),mini(11,ceili((cam.y+bounds.size.y)/tile)+1)):
		Woodland.terrain(c,3,Rect2(1260,y*tile,145,tile))
		for edge in [1254,1405]:
			c.draw_rect(Rect2(edge,y*tile,6,tile),Color("#837d5a"))
	for j in range(maxi(0,floori(cam.y/52)-1),mini(40,ceili((cam.y+bounds.size.y)/52)+1)):
		var p=Vector2(1271+(j*31)%79,j*52+fposmod(t*8,52))
		Art.line(c,p,p+Vector2(32,2),Color(.67,.83,.79,.24),2)
	var bridge=Rect2(1233,781,200,140)
	Woodland.terrain(c,2,bridge,Color("#dbd2c1"))
	for y in [781,915]:
		c.draw_rect(Rect2(1228,y,208,9),Color("#877b60"))
		c.draw_rect(Rect2(1228,y,208,3),Color("#b7ad8d"))
		for x in range(1230,1440,38):
			c.draw_rect(Rect2(x,y-6,11,16),Color("#9c9176"))
	# Landmark art is decorative; keep the existing spawn and routes walkable.
	Woodland.prop(c,9,Vector2(655,685),87)
	Woodland.prop(c,8,Vector2(2740,244),176)
	c.draw_arc(Vector2(2740,350),145,0,TAU,100,Color("#9e8053"),3)
	c.draw_arc(Vector2(2740,350),124,0,TAU,100,Color("#68674c"),2)
	for i in range(trees.size()):
		var p=trees[i]+Vector2(-29,5)
		if i%3==0 and visible.has_point(p):
			Woodland.prop(c,10,p,30.0+float(i%4)*5.0)
	for site in SITES:
		if visible.has_point(site.at) and site.house.y+125<hero.y: _house(c,site)
	for p in stones:
		if visible.has_point(p):
			Woodland.prop(c,3,p,34.0)
	for obj in PICKUPS:
		if visible.has_point(obj.at) and not looted.has(obj.id): _pickup(c,obj,t)
	for obj in ENCOUNTERS:
		if visible.has_point(obj.at) and encounter_available(obj.id) and not (obj.id=="sentinel" and stage>=4): _beast(c,obj,t)
	for i in range(trees.size()):
		if trees[i].y<hero.y and visible.has_point(trees[i]): _tree(c,trees[i],i%5)
	c.draw_set_transform(Vector2.ZERO)

func foreground(c:CanvasItem,cam:Vector2,hero:Vector2,bounds:Rect2=Rect2(0,0,1280,720)) -> void:
	var visible=Rect2(cam-Vector2(160,220),bounds.size+Vector2(320,440))
	c.draw_set_transform(bounds.position-cam)
	for site in SITES:
		if visible.has_point(site.at) and site.house.y+125>=hero.y: _house(c,site)
	for i in range(trees.size()):
		if trees[i].y>=hero.y and visible.has_point(trees[i]): _tree(c,trees[i],i%5)
	for site in SITES:
		if visible.has_point(site.at): _house_marker(c,site)
	c.draw_set_transform(Vector2.ZERO)
