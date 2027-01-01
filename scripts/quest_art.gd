extends RefCounted
## Draws story characters, places and portraits. Reads state, changes none.
const Quests = preload("res://scripts/quests.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
const Rig = preload("res://scripts/sprite_rig.gd")
const Art = preload("res://scripts/art.gd")
const PEOPLE = preload("res://assets/woodland/people.webp")
const Vault = preload("res://scripts/vault.gd")
const CELL = Vector2(160,264)
const FEET = Vector2(80,254)
const ACADEMY = preload("res://assets/woodland/academy.webp")
const SCHOOL = preload("res://scripts/academy_atlas.gd").PARTS
const STUDENTS = ["tova","osric","pell","extra0","extra1"]
const INDEX = {"maren":0,"ivara":1,"researcher":2,"stranger":3}
const STANDS = {"mentor":"ivara","heal":"maren","lab":"researcher"}
const WOUNDED = Color(1.25,1.45,1.35)
const YOUNG = Color(1.55,2.15,1.75)
const MOTHER = Color(1.35,2.05,2.10)
const Cave = preload("res://scripts/cave.gd")
const SILVER = Color("#cfeaf2")
const BLOOM = Color("#ffe7a8")

static func person(c:CanvasItem,who:String,feet:Vector2,scale_size:float,t:float,tint:Color=Color.WHITE) -> void:
	var breath=1.0+.010*sin(t*1.9+INDEX[who]*2.0)
	var size=CELL*Vector2(scale_size,scale_size*breath)
	c.draw_texture_rect_region(PEOPLE,Rect2(feet-FEET*Vector2(scale_size,scale_size*breath),size),Rect2(Vector2(CELL.x*INDEX[who],0),CELL),tint)

## Someone from the academy. `stride` counts steps, and 0 is standing still.
static func student(c:CanvasItem,who:String,feet:Vector2,scale_size:float,t:float,tint:Color=Color.WHITE,stride:float=0.0,parent:Transform2D=Transform2D.IDENTITY) -> void:
	var breath=1.0+.010*sin(t*1.9+who.length()*2.0)
	var hop=absf(sin(stride)) if stride!=0.0 else 0.0
	c.draw_set_transform_matrix(parent*Transform2D(.045*sin(stride) if stride!=0.0 else 0.0,feet-Vector2(0,hop*4.5)))
	var size=CELL*Vector2(scale_size,scale_size*breath)
	c.draw_texture_rect_region(ACADEMY,Rect2(-FEET*Vector2(scale_size,scale_size*breath),size),SCHOOL[who],tint)
	c.draw_set_transform_matrix(parent)

## Any other piece of the academy, standing on its bottom edge.
static func piece(c:CanvasItem,name:String,feet:Vector2,width:float,tint:Color=Color.WHITE) -> void:
	var src:Rect2=SCHOOL[name]
	var size=src.size*(width/src.size.x)
	c.draw_texture_rect_region(ACADEMY,Rect2(feet-Vector2(size.x*.5,size.y),size),src,tint)

## Entries for the world's depth-sorted stream.
static func layers(quest:Dictionary,sites:Array) -> Array[Dictionary]:
	var list:Array[Dictionary]=[]
	for site in sites:
		if STANDS.has(site.id) and not _out(STANDS[site.id],quest): list.append({"kind":"story","draw":"person","who":STANDS[site.id],"at":site.at+Vector2(62,-4)})
	for i in range(Quests.STONES.size()):
		var lit:bool=quest.step in ["bloom","brew"] or (quest.step=="stones" and i<Quests.stones_lit(quest.marks))
		list.append({"kind":"story","draw":"stone","at":Quests.STONES[i].at,"id":Quests.STONES[i].id,"lit":lit})
	if quest.marks.get("v_gate",false)!=true or quest.get("burn",9.0)<1.6: list.append({"kind":"story","draw":"gate","at":Vector2(2776,262)})
	else: list.append({"kind":"story","draw":"steps","at":Vector2(2776,250)})
	if quest.get("drain",false): list.append({"kind":"story","draw":"drain","at":Quests.SLUICE+Vector2(0,-14),"open":quest.marks.get("t_gate",false)==true})
	if quest.has("son"): list.append({"kind":"story","draw":"son","at":quest.son,"face":quest.get("son_face",1.0)})
	_yard(list,quest)
	if quest.get("talk","")=="outside": list.append({"kind":"story","draw":"mother","at":Quests.CAVE+Vector2(118,6)})
	var at=Quests.order(quest.step)
	if at>=Quests.order("patrol") and at<=Quests.order("heal"):
		var threatened:bool=quest.step=="patrol" and quest.marks.get("guarded",false)!=true
		list.append({"kind":"story","draw":"young","at":Quests.HOLLOW+Vector2(0,-26),"well":false})
		if threatened: list.append({"kind":"story","draw":"menace","at":Quests.HOLLOW+Vector2(96,-10)})
		if at>Quests.order("poultice") or quest.get("talk","")=="poultice" and quest.line>=2: list.append({"kind":"story","draw":"mother","at":Quests.HOLLOW+Vector2(26,-92)})
	if quest.step=="moss":
		for i in range(Quests.MOSS.size()):
			if quest.marks.get("moss%d" % i,false)!=true: list.append({"kind":"story","draw":"moss","at":Quests.MOSS[i]})
	if quest.step=="bloom":
		list.append({"kind":"story","draw":"bloom","at":Quests.GLADE})
		if quest.marks.get("elder",false)!=true: list.append({"kind":"story","draw":"elder","at":quest.elder.at})
	return list

## Ivara hands out the pairs herself, and Orrin spends the trial up a tower.
static func _out(who:String,quest:Dictionary) -> bool:
	return who=="ivara" and quest.get("yard","") in ["pairs","results"] or who=="researcher" and quest.get("yard","") in ["trial","results"]

static func _yard(list:Array[Dictionary],quest:Dictionary) -> void:
	var when:String=quest.get("yard","")
	list.append({"kind":"story","draw":"board","at":Vector2(770,346)})
	if when.is_empty(): return
	var add=func(draw_as,at,who=""): list.append({"kind":"story","draw":draw_as,"at":at,"who":who})
	add.call("student",Vector2(520,418),"extra0")
	add.call("student",Vector2(566,396),"extra1")
	match when:
		"pairs","results":
			add.call("person",Vector2(655,404),"ivara")
			if when=="pairs" or quest.get("talk","")=="results": add.call("tova",Vector2(588,456))
			add.call("student",Vector2(742,442),"osric")
			add.call("student",Vector2(806,414),"pell")
			add.call("tortoise",Vector2(842,432))
			add.call("lynx",Vector2(778,466) if when=="pairs" or quest.get("line",0)<8 else Vector2(836,404))
			if when=="results": add.call("umbrella",Vector2(478,470))
		"over":
			add.call("bench",Quests.BENCH-Vector2(0,34))
			add.call("tova",Quests.BENCH-Vector2(0,24))
			add.call("student",Vector2(812,440),"osric")
			add.call("student",Vector2(510,408),"pell")
			add.call("tortoise",Vector2(544,424))
			add.call("lynx",Vector2(470,416))

static func shadow(c:CanvasItem,world,item:Dictionary) -> void:
	var wide:float={"person":52.0,"stone":70.0,"young":42.0,"son":42.0,"mother":170.0,"menace":60.0,"elder":104.0,"moss":46.0,"bloom":44.0,"gate":120.0,"steps":1.0,"drain":70.0,"student":52.0,"tova":52.0,"tortoise":40.0,"lynx":56.0,"board":46.0,"bench":96.0,"umbrella":50.0}[item.draw]
	Woodland.shadow(c,world.ground_shadow,item.at+Vector2(3,0),Vector2(wide,wide*.36),.8)

static func draw(c:CanvasItem,world,item:Dictionary,quest:Dictionary,t:float) -> void:
	var p:Vector2=item.at
	var tint:Color=world.actor_tint(p)
	var parent=Transform2D(0.0,world.origin)
	match item.draw:
		"person": person(c,item.who,p,.345,t,tint)
		"student": student(c,item.who,p,.345,t+p.x,tint,0.0,parent)
		"tova":
			student(c,"tova",p,.345,t,tint,0.0,parent)
			Rig.kestrel(c,p+Vector2(21,-61),.25,1.0 if fmod(t,7.0)<4.5 else -1.0,0.0,1.0,.04*sin(t*2.1),tint,parent)
		"tortoise": piece(c,"tortoise",p+Vector2(0,3),42.0,tint)
		"lynx": piece(c,"lynx",p+Vector2(0,3),56.0,tint)
		"bench": piece(c,"bench",p+Vector2(0,4),92.0,tint)
		"board": piece(c,"notice",p+Vector2(0,4),52.0,tint)
		"umbrella":
			# Somebody at the back. All that can be seen of them is the umbrella.
			Art.poly(c,[p+Vector2(-15,0),p+Vector2(-12,-50),p+Vector2(12,-50),p+Vector2(15,0)],Color("#20242c")*tint)
			Art.poly(c,[p+Vector2(-12,-2),p+Vector2(-9,-48),p+Vector2(2,-48),p+Vector2(4,-2)],Color("#2f3541")*tint)
			var dome=PackedVector2Array()
			for i in range(17): dome.append(p+Vector2(cos(PI+i*PI/16.0)*37,-44+sin(PI+i*PI/16.0)*31))
			for i in range(1,8): dome.append(p+Vector2(37-i*9.25,-44-(5.0 if i%2 else 0.0)))
			Art.poly(c,dome,Color("#1b2029"))
			var inner=PackedVector2Array()
			for v in dome: inner.append(p+Vector2(0,-52)+(v-p-Vector2(0,-52))*.93)
			Art.poly(c,inner,Color("#3a4252")*tint)
			for i in range(1,4): c.draw_line(p+Vector2(0,-75),p+Vector2(-37+i*18.5,-45),Color("#232833"),1.5,true)
		"young":
			Woodland.glow(c,world.glow,p-Vector2(0,14),Vector2(190,130),Color(.80,1.0,.82,.20+.03*sin(t*1.7)))
			var hurt:bool=Quests.order(quest.step)<=Quests.order("heal") and not (quest.get("talk","")=="heal" and quest.line>=1)
			Rig.snake(c,p+Vector2(0,4),.29,1,false,t*(.45 if hurt else 1.0),.5 if hurt else 1.6,0.0,tint*(WOUNDED if hurt else YOUNG),parent)
		"son": Rig.snake(c,p+Vector2(0,4),.29,item.face,false,t*1.2,1.7,0.0,tint*YOUNG,parent)
		"mother": Rig.snake(c,p+Vector2(0,10),.86,-1,false,t*.6,.7,0.0,tint*MOTHER,parent)
		"menace": Rig.beast(c,"thornback",p,.285,-1,Rig.beast_idle(t*1.4),t,tint,parent)
		"elder":
			var pose=Rig.beast_walk(t*3.4,.7) if quest.elder.walking else Rig.beast_idle(t)
			var eye=Rig.beast(c,"thornback",p,.43,quest.elder.face,pose,t,tint*Color(.86,.80,.90),parent)
			Woodland.glow(c,world.glow,eye,Vector2.ONE*60.0,Color(1.0,.60,.30,.85))
			if quest.alert>0.0:
				var mark=p-Vector2(0,124)
				c.draw_circle(mark,13,Color(.05,.08,.09,.85))
				c.draw_arc(mark,13,-PI*.5,-PI*.5+TAU*quest.alert,28,Color("#ff8a5c"),4,true)
				Art.poly(c,[mark+Vector2(-3,-7),mark+Vector2(3,-7),mark+Vector2(1,2),mark+Vector2(-1,2)],Color("#ffd9a0"))
				c.draw_circle(mark+Vector2(0,5),1.7,Color("#ffd9a0"))
		"moss":
			Woodland.prop(c,3,p+Vector2(0,4),20.0,tint*Color(.8,.9,.95))
			for i in range(9):
				var q=p+Vector2(cos(i*2.4)*(6+i*1.5),-7+sin(i*2.4)*(3+i*.5))
				c.draw_circle(q,3.6,Color("#3f7a68"))
				c.draw_circle(q+Vector2(-.8,-1.2),2.3,Color("#9fdcc4"))
			Woodland.glow(c,world.glow,p-Vector2(0,8),Vector2(76,52),Color(SILVER,.34+.12*sin(t*2.2+p.y)))
		"gate": Vault.thorn_wall(c,world.glow,p,132.0,quest.get("burn",-1.0) if quest.marks.get("v_gate",false)==true else -1.0,tint*Color(1.05,1.0,.95),t)
		"drain":
			# A squat stone doorway set into the bank.
			var arch=PackedVector2Array([p+Vector2(-46,4),p+Vector2(-46,-44)])
			for i in range(13): arch.append(p+Vector2(cos(PI+i*PI/12.0)*46,-44+sin(PI+i*PI/12.0)*30))
			arch.append(p+Vector2(46,4))
			Art.poly(c,arch,Color("#171b20"))
			var inner=PackedVector2Array()
			for v in arch: inner.append(p+(v-p)*.93)
			Art.poly(c,inner,Color("#66706e")*tint)
			for i in range(9):
				var a=PI+i*PI/8.0
				c.draw_line(p+Vector2(cos(a)*30,-42+sin(a)*19),p+Vector2(cos(a)*43,-43+sin(a)*28),Color("#39413f")*tint,1.8,true)
			var hole=PackedVector2Array()
			for v in arch: hole.append(p+(v-p)*Vector2(.62,.66))
			Art.poly(c,hole,Color(.02,.05,.07) if item.open else Color("#40584f")*tint)
			if item.open:
				for i in range(3): c.draw_line(p+Vector2(-26+i*3,-2-i*8),p+Vector2(26-i*3,-2-i*8),Color(.40,.55,.60,.8-.22*i),4,true)
				Woodland.glow(c,world.glow,p-Vector2(0,18),Vector2(150,110),Color(.35,.85,1.0,.34+.05*sin(t*1.8)))
			else:
				c.draw_line(p+Vector2(0,1),p+Vector2(0,-46),Color("#22332d"),2.4,true)
				c.draw_circle(p+Vector2(7,-20),2.6,Color("#c9a765"))
			for i in range(8): c.draw_circle(p+Vector2(-40+i*11.5,-46-sin(i*.45)*24),4.6,Color("#5f8450")*tint)
			for i in range(5):
				for s in [-1.0,1.0]: c.draw_line(p+Vector2(s*(44+i*5),7),p+Vector2(s*(46+i*6)+sin(t*1.6+i)*2,-26-i%3*9),Color("#7c9152")*tint,2.4,true)
		"steps":
			c.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(0,.40),world.origin+p+Vector2(0,20)))
			c.draw_circle(Vector2.ZERO,44,Color(.02,.03,.05,.95))
			for i in range(4): c.draw_arc(Vector2(0,10-i*13),40-i*6,.35,PI-.35,20,Color(.42,.48,.52,.75-.17*i),5,true)
			c.draw_set_transform(world.origin)
			Woodland.glow(c,world.glow,p+Vector2(0,4),Vector2(170,120),Color(.45,.70,1.0,.34+.06*sin(t*1.6)))
		"stone": _stone(c,world,p,item,t,tint)
		"bloom": _bloom(c,world,p,t)

