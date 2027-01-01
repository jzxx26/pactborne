extends RefCounted
## One continuous explorable district. Coordinates are world-space; camera
## only affects presentation. Encounters and pickups are optional interactions.
const Art = preload("res://scripts/art.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
const Rig = preload("res://scripts/sprite_rig.gd")
const QuestArt = preload("res://scripts/quest_art.gd")
const Vault = preload("res://scripts/vault.gd")
const Cave = preload("res://scripts/cave.gd")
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
	{"id":"thorn_1","at":Vector2(1780,810),"name":"Thornback","kind":"Thornback","desc":"Drops an Earth core."},
	{"id":"thorn_2","at":Vector2(2180,1350),"name":"Thornback","kind":"Thornback","desc":"Drops an Earth core."},
	{"id":"thorn_3","at":Vector2(2720,1020),"name":"Cinderback","kind":"Cinderback","desc":"Drops a Fire core."},
	{"id":"thorn_4","at":Vector2(1870,1550),"name":"Thornback","kind":"Thornback","desc":"Drops an Earth core."},
	{"id":"sentinel","at":Vector2(2740,350),"name":"Ember Sentinel","kind":"Ember Sentinel","desc":"Boss. Drops 3 Fire cores, once."}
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
# Set by the game each frame: step, marks, elder, alert and usable places.
var quest: Dictionary = {"step":"done","marks":{},"places":[],"elder":{},"alert":0.0,"talk":"","line":0}
var trees: Array[Vector2] = []
# The number each tree was scattered with, which decides how it looks. Removing
# one for the hill never changes the others.
var tree_ids: Array[int] = []
var stones: Array[Vector2] = []
var blockers: Array[Rect2] = []
var defeated: Dictionary = {}
var clock: float = 0
var path_cells: Array[Vector2] = []
var path_cover: Dictionary = {}
var furnishings: Array[Dictionary] = []
var undergrowth: Array[Dictionary] = []
var ground_shadow = Woodland.shadow_texture()
var prop_shadow = Woodland.prop_shadow_texture()
var glow = Woodland.glow_texture()
var origin: Vector2 = Vector2.ZERO
var ground_batches: Batches
var shadow_batches: Batches
var detail_batches: Batches
var _beast_face: Dictionary = {}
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
# Light sources and flues in source-sprite pixels (see PROP_BOUNDS).
const HOUSE_LIGHTS = {
	"arena":[[Vector2(228,226),34.0,"warm"],[Vector2(230,138),26.0,"warm"]],
	"lab":[[Vector2(196,232),32.0,"warm"],[Vector2(298,170),46.0,"cool"],[Vector2(260,230),30.0,"cool"]],
	"mentor":[[Vector2(214,228),36.0,"warm"],[Vector2(208,130),26.0,"warm"],[Vector2(313,208),26.0,"warm"]],
	"heal":[[Vector2(217,230),34.0,"warm"],[Vector2(225,133),22.0,"warm"],[Vector2(327,215),26.0,"warm"]]
}
const CHIMNEYS = {"arena":Vector2(132,42),"lab":Vector2(260,42),"mentor":Vector2(111,46),"heal":Vector2(103,52)}
const HOUSE_INDEX = {"arena":4,"lab":5,"mentor":6,"heal":7}
# Walkable crossing (feet positions), and the art generated around it by
# tools/build_woodland_rigs.py: 168x156 art pixels of 1.25 world units.
const BRIDGE_FAR = 800.0
const BRIDGE_NEAR = 900.0
const BRIDGE_RECT = Rect2(1228,748,210,195)
const BRIDGE_RISE = 10.0
# Boulders in the stream; foam around them is in woodland_ground.gdshader.
const RIVER_ROCKS = [Vector3(1306,214,15),Vector3(1362,468,18),Vector3(1300,640,13),Vector3(1352,1120,17),Vector3(1303,1408,15),Vector3(1366,1716,16)]
# The low hill behind the Root Stone, with the Rooted Cave inside it.
const HILL = Vector2(2324,1786)
const HILL_BLOCK = Rect2(2168,1606,312,176)
# The academy, north of the fountain, and the paving in front of it.
const ACADEMY = Vector2(655,334)
const ACADEMY_WIDE = 384.0
const ACADEMY_BLOCK = Rect2(476,196,358,128)
const YARD = Vector2(655,440)
const HERO_SCALE = .36
const TREE_ROWS = 6
static var TREE_INDICES: PackedInt32Array = PackedInt32Array([0,1,3,0,3,2,2,3,5,2,5,4,4,5,7,4,7,6,6,7,9,6,9,8,8,9,11,8,11,10])
const HOUSE_HEIGHT = 185.0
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

## The yard is laid after everything is scattered, so nothing else moves.
func _yard_alpha(p:Vector2) -> float:
	var edge=sin(p.x*.071+p.y*.043)*5.0+sin(p.y*.11-p.x*.05)*3.0
	var q=(p-YARD)/Vector2(206.0+edge,112.0+edge)
	var yard=1.0-smoothstep(.90,1.05,q.length())
	var walk=p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(655,500),Vector2(655,640)))
	return maxf(yard,1.0-smoothstep(28.0+edge,46.0+edge,walk))

