extends RefCounted
## One continuous explorable district. Coordinates are world-space; camera
## only affects presentation. Encounters and pickups are optional interactions.
const Art = preload("res://scripts/art.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
const Batches = preload("res://scripts/woodland_batches.gd")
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
	{"id":"thorn_3","at":Vector2(2720,1020),"name":"Cinderback","kind":"Cinderback","desc":"Drops a Fire core."},
	{"id":"thorn_4","at":Vector2(1870,1550),"name":"Thornback","kind":"Thornback"},
	{"id":"sentinel","at":Vector2(2740,350),"name":"Ember Sentinel","kind":"Ember Sentinel"}
]
const PICKUPS = [
	{"id":"t1","at":Vector2(1515,685),"kind":"twig","name":"Weathered twig"},
	{"id":"h1","at":Vector2(1665,1130),"kind":"herb","name":"Wildleaf herb"},
	{"id":"t2","at":Vector2(1990,920),"kind":"twig","name":"Weathered twig"},
	{"id":"c1","at":Vector2(2300,565),"kind":"core","name":"Abandoned Fire core"},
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
var path_cover: Dictionary = {}
var bank_cover: Dictionary = {}
var water_cover: Dictionary = {}
var furnishings: Array[Dictionary] = []
var undergrowth: Array[Dictionary] = []
var ground_shadow = Woodland.shadow_texture()
var ground_batches: Batches
var shadow_batches: Batches
var detail_batches: Batches
var depth_layers: Array[Dictionary] = []
var collision_cache: Array[Rect2] = []
const CELL_CORNERS = [Vector2.ZERO,Vector2(16,0),Vector2(16,16),Vector2(0,16)]
const TRAILS = [
	[Vector2(180,780),Vector2(320,795),Vector2(490,770),Vector2(655,780),Vector2(830,800),Vector2(1000,839),Vector2(1170,850),Vector2(1510,850),Vector2(1675,863),Vector2(1930,837),Vector2(2180,850),Vector2(2390,865),Vector2(2630,837),Vector2(2810,865),Vector2(2980,850)],
	[Vector2(400,550),Vector2(387,655),Vector2(409,815),Vector2(391,975),Vector2(400,1120)],
	[Vector2(970,550),Vector2(986,690),Vector2(966,843),Vector2(982,986),Vector2(970,1120)],
	[Vector2(2180,430),Vector2(2169,612),Vector2(2194,735),Vector2(2180,850),Vector2(2160,1120),Vector2(2198,1350),Vector2(2180,1620)],
	[Vector2(2180,430),Vector2(2290,393),Vector2(2480,340),Vector2(2600,353),Vector2(2740,350)]
]
const PATH_WIDTHS = [68.0,48.0,48.0,45.0,40.0]


# Smooth alpha at every shared corner eliminates hard 16-unit stair steps.
# Coarse curves are visual only; collision, site and quest positions are stable.
func _path_alpha(p: Vector2) -> float:
	var edge = sin(p.x*.087+p.y*.031)*4.0+sin(p.y*.118-p.x*.04)*3.0
	var cover = 0.0
	for i in range(TRAILS.size()):
		var path = TRAILS[i]
		for j in range(path.size()-1):
			var distance=p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[j],path[j+1]))
			var radius:float=PATH_WIDTHS[i]*.5+edge
			cover=maxf(cover,1.0-smoothstep(radius-9.0,radius+11.0,distance))
	return cover

func _river_alpha(p:Vector2) -> Vector2:
	# Wavy visual shoreline, staying within a few units of the real collision.
	var left=1260.0+sin(p.y*.018)*7.0+sin(p.y*.071)*3.0
	var right=1405.0+sin(p.y*.014+.7)*7.0+sin(p.y*.061)*3.0
	var water=smoothstep(left-3.0,left+6.0,p.x)*(1.0-smoothstep(right-6.0,right+3.0,p.x))
	var shore=1.0-smoothstep(5.0,24.0,minf(absf(p.x-left),absf(p.x-right)))
	return Vector2(shore,water)