static func _stone(c:CanvasItem,world,p:Vector2,item:Dictionary,t:float,tint:Color) -> void:
	# Worn upright slab: silhouette, lit left face, chipped top and carving.
	var body=[Vector2(-21,2),Vector2(-24,-36),Vector2(-19,-70),Vector2(-7,-83),Vector2(8,-80),Vector2(20,-66),Vector2(23,-30),Vector2(20,3)]
	var ink=PackedVector2Array();var main=PackedVector2Array()
	for v in body:
		ink.append(p+v*1.07+Vector2(0,2))
		main.append(p+v)
	Art.poly(c,ink,Color("#161a20"))
	Art.poly(c,main,Color("#59625f")*tint)
	Art.poly(c,PackedVector2Array([main[0],main[1],main[2],main[3],p+Vector2(-9,-60),p+Vector2(-12,-20),p+Vector2(-10,2)]),Color("#747d74")*tint)
	Art.poly(c,PackedVector2Array([main[5],main[6],main[7],p+Vector2(8,2),p+Vector2(13,-30)]),Color("#3f474a")*tint)
	for i in range(8): c.draw_circle(p+Vector2(-16+fposmod(i*13.7,33),-4-fposmod(i*7.9,20)),3.2,Color("#5d7a4c")*tint)
	var col=Color("#ffd27a") if item.lit else Color("#2b3236")
	var m=p+Vector2(0,-46)
	match item.id:
		"wave":
			for k in range(3):
				var line=PackedVector2Array()
				for i in range(9): line.append(m+Vector2(-11+i*2.8,-7+k*7+sin(i*1.5)*2.6))
				c.draw_polyline(line,col,2.4,true)
		"sun":
			c.draw_arc(m+Vector2(0,4),6.5,PI,TAU,14,col,2.6,true)
			c.draw_line(m+Vector2(-12,5),m+Vector2(12,5),col,2.4,true)
			for i in range(5):
				var ray=Vector2.from_angle(PI+PI*(i+.5)/5.0)
				c.draw_line(m+Vector2(0,4)+ray*9.5,m+Vector2(0,4)+ray*14.5,col,2.2,true)
		"root":
			c.draw_line(m+Vector2(0,-12),m+Vector2(0,0),col,2.8,true)
			for s in [-1.0,1.0]:
				c.draw_polyline(PackedVector2Array([m,m+Vector2(5*s,5),m+Vector2(5*s,12)]),col,2.2,true)
				c.draw_polyline(PackedVector2Array([m,m+Vector2(11*s,3),m+Vector2(12*s,9)]),col,2.2,true)
	if item.lit:
		var f=.85+.15*sin(t*6.3+p.x)
		Woodland.glow(c,world.glow,m,Vector2(150,150),Color(1,.72,.34,.42*f))
		for i in range(6):
			var u=fposmod(t*.35+i*.17,1.0)
			c.draw_circle(p+Vector2(sin(i*5.0+t)*15,-60-u*70),1.8*(1-u)+.5,Color(1,.82,.5,1-u))