func _lay_yard() -> void:
	for x in range(26,57):
		for y in range(20,42):
			var cell=Vector2(x,y)*16
			var cover=PackedFloat32Array()
			for corner in CELL_CORNERS: cover.append(maxf(_yard_alpha(cell+corner),_path_alpha(cell+corner)))
			if cover[0]+cover[1]+cover[2]+cover[3]<=.002: continue
			if not path_cover.has(cell): path_cells.append(cell)
			path_cover[cell]=cover
	undergrowth=undergrowth.filter(func(item): return _yard_alpha(item.at)<.1 and not ACADEMY_BLOCK.grow(14).has_point(item.at))

func _river_alpha(p:Vector2) -> Vector2:
	# Wavy visual shoreline, staying within a few units of the real collision.
	var left=1260.0+sin(p.y*.009)*9.0+sin(p.y*.045)*3.0+sin(p.y*.13)*2.5
	var right=1405.0+sin(p.y*.008+.7)*9.0+sin(p.y*.039)*3.0+sin(p.y*.117+2.0)*2.5
	var signed_depth=minf(p.x-left,right-p.x)
	var water=smoothstep(-4.0,5.0,signed_depth)
	var shore=1.0-smoothstep(0.0,34.0,absf(signed_depth))
	return Vector2(shore,water)

## What the ground underfoot sounds like.
func surface(p:Vector2) -> String:
	if p.x>1234 and p.x<1432 and p.y>BRIDGE_FAR-8 and p.y<BRIDGE_NEAR+8: return "wood"
	return "stone" if _path_alpha(p)>.5 or p.x<880 and _yard_alpha(p)>.5 else "grass"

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
			cover.append(_path_alpha(cell+corner)*(1.0-_river_alpha(cell+corner).y))
		if cover[0]+cover[1]+cover[2]+cover[3]>.002:
			path_cells.append(cell)
			path_cover[cell]=cover
	for site in SITES:
		blockers.append(Rect2(site.house + Vector2(5,10),Vector2(176,112)))
	# Two river bank segments; the bridge is a real, passable gap.
	blockers.append(Rect2(1260,0,145,BRIDGE_FAR-12))
	blockers.append(Rect2(1260,BRIDGE_NEAR+12,145,SIZE.y-BRIDGE_NEAR-12))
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
			# Crowns need room: closer trunks merged into one unreadable mass.
			if ((p-t)*Vector2(1.0,1.3)).length()<92: good = false
		if good:
			trees.append(p)
			blockers.append(Rect2(p-Vector2(15,18),Vector2(30,36)))
	for i in range(42):
		var p = Vector2(rng.randf_range(130,1170),rng.randf_range(100,1900))
		if absf(p.x-655)<155 or absf(p.y-780)<165 or absf(p.x-400)<105 or absf(p.x-970)<105: continue
		var crowded=false
		for t in trees:
			if p.distance_to(t)<96: crowded=true
		if crowded: continue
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

	_raise_hill()
	blockers.append(ACADEMY_BLOCK)
	# Shared depth order fixes overlapping cottages, rocks and trunks.
	for i in range(trees.size()):
		furnishings.append({"kind":"tree","at":trees[i],"variant":tree_ids[i]%7})
	furnishings.append({"kind":"hill","at":HILL})
	furnishings.append({"kind":"academy","at":ACADEMY})
	for p in stones:
		furnishings.append({"kind":"stone","at":p})
	for site in SITES:
		furnishings.append({"kind":"house","at":site.house+Vector2(93,125),"site":site})
	furnishings.append({"kind":"fountain","at":Vector2(655,685)})
	furnishings.append({"kind":"bridge_front","at":Vector2(1333,908)})
	for rock in RIVER_ROCKS: furnishings.append({"kind":"river_rock","at":Vector2(rock.x,rock.y+rock.z*.45),"size":rock.z})
	var reed_rng=RandomNumberGenerator.new()
	reed_rng.seed=6021
	for i in range(46):
		var y=reed_rng.randf_range(50,1950)
		if y>730 and y<985: continue
		var side=-1.0 if i%2 else 1.0
		var edge=1260.0+sin(y*.009)*9.0 if side<0 else 1405.0+sin(y*.008+.7)*9.0
		furnishings.append({"kind":"reeds","at":Vector2(edge-side*reed_rng.randf_range(-7,6),y),"size":reed_rng.randf_range(28,46),"flip":i%3==0})
	furnishings.append({"kind":"ruins","at":Vector2(2740,244)})
	furnishings.sort_custom(func(a,b): return a.at.y<b.at.y)
	# Low nonblocking vegetation fills empty grass without modifying the
	# deterministic gameplay terrain, encounters or any saved coordinates.
	var decoration_rng=RandomNumberGenerator.new()
	decoration_rng.seed=48371
	for i in range(270):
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
	# Uneven reed/stone clusters break the shoreline's former ruler-straight edge.
	for side in [-1.0,1.0]:
		for i in range(37):
			var y=decoration_rng.randf_range(40,1960)
			if y>720 and y<970: continue
			var bank=1260.0 if side<0 else 1405.0
			var x=bank+side*decoration_rng.randf_range(20,51)
			var p=Vector2(x,y)
			undergrowth.append({"at":p,"index":10 if i%4 else 3,"height":decoration_rng.randf_range(18,37)})
			if i%5==0:
				undergrowth.append({"at":p+Vector2(side*14,14),"index":3,"height":decoration_rng.randf_range(13,21)})

	undergrowth=undergrowth.filter(func(item): return not Rect2(HILL.x-185,HILL.y-200,370,210).has_point(item.at))
	_lay_yard()
	# Cache grown bounds; art batches remain static for this district.
	for block in blockers:
		collision_cache.append(block.grow(12))
	_build_art_batches()