func _init() -> void:
	var candidates: Dictionary = {}
	for i in range(TRAILS.size()):
		var path=TRAILS[i]
		for j in range(path.size()-1):
			var a: Vector2=path[j]
			var b: Vector2=path[j+1]
			var box=Rect2(a.min(b),a.max(b)-a.min(b)).grow(PATH_WIDTHS[i]*.5+40)
			for x in range(floori(box.position.x/16),ceili(box.end.x/16)):
				for y in range(floori(box.position.y/16),ceili(box.end.y/16)):
					candidates[Vector2(x,y)*16]=true
	for cell in candidates:
		var cover=PackedFloat32Array()
		for corner in CELL_CORNERS:
			cover.append(_path_alpha(cell+corner))
		if cover[0]+cover[1]+cover[2]+cover[3]>.002:
			path_cells.append(cell)
			path_cover[cell]=cover
	for x in range(76,91):
		for y in range(125):
			var cell=Vector2(x,y)*16
			var banks=PackedFloat32Array()
			var waters=PackedFloat32Array()
			for corner in CELL_CORNERS:
				var alpha=_river_alpha(cell+corner)
				banks.append(alpha.x)
				waters.append(alpha.y)
			if banks[0]+banks[1]+banks[2]+banks[3]>.002: bank_cover[cell]=banks
			if waters[0]+waters[1]+waters[2]+waters[3]>.002: water_cover[cell]=waters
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

	# Shared depth order fixes overlapping cottages, rocks and trunks.
	for i in range(trees.size()):
		furnishings.append({"kind":"tree","at":trees[i],"variant":i%7})
	for p in stones:
		furnishings.append({"kind":"stone","at":p})
	for site in SITES:
		furnishings.append({"kind":"house","at":site.house+Vector2(93,125),"site":site})
	furnishings.append({"kind":"fountain","at":Vector2(655,685)})
	furnishings.append({"kind":"ruins","at":Vector2(2740,244)})
	furnishings.sort_custom(func(a,b): return a.at.y<b.at.y)
	# Low nonblocking vegetation fills empty grass without modifying the
	# deterministic gameplay terrain, encounters or any saved coordinates.
	var decoration_rng=RandomNumberGenerator.new()
	decoration_rng.seed=48371
	for i in range(180):
		var p=Vector2(decoration_rng.randf_range(70,3130),decoration_rng.randf_range(55,1940))
		if p.x>1216 and p.x<1450: continue
		if _path_alpha(p)>.04: continue
		var clear=true
		for obj in PICKUPS+ENCOUNTERS+SITES:
			if p.distance_to(obj.at)<95: clear=false
		for site in SITES:
			if Rect2(site.house-Vector2(20,60),Vector2(226,210)).has_point(p): clear=false
		if p.distance_to(SPAWN)<100: clear=false
		if clear:
			undergrowth.append({"at":p,"index":10 if i%5 else 3,"height":decoration_rng.randf_range(20,36)})
	for i in range(24):
		var y=80.0+i*80.0
		if y>710.0 and y<980.0: continue
		for x in [1226.0,1439.0]:
			undergrowth.append({"at":Vector2(x+decoration_rng.randf_range(-9,9),y+decoration_rng.randf_range(-15,15)),"index":10 if i%4 else 3,"height":decoration_rng.randf_range(19,33)})

	# Cache grown bounds; art batches remain static for this district.
	for block in blockers:
		collision_cache.append(block.grow(12))
	_build_art_batches()

func _build_art_batches() -> void:
	ground_batches=Batches.new(Woodland.TERRAIN)
	var tile=320.0
	for x in range(10):
		for y in range(7):
			var p=Vector2(x,y)*tile
			var dest=Rect2(p,Vector2(tile,tile))
			ground_batches.add(dest,Woodland.terrain_region(0 if p.x<1260 else 1),Color.WHITE.darkened(float((x*13+y*7)%7)*.012))
	# The chunk width is divisible by both 320 and 16: neighboring ground
	# chunks never overlap, and each chunk preserves grass/path/bank/water order.
	for p in path_cells:
		var dest=Rect2(p,Vector2(16,16))
		ground_batches.add(dest,Woodland.terrain_patch_region(2,dest),Color("#d6d4be"),path_cover[p])
	for p in bank_cover:
		var dest=Rect2(p,Vector2(16,16))
		ground_batches.add(dest,Woodland.terrain_patch_region(2,dest),Color("#9f9d7f"),bank_cover[p])
	for p in water_cover:
		var dest=Rect2(p,Vector2(16,16))
		ground_batches.add(dest,Woodland.terrain_patch_region(3,dest),Color("#d1e0db"),water_cover[p])
	ground_batches.finish()

	shadow_batches=Batches.new(ground_shadow)
	var shadow_src=Rect2(Vector2.ZERO,ground_shadow.get_size())
	for item in furnishings:
		var p:Vector2=item.at
		var center:Vector2=p
		var size:Vector2=Vector2.ZERO
		var opacity=1.0
		match item.kind:
			"tree":
				var h=_tree_height(item.variant)
				center=p+Vector2(13,-12); size=Vector2(h*.91,h*.50); opacity=.86
			"house":
				center=p+Vector2(12,-15); size=Vector2(227,116); opacity=.96
			"stone":
				center=p+Vector2(4,-2); size=Vector2(55,32)
			"fountain":
				center=p+Vector2(6,-8); size=Vector2(127,59)
			"ruins":
				center=p+Vector2(12,-10); size=Vector2(215,82)
		if size.x>0:
			shadow_batches.add(Rect2(center-size*.5,size),shadow_src,Color(1,1,1,opacity))
	shadow_batches.finish()
	detail_batches=Batches.new(Woodland.PROPS)
	for item in undergrowth:
		_add_detail(item.index,item.at,item.height,Color("#c1c6a7"))
	for i in range(trees.size()):
		if i%3==0:
			_add_detail(10,trees[i]+Vector2(-29,5),30.0+float(i%4)*5.0,Color("#c4c7ae"))
	detail_batches.finish()