static func _bloom(c:CanvasItem,world,p:Vector2,t:float) -> void:
	var sway=sin(t*1.4)*2.0
	var head=p+Vector2(sway,-40)
	Woodland.glow(c,world.glow,head,Vector2(230,190),Color(BLOOM,.42+.08*sin(t*1.8)))
	for s in [-1.0,1.0]:
		Art.poly(c,[p,p+Vector2(9*s,-16),p+Vector2(25*s,-20),p+Vector2(12*s,-7)],Color("#2f5c40"))
		Art.poly(c,[p+Vector2(2*s,-2),p+Vector2(10*s,-15),p+Vector2(23*s,-19)],Color("#5b9464"))
	c.draw_polyline(PackedVector2Array([p,p+Vector2(sway*.4,-20),head]),Color("#1c3527"),5,true)
	c.draw_polyline(PackedVector2Array([p,p+Vector2(sway*.4,-20),head]),Color("#6da06a"),2.6,true)
	for ring in range(2):
		for i in range(6):
			var a=-PI*.5+(i-2.5)*(.50-.10*ring)
			var tip=head+Vector2.from_angle(a)*(27.0-ring*7)
			var side=Vector2.from_angle(a).orthogonal()*(6.4-ring)
			var mid=head.lerp(tip,.55)
			Art.poly(c,[head,mid+side*1.18,tip+Vector2.from_angle(a)*1.6,mid-side*1.18],Color("#8a5a2c"))
			Art.poly(c,[head,mid+side,tip,mid-side],[Color("#f3b65c"),Color("#ffe9b0")][ring])
	c.draw_circle(head,5,Color("#fffbe6"))
	for i in range(8):
		var u=fposmod(t*.22+i*.125,1.0)
		c.draw_circle(head+Vector2(sin(i*3.9+t*.8)*30*(.4+u),-u*70),1.7*(1-u)+.6,Color(1,.95,.7,1-u))