## Clear what the scatter put where the hill stands, after everything has been
## placed, so the rest of the Wilds stays exactly as it was.
func _raise_hill() -> void:
	for i in range(trees.size()): tree_ids.append(i)
	var ground=Rect2(HILL.x-205,HILL.y-262,410,330)
	for i in range(trees.size()-1,-1,-1):
		if not ground.has_point(trees[i]): continue
		blockers=blockers.filter(func(block): return not block.has_point(trees[i]) or block.size.x>40)
		trees.remove_at(i)
		tree_ids.remove_at(i)
	for i in range(stones.size()-1,-1,-1):
		if not ground.has_point(stones[i]): continue
		blockers=blockers.filter(func(block): return not block.has_point(stones[i]) or block.size.x>40)
		stones.remove_at(i)
	blockers.append(HILL_BLOCK)

## A journey saved before the hill existed may stand inside it.
func free_spot(p:Vector2) -> Vector2:
	for i in range(40):
		var clear=true
		for block in collision_cache: clear=clear and not block.has_point(p)
		if clear: return p
		p.y=minf(p.y+12.0,SIZE.y-42.0)
	return SPAWN

func _build_art_batches() -> void:
	ground_batches=Batches.new(Woodland.TERRAIN)
	# The base material is a single world-space shader; keep the softened
	# route mesh to retain accurate travel corridors and stable batching.
	for p in path_cells:
		var dest=Rect2(p,Vector2(16,16))
		var tint=Color("#c5bea3").lerp(Color("#e0d2a9"),.5+.5*sin(p.x*.02+p.y*.012))
		ground_batches.add(dest,Woodland.terrain_patch_region(2,dest),tint,path_cover[p])
	ground_batches.finish()

	# Low-contrast footprint masks put the visible contact AT the sprite base.
	# No third projected sprite silhouette: stacking it with soft shadows
	# made the previous cottages look suspended above a dark puddle.
	shadow_batches=Batches.new(prop_shadow)
	for item in furnishings:
		for layer in prop_shadow_layers(item):
			shadow_batches.add(layer.rect,Woodland.prop_shadow_region(layer.foundation),Color(1,1,1,layer.opacity))
	shadow_batches.finish()
	detail_batches=Batches.new(Woodland.PROPS)
	for item in undergrowth:
		_add_detail(item.index,item.at,item.height,Color("#c1c6a7"))
	for i in range(trees.size()):
		if tree_ids[i]%3==0:
			_add_detail(10,trees[i]+Vector2(-29,5),30.0+float(tree_ids[i]%4)*5.0,Color("#c4c7ae"))
	detail_batches.finish()

# Decorative shadow rectangles are independent of collision geometry.
# The rearward center puts most contact shading underneath the actual base.
func _tree_shade_center(p:Vector2,h:float) -> Vector2:
	return p+Vector2(h*.10,-h*.025)

func _tree_shade_size(h:float) -> Vector2:
	return Vector2(h*.72,h*.24)

func prop_shadow_layers(item:Dictionary) -> Array[Dictionary]:
	var p:Vector2=item.at
	var soft_center=p
	var soft_size=Vector2.ZERO
	var contact_center=p
	var contact_size=Vector2.ZERO
	var foundation=false
	var soft_opacity=.25
	var contact_opacity=.85
	match item.kind:
		"tree":
			var h=_tree_height(item.variant)
			var broadleaf=int(item.variant)%3==2
			soft_center=_tree_shade_center(p,h)
			soft_size=_tree_shade_size(h)
			contact_center=p+Vector2(h*.025,-h*.028)
			contact_size=Vector2(h*(.56 if broadleaf else .42),h*.135)
		"house":
			var index:int={"arena":4,"lab":5,"mentor":6,"heal":7}[item.site.id]
			var width=Woodland.PROP_BOUNDS[index].size.x*185.0/Woodland.PROP_BOUNDS[index].size.y
			foundation=true
			soft_center=p+Vector2(5,-10)
			soft_size=Vector2(width*1.06,44)
			contact_center=p+Vector2(0,-9)
			contact_size=Vector2(width*.94,26)
			soft_opacity=.22
		"stone":
			soft_center=p+Vector2(3,-2)
			soft_size=Vector2(53,20)
			contact_center=p+Vector2(0,-3)
			contact_size=Vector2(39,13)
			contact_opacity=.70
		"fountain":
			soft_center=p+Vector2(4,-7)
			soft_size=Vector2(129,37)
			contact_center=p+Vector2(0,-7)
			contact_size=Vector2(110,25)
		"ruins":
			foundation=true
			soft_center=p+Vector2(6,-9)
			soft_size=Vector2(225,42)
			contact_center=p+Vector2(0,-8)
			contact_size=Vector2(205,27)
		"hill":
			foundation=true
			soft_center=p+Vector2(4,-10)
			soft_size=Vector2(392,56)
			contact_center=p+Vector2(0,-9)
			contact_size=Vector2(366,34)
		"academy":
			foundation=true
			soft_center=p+Vector2(5,-16)
			soft_size=Vector2(392,54)
			contact_center=p+Vector2(0,-15)
			contact_size=Vector2(352,32)
		_:
			return []
	return [
		{"rect":Rect2(soft_center-soft_size*.5,soft_size),"foundation":foundation,"opacity":soft_opacity},
		{"rect":Rect2(contact_center-contact_size*.5,contact_size),"foundation":foundation,"opacity":contact_opacity}
	]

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

