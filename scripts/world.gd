extends RefCounted
## One continuous explorable district. Coordinates are world-space; camera
## only affects presentation. Encounters and pickups are optional interactions.
const Art = preload("res://scripts/art.gd")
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

func _init() -> void:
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

func _trail(c: CanvasItem, points: Array, wide: float) -> void:
	var path = PackedVector2Array(points)
	c.draw_polyline(path,Color("#3c4838"),wide+18,true)
	c.draw_polyline(path,Color("#796e50"),wide,true)
	c.draw_polyline(path,Color("#a1946b"),wide-12,true)

func _tree(c: CanvasItem,p:Vector2,variant:int) -> void:
	# Layered, pixel-inspired canopy shapes; trunks define the collision footprint.
	c.draw_circle(p+Vector2(8,9),34,Color(0.035,0.09,0.075,0.40))
	c.draw_rect(Rect2(p-Vector2(7,35),Vector2(14,38)),Color("#5d4c35"))
	c.draw_rect(Rect2(p+Vector2(-7,-2),Vector2(22,7)),Color("#51462f"))
	for j in range(3):
		var w = 37-j*4
		var q = p-Vector2(0,22+j*22)
		Art.poly(c,[q+Vector2(-w,12),q+Vector2(-w+7,-8),q+Vector2(-15,-30),q+Vector2(0,-45),q+Vector2(20,-28),q+Vector2(w,12)], [Color("#23443b"),Color("#2d5544"),Color("#39664b")][j].lightened(variant*.018))
		Art.line(c,q+Vector2(-w+4,10),q+Vector2(-12,-24),Color("#447052"),2)

func _house(c:CanvasItem,site:Dictionary) -> void:
	var p:Vector2=site.house
	var b=Rect2(p,Vector2(186,125))
	c.draw_rect(Rect2(p+Vector2(10,14),Vector2(196,125)),Color(0.05,0.11,0.09,.8))
	c.draw_rect(b,Color("#a99a77"))
	for x in range(0,186,22):
		c.draw_rect(Rect2(p+Vector2(x,25),Vector2(2,96)),Color("#827359"))
	c.draw_rect(Rect2(p+Vector2(0,104),Vector2(186,21)),Color("#5c624f"))
	var roof:Color=site.roof
	Art.poly(c,[p+Vector2(-13,18),p+Vector2(93,-54),p+Vector2(199,18),p+Vector2(192,33),p+Vector2(-6,33)],roof)
	for j in range(5):
		Art.line(c,p+Vector2(18+j*15,0-j*9),p+Vector2(166-j*15,0-j*9),roof.darkened(.15),2)
	Art.line(c,p+Vector2(93,-54),p+Vector2(199,18),roof.lightened(.3),3)
	for x in [27,137]:
		c.draw_rect(Rect2(p+Vector2(x,56),Vector2(25,30)),Color("#374c43"))
		c.draw_rect(Rect2(p+Vector2(x+4,60),Vector2(17,21)),Color("#e6bf76"))
		Art.line(c,p+Vector2(x+12,60),p+Vector2(x+12,81),Color("#6d674b"),2)
	c.draw_rect(Rect2(p+Vector2(78,78),Vector2(31,47)),Color("#2e3c35"))
	c.draw_rect(Rect2(p+Vector2(89,81),Vector2(4,40)),Color("#53664e"))
	c.draw_rect(Rect2(p+Vector2(70,125),Vector2(46,9)),Color("#aaa184"))
	c.draw_circle(site.at,17,Color("#263a32"))
	c.draw_arc(site.at,16,0,TAU,40,Color("#d2b978"),2)
	Art.centered(c,site.at+Vector2(0,37),site.name,20,Color("#e8e0c7"))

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
	var s=1.8 if boss else 1.0
	var b=p+Vector2(0,sin(t*3.5+p.x)*2)
	c.draw_circle(p+Vector2(0,8*s),23*s,Color(0.04,0.08,0.07,.55))
	Art.poly(c,[b+Vector2(-26,-6)*s,b+Vector2(-16,-23)*s,b+Vector2(10,-25)*s,b+Vector2(27,-8)*s,b+Vector2(20,13)*s,b+Vector2(-17,14)*s],Color("#64584b") if boss else Color("#52684d"))
	for i in [-1,1]:
		c.draw_rect(Rect2(b+Vector2(i*17-4,7)*s,Vector2(8,13)*s),Color("#243a32"))
		Art.poly(c,[b+Vector2(i*19,-19)*s,b+Vector2(i*25,-34)*s,b+Vector2(i*8,-22)*s],Color("#a89162"))
	c.draw_circle(b+Vector2(-6,-12)*s,3*s,Color("#f5b977"))
	c.draw_circle(b+Vector2(7,-12)*s,3*s,Color("#f5b977"))
	c.draw_circle(p+Vector2(0,-37*s),4,Color("#efb079"))