func _add_detail(index:int,feet:Vector2,height:float,tint:Color) -> void:
	var src=Woodland.region(index,Woodland.PROP_BOUNDS)
	var size=src.size*(height/src.size.y)
	detail_batches.add(Rect2(feet-Vector2(size.x*.5,size.y),size),src,tint)

# Substep long frames so brief render stalls do not slow walking or tunnel
# through the existing narrow collision footprints.
func advance_walk(from:Vector2,axis:Vector2,delta:float) -> Vector2:
	var remaining=clampf(delta,0.0,.15)
	var p=from
	while remaining>.00001:
		var dt=minf(remaining,1.0/60.0)
		p=move(p,axis*282.0*dt)
		remaining-=dt
	return p

func move(from: Vector2, motion: Vector2) -> Vector2:
	var p = from
	for axis in [0, 1]:
		var next = p
		next[axis] += motion[axis]
		next = next.clamp(Vector2(42,42), SIZE-Vector2(42,42))
		var clear = true
		for block in collision_cache:
			if block.has_point(next):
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

func _tree_height(variant:int) -> float:
	return [169.0,151.0,207.0,155.0,188.0,178.0,211.0][variant]

func _tree(c: CanvasItem,p:Vector2,variant:int,hero:Vector2) -> void:
	var h=_tree_height(variant)
	var index=[0,1,2,0,1,2,0][variant]
	var faded=hero.y<p.y and hero.y>p.y-h and absf(hero.x-p.x)<h*.33
	var tint=Color(1,1,1,.58 if faded else 1)
	Woodland.prop(c,index,p,h,tint)

func _house(c:CanvasItem,site:Dictionary,hero:Vector2) -> void:
	var index = {"arena":4,"lab":5,"mentor":6,"heal":7}[site.id]
	var feet: Vector2=site.house+Vector2(93,125)
	var faded=hero.y<feet.y and hero.y>feet.y-185 and absf(hero.x-feet.x)<90
	Woodland.prop(c,index,feet,185.0,Color(1,1,1,.65 if faded else 1))

func _furnish(c:CanvasItem,item:Dictionary,hero:Vector2) -> void:
	var p:Vector2=item.at
	match item.kind:
		"tree": _tree(c,p,item.variant,hero)
		"house": _house(c,item.site,hero)
		"stone": Woodland.prop(c,3,p,34.0)
		"fountain": Woodland.prop(c,9,p,87)
		"ruins": Woodland.prop(c,8,p,176)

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
	Woodland.shadow(c,ground_shadow,p+Vector2(2,3),Vector2(36,21))
	if obj.kind=="twig":
		Art.line(c,p+Vector2(-12,7),p+Vector2(12,-9),Color("#302c1d"),6)
		Art.line(c,p+Vector2(-12,5),p+Vector2(12,-11),Color("#a2804c"),3)
		Art.line(c,p+Vector2(-2,0),p+Vector2(-6,-10),Color("#765938"),3)
		Art.line(c,p+Vector2(5,-5),p+Vector2(14,-2),Color("#96774a"),2)
	elif obj.kind=="herb":
		Woodland.prop(c,10,p+Vector2(0,6),25.0,Color("#e0f0c8"))
	elif obj.kind=="core":
		c.draw_circle(p,16,Color(.9,.59,.21,.07+pulse*.05))
		Art.poly(c,[p+Vector2(0,-15),p+Vector2(11,-3),p+Vector2(0,13),p+Vector2(-11,-3)],Color("#a96d39"))
		Art.poly(c,[p+Vector2(0,-15),p+Vector2(11,-3),p,p+Vector2(-11,-3)],Color("#eab86c"))
		Art.poly(c,[p+Vector2(0,-15),p,p+Vector2(-11,-3)],Color("#f5d493"))
	else:
		Art.poly(c,[p+Vector2(-6,-8),p+Vector2(6,-8),p+Vector2(12,2),p+Vector2(8,10),p+Vector2(-8,10),p+Vector2(-12,2)],Color("#9c7140"))
		Art.line(c,p+Vector2(-7,-7),p+Vector2(7,-7),Color("#d4ad66"),3)
	# Keep the faint interaction glint so items remain distinguishable from scenery.
	c.draw_circle(p+Vector2(0,-22-pulse*4),2.2,Color("#e8ce85"))