func encounter_velocity(obj:Dictionary) -> Vector2:
	if obj.id=="sentinel": return Vector2.ZERO
	return Vector2(cos(clock*.57+obj.at.x)*20.5,-sin(clock*.41+obj.at.y)*10.25)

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
	# The story wins over whatever else is within reach.
	for place in quest.places:
		if p.distance_to(place.at)<96.0: return place
	return best

func camera(p: Vector2, viewport_size: Vector2 = Vector2(1280,720)) -> Vector2:
	return (p-viewport_size*.5).clamp(Vector2.ZERO,(SIZE-viewport_size).max(Vector2.ZERO))

func _tree_height(variant:int) -> float:
	return [169.0,151.0,207.0,155.0,188.0,178.0,211.0][variant]

func ambient_tint(p:Vector2) -> Color:
	var lush=smoothstep(1130.0,1640.0,p.x+90.0*sin(p.y*.007))
	var light=.5+.5*sin(p.x*.006+sin(p.y*.004))*sin(p.y*.008-p.x*.002)
	return Color(1.04,1.02,.96).lerp(Color(.87,.95,.93),lush).lerp(Color(1.08,1.06,.99),light*.27)

func actor_tint(p:Vector2) -> Color:
	var shade=0.0
	for i in range(trees.size()):
		var tree=trees[i]
		var h=_tree_height(tree_ids[i]%7)
		if absf(p.x-tree.x)>h*.50 or absf(p.y-tree.y)>h*.20: continue
		var relative=(p-_tree_shade_center(tree,h))/(_tree_shade_size(h)*.5)
		shade=maxf(shade,1.0-smoothstep(.12,1.0,relative.length()))
	# Same actor palette, but match the new soft, close-to-root shadow.
	return ambient_tint(p).lerp(Color(.74,.83,.80),shade*.25)

# Everything about a tree except its sway is fixed by its position, so the
# texture choice, UVs and shading are worked out once.
var _tree_skins: Dictionary = {}

func _tree_skin(p:Vector2,variant:int) -> Dictionary:
	if _tree_skins.has(p): return _tree_skins[p]
	var h=_tree_height(variant)
	var index=[0,1,2,0,1,2,0][variant]
	var broad:bool=index==2
	var src:Rect2=Woodland.region(index,Woodland.PROP_BOUNDS)
	var texture:Texture2D=Woodland.PROPS
	var tint=ambient_tint(p)
	# Per-tree character: mirrored, cooler or warmer, and an occasional russet
	# crown to break up the greens.
	var seed_value=posmod(int(p.x)*7+int(p.y)*13,17)
	if broad and seed_value%3==0:
		texture=Rig.TEX
		src=Rig.PARTS.russet[0]
	elif not broad: tint=tint*[Color(1,1,1),Color(.88,1.0,1.10),Color(1.12,1.06,.86)][seed_value%3]
	var half=src.size.x*h/src.size.y*.5
	if seed_value%2==0: half=-half
	var sheet=texture.get_size()
	var skin={"texture":texture,"half":half,"height":h,"reach":6.0 if broad else 4.5,"give":PackedFloat32Array(),"uvs":PackedVector2Array(),"solid":PackedColorArray(),"faded":PackedColorArray()}
	for i in range(TREE_ROWS):
		var u=1.0-i/float(TREE_ROWS-1)
		skin.give.append(u*u*(1.6-.6*u))
		var v=src.position.y+src.size.y*(1.0-u)
		skin.uvs.append(Vector2(src.position.x,v)/sheet)
		skin.uvs.append(Vector2(src.end.x,v)/sheet)
		# Sky light from above, forest shade gathering below the crown.
		var light=lerpf(.80,1.15,smoothstep(.05,.95,u))
		var col=Color(tint.r*light*lerpf(.95,1.03,u),tint.g*light,tint.b*light*lerpf(1.06,.96,u))
		for side in range(2):
			skin.solid.append(col)
			skin.faded.append(Color(col,.60))
	_tree_skins[p]=skin
	return skin