## The ground the guardian can see, drawn under every actor.
static func sight(c:CanvasItem,quest:Dictionary,shift:Vector2=Vector2.ZERO) -> void:
	if quest.step!="bloom" or quest.marks.get("elder",false)==true: return
	var half=acos(Quests.SIGHT_COS)
	var mid=0.0 if quest.elder.face>0 else PI
	var edge=PackedVector2Array([quest.elder.at+shift])
	for i in range(19): edge.append(quest.elder.at+shift+Vector2.from_angle(mid-half+half*2.0*i/18.0)*Quests.SIGHT)
	var hot=Color("#ffcf7a").lerp(Color("#ff6a45"),quest.alert)
	c.draw_colored_polygon(edge,Color(hot,.13+.16*quest.alert))
	c.draw_polyline(edge.slice(1),Color(hot,.45),2,true)

static func portrait(c:CanvasItem,who:String,at:Vector2,face:float,t:float,mood:Dictionary) -> void:
	match who:
		"you":
			# Bust only: the text panel covers the rest.
			var src:Rect2=Rig.PARTS.down0[0]
			src.size.y=122
			c.draw_texture_rect_region(Rig.TEX,Rect2(at+Vector2(-src.size.x,-228+2*sin(t*1.9)),src.size*2.0),src)
		"mother": Rig.snake(c,at+Vector2(-40,24),2.0,face,false,t*.6,.7,0.0,MOTHER)
		"warden":
			Rig.serpent(c,at+Vector2(-150 if face<0 else 150,176),1.42,face,Rig.serpent_pose(t*.6),t*.6,Color(.98,1.0,.92))
		"beast": Rig.snake(c,at+Vector2(-40,-8),1.5,face,true,t,1.3,.10+.08*sin(t*1.7))
		"tova","osric","pell":
			var src:Rect2=SCHOOL[who]
			c.draw_texture_rect_region(ACADEMY,Rect2(at+Vector2(-CELL.x,-262+2*sin(t*1.9)),Vector2(CELL.x,140)*2.0),Rect2(src.position,Vector2(CELL.x,140)))
			if who=="tova": Rig.kestrel(c,at+Vector2(96,-104+2*sin(t*1.9)),1.15,-1.0,0.0,1.0,.05*sin(t*2.3))
		"proctor": Rig.proctor(c,at+Vector2(0,330),1.16,face,Rig.proctor_pose(t))
		"maren","ivara","researcher","stranger": c.draw_texture_rect_region(PEOPLE,Rect2(at+Vector2(-CELL.x,-262+2*sin(t*1.9)),Vector2(CELL.x,140)*2.0),Rect2(CELL.x*INDEX[who],0,CELL.x,140))