func draw(c:CanvasItem,cam:Vector2,hero:Vector2,t:float,looted:Dictionary,stage:int,bounds:Rect2=Rect2(0,0,1280,720)) -> void:
	var visible=Rect2(cam-Vector2(110,140),bounds.size+Vector2(220,280))
	c.draw_set_transform(bounds.position-cam)
	c.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("#324937"))
	# Large tile palette with seed-derived texture, not a static menu map.
	var minx=maxi(0,int(cam.x/96)-2)
	var miny=maxi(0,int(cam.y/96)-2)
	for ix in range(minx,mini(34,minx+int(ceil(bounds.size.x/96))+4)):
		for iy in range(miny,mini(21,miny+int(ceil(bounds.size.y/96))+4)):
			var q=Vector2(ix*96,iy*96)
			var f=(ix*11+iy*29+ix*iy*3)%11
			var col=Color("#344b3a").lightened(f*.009) if q.x<1260 else Color("#213d32").lightened(f*.014)
			c.draw_rect(Rect2(q,Vector2(96,96)),col)
			for k in range(15):
				var v=q+Vector2((k*29+ix*31)%94,(k*61+iy*17)%94)
				c.draw_rect(Rect2(v,Vector2(2+k%4,2)),col.lightened(.09 if k%3 else -.07))
	# A wide river with little ripples and a functional stone bridge.
	c.draw_rect(Rect2(1240,0,185,2000),Color("#655f43"))
	c.draw_rect(Rect2(1260,0,145,2000),Color("#244e59"))
	for j in range(maxi(0,int(cam.y/34)-2),mini(60,int(cam.y/34)+int(ceil(bounds.size.y/34))+4)):
		Art.line(c,Vector2(1270+(j*31)%65,j*34),Vector2(1320+(j*31)%65,j*34+2),Color("#447781"),2)
	_trail(c,[Vector2(180,780),Vector2(655,780),Vector2(1100,850),Vector2(1510,850),Vector2(1810,850),Vector2(2180,850),Vector2(2980,850)],68)
	_trail(c,[Vector2(400,550),Vector2(400,1120)],48)
	_trail(c,[Vector2(970,550),Vector2(970,1120)],48)
	_trail(c,[Vector2(2180,430),Vector2(2180,1620)],45)
	_trail(c,[Vector2(2180,430),Vector2(2480,340),Vector2(2740,350)],40)
	c.draw_rect(Rect2(1233,781,200,140),Color("#796e5e"))
	for i in range(12):
		c.draw_rect(Rect2(1236+i*16,785,14,130),Color("#ada78c").darkened((i%3)*.035))
	for y in [780,915]:
		c.draw_rect(Rect2(1228,y,208,7),Color("#c6b898"))
	# Plaza fountain and landmark ruins.
	c.draw_circle(Vector2(655,780),91,Color("#6d7964"))
	c.draw_circle(Vector2(655,780),71,Color("#a2a28a"))
	c.draw_circle(Vector2(655,780),57,Color("#2e646b"))
	c.draw_arc(Vector2(655,780),45,0,TAU,50,Color("#8da89c"),3)
	c.draw_circle(Vector2(655,780),15,Color("#aec3ae"))
	for x in [2580,2890]:
		c.draw_rect(Rect2(x,207,46,80),Color("#737767"))
		c.draw_rect(Rect2(x-8,200,62,20),Color("#a2a38b"))
	c.draw_arc(Vector2(2740,350),145,0,TAU,100,Color("#9e8053"),3)
	c.draw_arc(Vector2(2740,350),124,0,TAU,100,Color("#68674c"),2)
	for site in SITES:
		if visible.has_point(site.at): _house(c,site)
	for p in stones:
		if visible.has_point(p):
			Art.poly(c,[p-Vector2(18,4),p-Vector2(8,16),p+Vector2(11,-13),p+Vector2(18,4),p+Vector2(-10,9)],Color("#697364"))
	for obj in PICKUPS:
		if visible.has_point(obj.at) and not looted.has(obj.id): _pickup(c,obj,t)
	for obj in ENCOUNTERS:
		if visible.has_point(obj.at) and encounter_available(obj.id) and not (obj.id=="sentinel" and stage>=4): _beast(c,obj,t)
	# Tree canopy in two passes so the hero can walk behind trees.
	for i in range(trees.size()):
		if trees[i].y<hero.y and visible.has_point(trees[i]): _tree(c,trees[i],i%5)
	c.draw_set_transform(Vector2.ZERO)

func foreground(c:CanvasItem,cam:Vector2,hero:Vector2,bounds:Rect2=Rect2(0,0,1280,720)) -> void:
	var visible=Rect2(cam-Vector2(110,140),bounds.size+Vector2(220,280))
	c.draw_set_transform(bounds.position-cam)
	for i in range(trees.size()):
		if trees[i].y>=hero.y and visible.has_point(trees[i]): _tree(c,trees[i],i%5)
	c.draw_set_transform(Vector2.ZERO)