func _tree(c: CanvasItem,p:Vector2,variant:int,hero:Vector2) -> void:
	var skin=_tree_skin(p,variant)
	var h:float=skin.height
	var half:float=skin.half
	var faded=hero.y<p.y and hero.y>p.y-h and absf(hero.x-p.x)<h*.33
	var gust=.55+.45*sin(clock*.5+p.x*.0021)
	var lean:float=gust*(sin(clock*1.25+p.x*.013+p.y*.007)*skin.reach+1.5)
	var give:PackedFloat32Array=skin.give
	var points=PackedVector2Array()
	# Bend a ladder of rows: the trunk stays rigid and the crown trails it.
	for i in range(TREE_ROWS):
		var u=1.0-i/float(TREE_ROWS-1)
		var x=p.x+give[i]*(lean+1.5*gust*sin(clock*2.6+p.x*.05-u*4.0))
		var y=p.y-h*u
		points.append(Vector2(x-half,y))
		points.append(Vector2(x+half,y))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),TREE_INDICES,points,skin.faded if faded else skin.solid,skin.uvs,PackedInt32Array(),PackedFloat32Array(),skin.texture.get_rid())

func _house(c:CanvasItem,site:Dictionary,hero:Vector2) -> void:
	var index:int=HOUSE_INDEX[site.id]
	var feet: Vector2=site.house+Vector2(93,125)
	var faded=hero.y<feet.y and hero.y>feet.y-185 and absf(hero.x-feet.x)<90
	var tint=ambient_tint(feet)
	tint.a=.65 if faded else 1.0
	Woodland.prop(c,index,feet,HOUSE_HEIGHT,tint)
	for i in range(HOUSE_LIGHTS[site.id].size()):
		var light=HOUSE_LIGHTS[site.id][i]
		var flicker=.86+.09*sin(clock*7.3+i*2.0+feet.x)+.05*sin(clock*13.7+i)
		var warm:bool=light[2]=="warm"
		if not warm: flicker=.75+.25*sin(clock*1.7+i)
		var col=Color(1.0,.70,.28,.40*flicker*tint.a) if warm else Color(.35,1.0,.88,.38*flicker*tint.a)
		Woodland.glow(c,glow,house_point(site,light[0]),Vector2.ONE*light[1]*2.0,col)

func house_point(site:Dictionary,source:Vector2) -> Vector2:
	var box:Rect2=Woodland.PROP_BOUNDS[HOUSE_INDEX[site.id]]
	var feet:Vector2=site.house+Vector2(93,125)
	return feet+(source-Vector2(box.get_center().x,box.end.y))*(HOUSE_HEIGHT/box.size.y)

func _smoke(c:CanvasItem,site:Dictionary) -> void:
	var flue=house_point(site,CHIMNEYS[site.id])
	for i in range(8):
		var u=fposmod(clock*.13+i/8.0+site.at.x*.001,1.0)
		var drift=Vector2(34.0*u*u+sin(clock*.9+u*7.0)*5.0*u,-86.0*u)
		var fade=smoothstep(0.0,.12,u)*(1.0-u)
		Woodland.glow(c,glow,flue+drift,Vector2.ONE*(13.0+42.0*u),Color(.78,.80,.78,.42*fade))

func _fountain(c:CanvasItem,p:Vector2) -> void:
	Woodland.prop(c,9,p,87,ambient_tint(p))
	var basin=p+Vector2(0,-36)
	for i in range(3):
		var u=fposmod(clock*.55+i/3.0,1.0)
		c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.32),origin+basin))
		c.draw_arc(Vector2.ZERO,8.0+30.0*u,0,TAU,24,Color(.75,.97,1.0,.42*(1.0-u)),1.6,true)
	c.draw_set_transform(origin)
	for i in range(14):
		var u=fposmod(clock*1.1+i*.618,1.0)
		var side=-1.0 if i%2 else 1.0
		var spread=3.0+fposmod(i*5.3,13.0)
		c.draw_circle(p+Vector2(side*(spread+7.0*u),-68.0-9.0*sin(u*PI)+32.0*u*u),1.1,Color(.85,1.0,1.0,.75*(1.0-u*.6)))

func _furnish(c:CanvasItem,item:Dictionary,hero:Vector2) -> void:
	var p:Vector2=item.at
	match item.kind:
		"tree": _tree(c,p,item.variant,hero)
		"house": _house(c,item.site,hero)
		"stone": Woodland.prop(c,3,p,34.0,ambient_tint(p))
		"fountain": _fountain(c,p)
		"bridge_front": _bridge_front(c)
		"river_rock": _river_rock(c,p,item.size)
		"reeds": _reeds(c,item)
		"ruins": Woodland.prop(c,8,p,176,ambient_tint(p))
		"hill": _hill(c,p,hero)
		"academy": _academy(c,p,hero)