func _beast(c:CanvasItem,obj:Dictionary,t:float) -> void:
	var p:Vector2=encounter_position(obj)
	var boss=obj.kind=="Ember Sentinel"
	var h=140.0 if boss else 67.0
	c.draw_circle(p,35 if boss else 22,Color(.02,.04,.025,.45))
	Woodland.actor(c,11,p+Vector2(0,sin(t*3.5+p.x)*1.5),h,Color.WHITE if boss else (Color("#e3a66b") if obj.kind=="Cinderback" else Color("#b5c6a2")))
	c.draw_circle(p-Vector2(0,h+8),4,Color("#efb079"))

func draw(c:CanvasItem,cam:Vector2,hero:Vector2,t:float,looted:Dictionary,stage:int,bounds:Rect2=Rect2(0,0,1280,720)) -> void:
	var visible=Rect2(cam-Vector2(220,260),bounds.size+Vector2(440,520))
	c.draw_set_transform(bounds.position-cam)
	c.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("#263b2b"))
	# One mesh per visible static chunk, with no per-cell polygons or texture
	# allocations during walking. The same terrain atlas and alpha are used.
	var view=Rect2(cam,bounds.size)
	ground_batches.draw(c,view)
	if view.intersects(Rect2(1260,0,145,SIZE.y)):
		for j in range(maxi(0,floori(cam.y/52)-1),mini(40,ceili((cam.y+bounds.size.y)/52)+1)):
			var p=Vector2(1277+(j*31)%79,j*52+fposmod(t*8,52))
			Art.line(c,p,p+Vector2(24,3),Color(.67,.83,.79,.20),2)

	# Same bridge crossing geometry, with darker material and stone parapets.
	if visible.intersects(Rect2(1215,760,240,190)):
		Woodland.shadow(c,ground_shadow,Vector2(1335,868),Vector2(238,172),.9)
		Woodland.terrain(c,2,Rect2(1233,781,200,140),Color("#aaa693"))
		for y in [781,915]:
			c.draw_rect(Rect2(1233,y+5,200,7),Color("#3d4035"))
			Woodland.terrain(c,2,Rect2(1232,y-4,202,9),Color("#c5c1a3"))
			for x in range(1236,1430,38):
				Woodland.prop(c,3,Vector2(x,y+10),18.0,Color("#b9b7a0"))

	# Shadows and undergrowth are static mesh layers too; no per-object
	# shadow allocations or off-screen vegetation passes every frame.
	shadow_batches.draw(c,view)
	detail_batches.draw(c,view)
	if stage<4 and visible.has_point(Vector2(2740,350)):
		for i in range(8):
			c.draw_arc(Vector2(2740,350),132,i*TAU/8.0,i*TAU/8.0+.45,14,Color(.63,.5,.29,.23),2,true)
	for obj in PICKUPS:
		if visible.has_point(obj.at) and not looted.has(obj.id): _pickup(c,obj,t)
	_prepare_depth(visible,stage)
	_draw_depth(c,hero,t,false)
	c.draw_set_transform(Vector2.ZERO)

func _prepare_depth(visible:Rect2,stage:int) -> void:
	depth_layers.clear()
	for item in furnishings:
		if visible.has_point(item.at): depth_layers.append(item)
	for obj in ENCOUNTERS:
		var p=encounter_position(obj)
		if visible.has_point(p) and encounter_available(obj.id) and not (obj.id=="sentinel" and stage>=4):
			depth_layers.append({"kind":"beast","at":p,"obj":obj})
	depth_layers.sort_custom(func(a,b): return a.at.y<b.at.y)

func _draw_depth(c:CanvasItem,hero:Vector2,t:float,fore:bool) -> void:
	for item in depth_layers:
		if (item.at.y>=hero.y)!=fore: continue
		if item.kind=="beast": _beast(c,item.obj,t)
		else: _furnish(c,item,hero)

func foreground(c:CanvasItem,cam:Vector2,hero:Vector2,t:float,stage:int,bounds:Rect2=Rect2(0,0,1280,720)) -> void:
	var visible=Rect2(cam-Vector2(220,260),bounds.size+Vector2(440,520))
	c.draw_set_transform(bounds.position-cam)
	_draw_depth(c,hero,t,true)
	for site in SITES:
		if visible.has_point(site.at): _house_marker(c,site)
	c.draw_set_transform(Vector2.ZERO)