## Shut for the long recess until the bell rings. Afterwards the windows are lit.
func _academy(c:CanvasItem,p:Vector2,hero:Vector2) -> void:
	var tint=ambient_tint(p)*Color(1.04,1.03,1.02)
	tint.a=.62 if hero.y<p.y-60 and hero.y>p.y-330 and absf(hero.x-p.x)<190 else 1.0
	QuestArt.piece(c,"hall",p,ACADEMY_WIDE,tint)
	var k=ACADEMY_WIDE/620.0
	var spot=func(x:float,y:float) -> Vector2: return p+Vector2((x-310.0)*k,(y-520.0)*k)
	if quest.get("school",false):
		for lamp in [spot.call(194,425),spot.call(426,425)]:
			Woodland.glow(c,glow,lamp,Vector2(74,74),Color(1,.72,.32,(.44+.05*sin(clock*7.0+lamp.x))*tint.a))
		Woodland.glow(c,glow,spot.call(310,279),Vector2(96,96),Color(1,.84,.46,.34*tint.a))
		return
	# Dark windows, and two planks nailed over the door.
	for x in [194.0,426.0]: c.draw_rect(Rect2(spot.call(x-15,396),Vector2(30,56)*k),Color(.05,.06,.09,.80*tint.a))
	c.draw_circle(spot.call(310,280),21*k,Color(.06,.07,.10,.66*tint.a))
	for board in [[262.0,402.0,358.0,372.0],[262.0,440.0,358.0,456.0]]:
		var a:Vector2=spot.call(board[0],board[1])
		var b:Vector2=spot.call(board[2],board[3])
		c.draw_line(a,b,Color(.10,.08,.07,tint.a),11.5,true)
		c.draw_line(a,b,Color(Color("#9a7a55")*tint,tint.a),8.0,true)
		c.draw_line(a-Vector2(0,2),b-Vector2(0,2),Color(Color("#b8966c")*tint,tint.a),2.0,true)
		for q in [a.lerp(b,.06),a.lerp(b,.94)]: c.draw_circle(q,1.5,Color(.15,.14,.15,tint.a))

func _hill(c:CanvasItem,p:Vector2,hero:Vector2) -> void:
	var tint=ambient_tint(p)*Color(1.02,1.0,.94)
	tint.a=.62 if hero.y<p.y-60 and hero.y>p.y-250 and absf(hero.x-p.x)<175 else 1.0
	Cave.bit(c,"hill",p,372.0,tint)
	var cleared:bool=quest.marks.get("e_roots",false)==true
	var age:float=quest.get("roots",9.0)
	if cleared and age>=1.6:
		Woodland.glow(c,glow,p+Vector2(-1,-6),Vector2(150,80),Color(.95,.86,.62,.22*tint.a))
		return
	# Burns from the bottom up, as a hanging curtain does.
	var src:Rect2=Cave.BITS.curtain
	var keep=1.0-(clampf(age/1.4,0.0,1.0) if cleared else 0.0)
	var box=Rect2(p.x-67,p.y-112,134,112*keep)
	c.draw_texture_rect_region(Cave.CAVE,box,Rect2(src.position,Vector2(src.size.x,src.size.y*keep)),tint.lerp(Color(1.9,.9,.4),smoothstep(0.0,.3,age) if cleared else 0.0))
	if cleared:
		for i in range(8): Vault.flame(c,glow,Vector2(box.position.x+12+i*16,box.end.y+6),(24.0+i%3*8)*sin(clampf(age/1.6,0,1)*PI),clock+i)

func _house_marker(c: CanvasItem,site: Dictionary,hero:Vector2) -> void:
	var near=hero.distance_to(site.at)<235
	c.draw_circle(site.at,10,Color("#263a32"))
	c.draw_arc(site.at,9,0,TAU,28,Color("#d2b978"),1.5)
	c.draw_circle(site.at,3,Color("#e7c77d"))
	if near:
		var w=ThemeDB.fallback_font.get_string_size(site.name,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+24
		var label_rect=Rect2(site.at+Vector2(-w*.5,17),Vector2(w,27))
		c.draw_rect(label_rect,Color(.025,.065,.055,.74))
		Art.centered(c,site.at+Vector2(0,36),site.name,17,Color("#f2e5c4"))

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

func _beast(c:CanvasItem,obj:Dictionary,hero:Vector2) -> void:
	var p:Vector2=encounter_position(obj)
	var boss=obj.kind=="Ember Sentinel"
	var ahead=encounter_velocity(obj)
	var face=signf(ahead.x) if absf(ahead.x)>2.0 else _beast_face.get(obj.id,-1.0)
	# Notice an approaching player instead of patrolling obliviously.
	var alert=hero.distance_to(p)<190.0
	if alert and absf(hero.x-p.x)>14.0: face=signf(hero.x-p.x)
	_beast_face[obj.id]=face
	var pose=Rig.beast_idle(clock,p.x*.01) if boss or alert else Rig.beast_walk(clock*3.6+obj.at.x,clampf(ahead.length()/18.0,.2,.75))
	if alert: pose.head-=.10
	var size=.56 if boss else .285
	var eye=Rig.beast(c,{"Cinderback":"cinderback","Ember Sentinel":"sentinel"}.get(obj.kind,"thornback"),p,size,face,pose,clock,actor_tint(p),Transform2D(0.0,origin))
	var ember=Color(1,.62,.25) if obj.kind!="Thornback" else Color(.80,1.0,.45)
	Woodland.glow(c,glow,eye,Vector2.ONE*(46.0 if boss else 22.0),Color(ember,.42+.16*sin(clock*3.0+p.x)))
	if boss:
		for i in range(10):
			var u=fposmod(clock*.4+i*.137,1.0)
			c.draw_circle(p+Vector2(sin(i*7.3+clock)*62,-18-u*120),.8+1.6*(1-u),Color(1,.6,.25,(1-u)*.75))
	if alert:
		var mark=p-Vector2(0,(150.0 if boss else 82.0)+2.0*sin(clock*5.0))
		Art.poly(c,[mark+Vector2(-5,-14),mark+Vector2(5,-14),mark+Vector2(2,1),mark+Vector2(-2,1)],Color("#ffc46b"))
		c.draw_circle(mark+Vector2(0,6),2.4,Color("#ffc46b"))

func _ambient_motes(c:CanvasItem,view:Rect2,t:float) -> void:
	for x in range(floori(view.position.x/150),ceili(view.end.x/150)):
		for y in range(floori(view.position.y/150),ceili(view.end.y/150)):
			var seed_value=x*37+y*79
			if posmod(seed_value,3)==0: continue
			var p=Vector2(x*150+75+sin(t*.35+seed_value)*38,y*150+80+sin(t*.48+seed_value*.27)*30)
			var pulse=maxf(0.0,sin(t*.9+seed_value*1.7))
			if p.x>1450 and posmod(seed_value,3)==1:
				Woodland.glow(c,glow,p,Vector2.ONE*17.0,Color(.86,1.0,.45,.36*pulse))
				c.draw_circle(p,1.3,Color(.97,1.0,.75,.9*pulse))
			else:
				c.draw_circle(p,1.2,Color(.95,.92,.72,.10+.16*pulse))
	# Leaves cross the whole view on the same wind that bends the trees.
	for i in range(9):
		var fall=fposmod(t*(.055+i%3*.012)+i*.37,1.0)
		var q=Vector2(fposmod(i*397.0+t*(26.0+i%4*7.0),4000.0),fposmod(i*613.0,2000.0)+fall*260.0)
		# Tile across the camera so density is independent of position.
		q=view.position+Vector2(fposmod(q.x-view.position.x,view.size.x),fposmod(q.y-view.position.y,view.size.y))
		var spin=t*2.2+i
		var a=Vector2.from_angle(spin)*4.0
		var b=a.orthogonal()*.45*maxf(.3,absf(sin(spin*1.7)))
		Art.poly(c,[q-a,q+b,q+a,q-b],Color([Color("#c98b45"),Color("#a9a552"),Color("#8f5f36")][i%3],.8*sin(fall*PI)))

## Marks what the action button will use, on the ground beneath it.
func _focus_ring(c:CanvasItem,item:Dictionary) -> void:
	if item.is_empty(): return
	var at:Vector2=item.at
	var size=22.0
	if item.type=="encounter":
		size=88.0 if item.id=="sentinel" else 48.0
		at=encounter_position(item)
	var col=Color("#ff9a62") if item.type=="encounter" else Color("#ffe0a0")
	var pulse=.5+.5*sin(clock*4.5)
	c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.42),origin+at))
	c.draw_arc(Vector2.ZERO,size+pulse*4.0,0,TAU,48,Color(col,.55+.35*pulse),3.0,true)
	c.draw_circle(Vector2.ZERO,size,Color(col,.10))
	c.draw_set_transform(origin)

func _dust(c:CanvasItem,puffs:Array) -> void:
	for puff in puffs:
		var u:float=puff.age/.5
		Woodland.glow(c,glow,puff.at+Vector2(0,-7.0*u),Vector2(16,10)*(1.0+1.3*u),Color(.80,.74,.58,.42*(1.0-u)))

## The follower has no collision; keep its picture between the railings.
func on_bridge(p:Vector2) -> Vector2:
	if p.x>1240 and p.x<1426 and p.y>BRIDGE_FAR-60 and p.y<BRIDGE_NEAR+60: p.y=clampf(p.y,BRIDGE_FAR+2,BRIDGE_NEAR-2)
	return p

## Height of the arched deck under a pair of feet; purely visual.
func bridge_rise(p:Vector2) -> float:
	if p.y<BRIDGE_FAR-8 or p.y>BRIDGE_NEAR+8: return 0.0
	return BRIDGE_RISE*sin(PI*clampf((p.x-1233.0)/200.0,0.0,1.0))

func _bridge(c:CanvasItem) -> void:
	# The deck darkens the water beneath and just downstream of it.
	for i in range(6): c.draw_rect(Rect2(1266,790,134,112+i*6),Color(.02,.05,.07,.20))
	Woodland.shadow(c,ground_shadow,Vector2(1333,930),Vector2(240,46),1.0)
	c.draw_texture_rect_region(Rig.TEX,BRIDGE_RECT,Rig.PARTS.bridge[0],Color(.94,.95,.92))

func _bridge_front(c:CanvasItem) -> void:
	c.draw_texture_rect_region(Rig.TEX,BRIDGE_RECT,Rig.PARTS.bridge_front[0],Color(.94,.95,.92))
	for i in range(2):
		var at=Vector2([1238.0,1428.0][i],876.0)
		var flicker=.84+.10*sin(clock*7.1+i*3.0)+.06*sin(clock*12.3+i)
		Woodland.glow(c,glow,at,Vector2(76,76),Color(1.0,.72,.32,.46*flicker))
		Woodland.glow(c,glow,at+Vector2(0,38),Vector2(120,54),Color(1.0,.68,.32,.17*flicker))

func _river_rock(c:CanvasItem,p:Vector2,size:float) -> void:
	Woodland.prop(c,3,p,size*2.1,ambient_tint(p)*Color(.80,.88,.94))

func _reeds(c:CanvasItem,item:Dictionary) -> void:
	var p:Vector2=item.at
	var src:Rect2=Rig.PARTS.reeds[0]
	var size=src.size*(item.size/src.size.y)
	var sway=.10*sin(clock*1.7+p.y*.03)+.04*sin(clock*3.9+p.y)
	c.draw_set_transform_matrix(Transform2D(Vector2(-1 if item.flip else 1,0),Vector2(sway,1),origin+p))
	c.draw_texture_rect_region(Rig.TEX,Rect2(-size.x*.5,-size.y,size.x,size.y),src,ambient_tint(p)*Color(1.28,1.24,1.1))
	c.draw_set_transform(origin)

func draw(c:CanvasItem,cam:Vector2,hero:Vector2,t:float,looted:Dictionary,stage:int,bounds:Rect2,actors:Dictionary) -> void:
	var visible=Rect2(cam-Vector2(220,260),bounds.size+Vector2(440,520))
	origin=bounds.position-cam
	c.draw_set_transform(origin)
	var view=Rect2(cam,bounds.size)
	ground_batches.draw(c,view)
	if visible.intersects(BRIDGE_RECT):
		_bridge(c)

	shadow_batches.draw(c,view)
	for site in SITES:
		if visible.has_point(site.at): Woodland.glow(c,glow,site.at-Vector2(0,14),Vector2(170,82),Color(1.0,.70,.34,.17+.02*sin(clock*7.3)))
	if stage<4 and visible.has_point(Vector2(2740,350)):
		for i in range(8):
			c.draw_arc(Vector2(2740,350),132,i*TAU/8.0,i*TAU/8.0+.45,14,Color(.63,.5,.29,.23),2,true)
	for obj in PICKUPS:
		if visible.has_point(obj.at) and not looted.has(obj.id): _pickup(c,obj,t)
	_prepare_depth(visible,stage,hero,actors.companion)
	# All shadows must land on the ground, not on another actor's sprite.
	for item in depth_layers:
		match item.kind:
			"hero":
				var foot:Vector2=item.at-Vector2(0,bridge_rise(item.at))
				Woodland.shadow(c,ground_shadow,foot+Vector2(9,3),Vector2(55,29),.94)
				Woodland.shadow(c,ground_shadow,foot,Vector2(32,15),1.0)
			"companion":
				Woodland.shadow(c,ground_shadow,item.at+Vector2(3,-bridge_rise(item.at)),Vector2(31,16),.88)
			"beast":
				var boss=item.obj.kind=="Ember Sentinel"
				Woodland.shadow(c,ground_shadow,item.at+Vector2(4,-2),Vector2(108,29) if boss else Vector2(60,21),.65)
			"story": QuestArt.shadow(c,self,item)
	_focus_ring(c,actors.get("focus",{}))
	_dust(c,actors.get("dust",[]))
	# One Y-sorted stream, including player, companion, creatures and props.
	for item in depth_layers:
		match item.kind:
			"hero": _hero(c,item.at-Vector2(0,bridge_rise(item.at)),actors,t)
			"companion": Rig.snake(c,item.at+Vector2(0,4-bridge_rise(item.at)),.27 if actors.fire else .24,actors.facing,actors.fire,t,2.0 if actors.moving else 1.0,0.0,actor_tint(item.at),Transform2D(0.0,origin))
			"beast": _beast(c,item.obj,hero)
			"story":
				QuestArt.draw(c,self,item,quest,t)
				c.draw_set_transform(origin)
			_: _furnish(c,item,hero)
	for site in SITES:
		if visible.has_point(site.at): _smoke(c,site)
	_ambient_motes(c,view,t)
	for site in SITES:
		if visible.has_point(site.at): _house_marker(c,site,hero)
	c.draw_set_transform(Vector2.ZERO)

func _hero(c:CanvasItem,p:Vector2,actors:Dictionary,t:float) -> void:
	var phase=Woodland.gait_phase(actors.walk_time)
	var parent=Transform2D(0.0,origin)
	if absf(actors.direction.x)>absf(actors.direction.y):
		var pose=Rig.walk_pose(phase,t) if actors.moving else Rig.idle_pose(t)
		Rig.hero(c,p,HERO_SCALE,signf(actors.direction.x),pose,t,actor_tint(p),parent)
	else:
		Rig.hero_front(c,p,HERO_SCALE,actors.direction.y<0,actors.moving,phase,t,actor_tint(p),parent)

func _prepare_depth(visible:Rect2,stage:int,hero:Vector2,companion:Vector2) -> void:
	depth_layers.clear()
	for item in furnishings:
		if visible.has_point(item.at): depth_layers.append(item)
	for obj in ENCOUNTERS:
		var p=encounter_position(obj)
		if visible.grow(-120).has_point(p) and encounter_available(obj.id) and not (obj.id=="sentinel" and stage>=4):
			depth_layers.append({"kind":"beast","at":p,"obj":obj})
	for item in QuestArt.layers(quest,SITES):
		if visible.has_point(item.at): depth_layers.append(item)
	if visible.has_point(hero): depth_layers.append({"kind":"hero","at":hero})
	companion=on_bridge(companion)
	if visible.has_point(companion): depth_layers.append({"kind":"companion","at":companion})
	depth_layers.sort_custom(func(a,b): return a.at.y<b.at.y)
