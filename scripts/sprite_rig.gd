extends RefCounted
## Cut-out and mesh animation built from the approved woodland sprites.
## Presentation only: poses are pure functions of the state passed in.
##
## Every `draw` helper takes the canvas transform already in use as `parent`
## and restores it, so rigs can be mixed freely with depth-sorted scenery.
const TEX = preload("res://assets/woodland/rigs.webp")
const PARTS = preload("res://scripts/rig_atlas.gd").PARTS
# The Rooted Cave's beasts share the Thornback's outline, so they share its rig.
const CAVE = preload("res://assets/woodland/cave.webp")
const CAVE_PARTS = preload("res://scripts/cave_atlas.gd").PARTS
# The Trial Hall's beasts do too. Their eyes sit a little differently.
const ACADEMY = preload("res://assets/woodland/academy.webp")
const ACADEMY_PARTS = preload("res://scripts/academy_atlas.gd").PARTS
const EYES = {"ram":Vector2(51,133)}
const DOWN = PI*.5

# --- Hero -----------------------------------------------------------------
# Joint positions, in source-sprite pixels.
const GROUND = Vector2(150,294)
const HIP = Vector2(148,218)
const NECK = Vector2(166,124)
const SHOULDER = Vector2(157,156)
const ELBOW = Vector2(157,191)
const GRIP = Vector2(160,214)
const THIGH = Vector2(145,221)
const KNEE = Vector2(141,243)
const FAR_HIP = Vector2(163,219)
const FAR_SHOULDER = Vector2(177,160)
const FIST_ELBOW = Vector2(190,184)
const SWORD_REST = .55
const FIST_REST = .46
const TIP = Vector2(241,263)
const FAR_TINT = Color(.66,.68,.74)

# Angles are absolute (0 points forward, PI/2 points down), except `lean`,
# `head`, and legs, where positive leans/swings forward.
static func rest_pose() -> Dictionary:
	return {"hip":Vector2.ZERO,"lift":0.0,"lean":0.0,"head":0.0,
		"near":0.0,"near_knee":0.0,"far":0.0,"far_knee":0.0,
		"arm":DOWN,"fore":DOWN-.05,"blade":SWORD_REST,"off_arm":DOWN+.25,"off_fore":DOWN-.5,
		"cape":0.0,"flutter":1.0,"spin":0.0}

static func blend(a:Dictionary,b:Dictionary,weight:float) -> Dictionary:
	var out={}
	for key in a: out[key]=lerp(a[key],b[key],weight)
	return out

static func idle_pose(t:float) -> Dictionary:
	var pose=rest_pose()
	var breath=sin(t*2.4)
	pose.lean=.012*breath
	pose.head=.02*sin(t*2.4-.6)
	pose.arm+=.03*breath
	pose.blade+=.035*sin(t*2.4-.4)
	return pose

## phase advances by TAU per full stride (two steps).
static func walk_pose(phase:float,t:float) -> Dictionary:
	var pose=rest_pose()
	var swing=sin(phase)
	pose.near=.60*swing
	pose.far=-.60*swing
	pose.near_knee=.10+.95*maxf(0.0,cos(phase))
	pose.far_knee=.10+.95*maxf(0.0,-cos(phase))
	pose.lean=.07
	pose.head=-.035+.03*sin(phase*2.0)
	pose.arm=DOWN+.36*swing
	pose.fore=pose.arm-.22
	pose.blade=SWORD_REST+.16*swing
	pose.off_arm=DOWN-.50*swing
	pose.off_fore=pose.off_arm-.65
	pose.cape=.16+.05*sin(phase*2.0+.7)
	pose.flutter=1.6
	return pose

static func around(pivot:Vector2,angle:float) -> Transform2D:
	return Transform2D(angle,pivot)*Transform2D(0.0,-pivot)

static func attach(source:Vector2,target:Vector2,angle:float) -> Transform2D:
	return Transform2D(angle,target)*Transform2D(0.0,-source)

static func _part(c:CanvasItem,base:Transform2D,name:String,tint:Color) -> void:
	var src:Rect2=PARTS[name][0]
	c.draw_set_transform_matrix(base)
	c.draw_texture_rect_region(TEX,Rect2(PARTS[name][1],src.size),src,tint)

static func _sole(leg:Transform2D,shin:Transform2D) -> float:
	var foot=leg*shin
	return maxf((foot*Vector2(121,292)).y,(foot*Vector2(157,292)).y)

## Returns useful attachment points in the parent's coordinates.
static func hero(c:CanvasItem,feet:Vector2,scale_size:float,face:float,pose:Dictionary,t:float,tint:Color=Color.WHITE,parent:Transform2D=Transform2D.IDENTITY) -> Dictionary:
	var near_leg=attach(THIGH,THIGH+pose.hip,-pose.near)
	var far_leg=attach(THIGH,FAR_HIP+pose.hip,-pose.far)
	var near_shin=around(KNEE,pose.near_knee)
	var far_shin=around(KNEE,pose.far_knee)
	# Plant whichever foot is lowest; bob emerges from the leg geometry.
	var drop=GROUND.y-maxf(_sole(near_leg,near_shin),_sole(far_leg,far_shin))-pose.lift
	var root=Transform2D(0.0,feet)*Transform2D(Vector2(face*scale_size,0),Vector2(0,scale_size),Vector2.ZERO)*Transform2D(0.0,-GROUND)
	if absf(pose.spin)>.001: root=root*around(Vector2(150,218),pose.spin)
	root=parent*root*Transform2D(0.0,Vector2(0,drop))
	var torso=root*Transform2D(0.0,pose.hip)*around(HIP,pose.lean)
	var sleeve=torso*around(SHOULDER,pose.arm-DOWN-pose.lean)
	var fore=sleeve*around(ELBOW,pose.fore-pose.arm)
	var sword=fore*around(GRIP,(pose.blade-SWORD_REST)-(pose.fore-DOWN))
	var off_arm=torso*attach(SHOULDER,FAR_SHOULDER,pose.off_arm-DOWN-pose.lean)
	var off_fore=off_arm*attach(FIST_ELBOW,ELBOW,(pose.off_fore-FIST_REST)-(pose.off_arm-DOWN))
	var far=Color(tint.r*FAR_TINT.r,tint.g*FAR_TINT.g,tint.b*FAR_TINT.b,tint.a)
	_cape(c,torso,pose,t,tint)
	_part(c,off_arm,"sleeve",far)
	_part(c,off_fore,"fist",far)
	_part(c,root*far_leg*far_shin,"shin",far)
	_part(c,root*far_leg,"thigh",far)
	_part(c,root*near_leg,"thigh",tint)
	_part(c,root*near_leg*near_shin,"shin",tint)
	_part(c,torso*around(NECK,pose.head),"head",tint)
	_part(c,torso,"torso",tint)
	_part(c,sword,"sword",tint)
	_part(c,sleeve,"sleeve",tint)
	_part(c,fore,"fore",tint)
	c.draw_set_transform_matrix(parent)
	var inverse=parent.affine_inverse()
	return {"shoulder":inverse*(sleeve*SHOULDER),"grip":inverse*(fore*GRIP),"tip":inverse*(sword*TIP)}

static func _cape(c:CanvasItem,torso:Transform2D,pose:Dictionary,t:float,tint:Color) -> void:
	var src:Rect2=PARTS.cape[0]
	var origin:Vector2=PARTS.cape[1]
	var points=PackedVector2Array()
	for y in range(7):
		for x in range(6):
			var q=origin+src.size*Vector2(x/5.0,y/6.0)
			var loose=clampf((q-Vector2(142,158)).length()/95.0-.12,0.0,1.0)
			var wave=t*5.2-loose*3.4
			q=around(Vector2(140,160),pose.cape*loose)*q
			q+=Vector2(sin(wave)*4.5,cos(wave*.9+1.0)*3.5)*loose*pose.flutter
			points.append(q)
	c.draw_set_transform_matrix(torso)
	_mesh(c,points,src,6,7,tint)

# UVs and indices never change, so each grid is laid out once.
static var _grids: Dictionary = {}

static func _grid(src:Rect2,columns:int,rows:int,texture:Texture2D) -> Array:
	var key=[texture,src]
	if _grids.has(key): return _grids[key]
	var uvs=PackedVector2Array()
	var indices=PackedInt32Array()
	var sheet=texture.get_size()
	for y in range(rows):
		for x in range(columns):
			uvs.append((src.position+src.size*Vector2(x/float(columns-1),y/float(rows-1)))/sheet)
			if x<columns-1 and y<rows-1:
				var i=y*columns+x
				indices.append_array(PackedInt32Array([i,i+1,i+columns+1,i,i+columns+1,i+columns]))
	_grids[key]=[indices,uvs]
	return _grids[key]

static func _mesh(c:CanvasItem,points:PackedVector2Array,src:Rect2,columns:int,rows:int,tint:Color,texture:Texture2D=TEX) -> void:
	var grid=_grid(src,columns,rows,texture)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),grid[0],points,PackedColorArray([tint]),grid[1],PackedInt32Array(),PackedFloat32Array(),texture.get_rid())

# --- Front/back walking ---------------------------------------------------
const FRONT_ORIGIN = {"down0":Vector2(149,317),"down1":Vector2(173,321),"down2":Vector2(173,321),"down3":Vector2(173,321),
	"up0":Vector2(148,315),"up1":Vector2(190,299),"up2":Vector2(190,299),"up3":Vector2(190,299)}

static func front_frame(up:bool,moving:bool,phase:float) -> String:
	if not moving: return "up0" if up else "down0"
	return ("up" if up else "down")+str([2,1,3,1][int(floor(fposmod(phase,TAU)/TAU*4.0))%4])

static func hero_front(c:CanvasItem,feet:Vector2,scale_size:float,up:bool,moving:bool,phase:float,t:float,tint:Color=Color.WHITE,parent:Transform2D=Transform2D.IDENTITY) -> void:
	var name=front_frame(up,moving,phase)
	# Squash on contact, rise while passing, and a slight shoulder roll.
	var rise=.5-.5*cos(phase*2.0+.5) if moving else .5+.5*sin(t*2.4)
	var stretch=1.0+(.032*(rise-.5) if moving else .014*(rise-.5))
	var roll=.035*sin(phase) if moving else 0.0
	var base=Transform2D(roll*.6,feet-Vector2(0,rise*1.6 if moving else 0.0))*Transform2D(Vector2(scale_size/sqrt(stretch),0),Vector2(0,scale_size*stretch),Vector2.ZERO)
	_part(c,parent*base*Transform2D(0.0,-FRONT_ORIGIN[name]),name,tint)
	c.draw_set_transform_matrix(parent)

# --- Quadruped ------------------------------------------------------------
const BEAST_COLUMNS = 15
const BEAST_ROWS = 11
const BEAST_FEET = Vector2(150,244)
const BEAST_NECK = Vector2(92,142)
const BEAST_EYE = Vector2(33,144)
static var _skin_at: PackedVector2Array
static var _skin_limb: PackedInt32Array
static var _skin_leg: PackedFloat32Array
static var _skin_head: PackedFloat32Array
static var _skin_body: PackedFloat32Array
static var _skin_leaf: PackedFloat32Array

static func _build_skin() -> void:
	var size:Vector2=PARTS.thornback[0].size
	for y in range(BEAST_ROWS):
		for x in range(BEAST_COLUMNS):
			var q=size*Vector2(x/float(BEAST_COLUMNS-1),y/float(BEAST_ROWS-1))
			var limb=0
			if q.x>210: limb=3
			elif q.x>148+(206-q.y)*.6: limb=2
			elif q.x>86: limb=1
			_skin_at.append(q)
			_skin_limb.append(limb)
			_skin_leg.append(smoothstep(158.0,218.0,q.y))
			_skin_head.append(1.0-smoothstep(52.0,122.0,q.x-maxf(0.0,130.0-q.y)*.75))
			_skin_body.append(1.0-smoothstep(150.0,236.0,q.y))
			_skin_leaf.append(smoothstep(95.0,20.0,q.y)*smoothstep(110.0,170.0,q.x))

static func beast_pose() -> Dictionary:
	return {"swing":[0.0,0.0,0.0,0.0],"lift":[0.0,0.0,0.0,0.0],"crouch":0.0,"surge":0.0,"head":0.0,"tilt":0.0,"squash":1.0}

static func beast_idle(t:float,seed_value:float=0.0) -> Dictionary:
	var pose=beast_pose()
	pose.crouch=2.6*sin(t*2.1+seed_value)
	pose.head=.035*sin(t*2.1+seed_value-.7)
	return pose

static func beast_walk(phase:float,power:float) -> Dictionary:
	var pose=beast_pose()
	for i in range(4):
		var a=phase+[0.0,PI,PI*1.15,PI*.15][i]
		pose.swing[i]=sin(a)*21.0*power
		pose.lift[i]=maxf(0.0,cos(a))*15.0*power
	pose.crouch=3.0*sin(phase*2.0)*power
	pose.head=.05*sin(phase*2.0-.8)*power
	return pose

## The source art looks left. Returns the eye in the parent's coordinates.
static func beast(c:CanvasItem,name:String,feet:Vector2,scale_size:float,face:float,pose:Dictionary,t:float,tint:Color=Color.WHITE,parent:Transform2D=Transform2D.IDENTITY) -> Vector2:
	var head=around(BEAST_NECK,-pose.head)
	var base=Transform2D(0.0,feet)*Transform2D(face*pose.tilt,Vector2.ZERO)*Transform2D(Vector2(-face*scale_size,0),Vector2(0,scale_size*pose.squash),Vector2.ZERO)*Transform2D(0.0,-BEAST_FEET)
	if _skin_at.is_empty(): _build_skin()
	# Source faces left, so a forward swing moves a paw toward -x.
	var paws=PackedVector2Array()
	for i in range(4): paws.append(Vector2(-pose.swing[i],-pose.lift[i]))
	var core=Vector2(-pose.surge,pose.crouch)
	var points:PackedVector2Array=_skin_at.duplicate()
	for i in range(points.size()):
		var q:Vector2=points[i]
		var w:float=_skin_head[i]
		if w>0.0: q=q.lerp(head*q,w)
		w=_skin_leaf[i]
		if w>0.0: q.x+=sin(t*2.7+q.x*.05)*2.2*w
		w=_skin_leg[i]
		if w>0.0: q+=paws[_skin_limb[i]]*w
		points[i]=q+core*_skin_body[i]
	c.draw_set_transform_matrix(parent*base)
	if ACADEMY_PARTS.has(name): _mesh(c,points,ACADEMY_PARTS[name],BEAST_COLUMNS,BEAST_ROWS,tint,ACADEMY)
	elif CAVE_PARTS.has(name): _mesh(c,points,CAVE_PARTS[name],BEAST_COLUMNS,BEAST_ROWS,tint,CAVE)
	else: _mesh(c,points,PARTS[name][0],BEAST_COLUMNS,BEAST_ROWS,tint)
	c.draw_set_transform_matrix(parent)
	return base*(head*EYES.get(name,BEAST_EYE)+Vector2(-pose.surge,pose.crouch))

# --- The kestrel ----------------------------------------------------------
## `beat` runs from 1, wings up, to -1, wings down. `fold` lays them along the
## tail, for perching and for a dive. The source looks right.
static func kestrel(c:CanvasItem,at:Vector2,scale_size:float,face:float,beat:float,fold:float,tilt:float,tint:Color=Color.WHITE,parent:Transform2D=Transform2D.IDENTITY) -> void:
	var base=parent*Transform2D(0.0,at)*Transform2D(Vector2(face*scale_size,0),Vector2(0,scale_size),Vector2.ZERO)*Transform2D(tilt,Vector2.ZERO)
	var body:Rect2=ACADEMY_PARTS.pigeon
	var wing:Rect2=ACADEMY_PARTS.wing
	var root=Vector2(-6,-10)
	for near in [false,true]:
		if near:
			c.draw_set_transform_matrix(base)
			c.draw_texture_rect_region(ACADEMY,Rect2(-body.size*.5,body.size),body,tint)
		# Up is the wing as painted, down is the same wing turned under, and
		# folded it lies back along the tail.
		var turn=lerpf(.10*beat,-.98,fold)
		var span=Vector2(lerpf(1.0,.80,fold),lerpf(clampf(beat,-.85,1.0),.74,fold))
		c.draw_set_transform_matrix(base*Transform2D(0.0,root+(Vector2.ZERO if near else Vector2(9,-3)))*Transform2D(turn,Vector2.ZERO)*Transform2D(Vector2(span.x,0),Vector2(0,span.y),Vector2.ZERO)*Transform2D(0.0,-Vector2(84,108)))
		var shade=tint if near else Color(tint.r*.68,tint.g*.70,tint.b*.76,tint.a)
		if near or fold<.6: c.draw_texture_rect_region(ACADEMY,Rect2(Vector2.ZERO,wing.size),wing,shade)
	c.draw_set_transform_matrix(parent)

## A steady wingbeat: quick down, slower up.
static func wingbeat(t:float,speed:float=11.0) -> float:
	return .10+.90*sin(t*speed+.5*sin(t*speed))

# --- The Proctor ----------------------------------------------------------
const PROCTOR_FEET = Vector2(115,312)
const PROCTOR_NECK = Vector2(115,22)
const PROCTOR_SHOULDERS = [Vector2(205,50),Vector2(25,50)]

## `rod` and `off` are arm angles from hanging, forward positive. `point` turns
## the rod in the hand, and `glide` leans the whole casting, which has no feet.
static func proctor_pose(t:float) -> Dictionary:
	return {"rod":.34+.03*sin(t*1.6),"off":-.10-.03*sin(t*1.6),"point":0.0,"lean":.012*sin(t*1.1),"head":.05*sin(t*.9),"rise":2.0*sin(t*1.6),"drop":0.0}

static func proctor(c:CanvasItem,feet:Vector2,scale_size:float,face:float,pose:Dictionary,tint:Color=Color.WHITE,parent:Transform2D=Transform2D.IDENTITY) -> Dictionary:
	var base=parent*Transform2D(0.0,feet)*Transform2D(Vector2(face*scale_size,0),Vector2(0,scale_size),Vector2.ZERO)*Transform2D(0.0,-PROCTOR_FEET+Vector2(0,pose.drop))*around(PROCTOR_FEET,pose.lean)
	var arm:Rect2=ACADEMY_PARTS.proctor_arm
	var rod:Rect2=ACADEMY_PARTS.proctor_rod
	var body:Rect2=ACADEMY_PARTS.proctor
	var head:Rect2=ACADEMY_PARTS.proctor_head
	var far=Color(tint.r*.74,tint.g*.76,tint.b*.82,tint.a)
	c.draw_set_transform_matrix(base*Transform2D(-pose.off,PROCTOR_SHOULDERS[1])*Transform2D(0.0,-Vector2(30,22)))
	c.draw_texture_rect_region(ACADEMY,Rect2(Vector2.ZERO,arm.size),arm,far)
	c.draw_set_transform_matrix(base)
	c.draw_texture_rect_region(ACADEMY,Rect2(Vector2.ZERO,body.size),body,tint)
	var bell=base*Transform2D(pose.head,PROCTOR_NECK+Vector2(0,pose.rise))*Transform2D(0.0,-Vector2(75,138))
	c.draw_set_transform_matrix(bell)
	c.draw_texture_rect_region(ACADEMY,Rect2(Vector2.ZERO,head.size),head,tint)
	var held=base*Transform2D(-pose.rod,PROCTOR_SHOULDERS[0])*Transform2D(0.0,-Vector2(30,22))
	var staff=held*Transform2D(pose.rod+pose.point,Vector2(30,150))*Transform2D(0.0,-Vector2(22,96))
	c.draw_set_transform_matrix(staff)
	c.draw_texture_rect_region(ACADEMY,Rect2(Vector2.ZERO,rod.size),rod,tint)
	c.draw_set_transform_matrix(held)
	c.draw_texture_rect_region(ACADEMY,Rect2(Vector2.ZERO,arm.size),arm,tint)
	c.draw_set_transform_matrix(parent)
	var inverse=parent.affine_inverse()
	return {"eye":inverse*(bell*Vector2(75,64)),"tip":inverse*(staff*Vector2(22,4)),"mouth":inverse*(bell*Vector2(75,130))}

# --- Companion ------------------------------------------------------------
## Slithering strip mesh. `strike` (0..1) raises and extends the head.
static func snake(c:CanvasItem,feet:Vector2,scale_size:float,face:float,awakened:bool,t:float,speed:float=1.0,strike:float=0.0,tint:Color=Color.WHITE,parent:Transform2D=Transform2D.IDENTITY) -> Vector2:
	var name="hydra" if awakened else "snake"
	var src:Rect2=PARTS[name][0]
	var points=PackedVector2Array()
	var amplitude=lerpf(2.6,6.5,clampf(speed-1.0,0.0,1.0))
	var tail_y=src.size.y*.84
	for y in range(4):
		for x in range(15):
			var u=x/14.0
			var v=y/3.0
			var q=src.size*Vector2(u,v)
			var wave=t*3.6*speed-u*8.5
			var ground=smoothstep(.45,1.0,v)
			q.y+=sin(wave)*amplitude*(1.0-u*.72)*lerpf(.55,1.0,ground)
			q.x+=cos(wave)*amplitude*.45*(1.0-u*.6)
			# The raised neck sways as one piece.
			var neck=(1.0-ground)*smoothstep(.45,.75,u)
			q+=Vector2(sin(t*1.9)*2.4+strike*34.0,sin(t*2.6)*1.6-strike*20.0*(1.0-strike*.4))*neck
			points.append(q)
	var base=Transform2D(0.0,feet)*Transform2D(Vector2(face*scale_size,0),Vector2(0,scale_size),Vector2.ZERO)*Transform2D(0.0,-Vector2(src.size.x*.5,tail_y+8.0))
	c.draw_set_transform_matrix(parent*base)
	_mesh(c,points,src,15,4,tint)
	c.draw_set_transform_matrix(parent)
	return base*(src.size*Vector2(.97,.33)+Vector2(strike*34.0,-strike*14.0))

# --- The great serpent ----------------------------------------------------
# Two resting coils and a neck that rises out of them, facing right.
const SERPENT_COLUMNS = 17
const SERPENT_ROWS = 13
const SERPENT_FEET = Vector2(230,360)
const SERPENT_NECK = Vector2(318,232)
const SERPENT_EYE = Vector2(414,51)
static var _neck: PackedFloat32Array
static var _head: PackedFloat32Array

## `reach` moves the raised neck, `bow` turns it, `coil` breathes in the body
## and `sink` (0..1) lowers all of it through the floor.
static func serpent_pose(t:float) -> Dictionary:
	return {"reach":Vector2(5.0*sin(t*1.3),3.0*sin(t*2.1)),"bow":.030*sin(t*1.3-.6),"nod":.05*sin(t*1.7),"coil":3.0*sin(t*2.1),"sink":0.0}

## Head laid down on its own coils.
static func serpent_rest(amount:float) -> Dictionary:
	return {"reach":Vector2(-6,92)*amount,"bow":.62*amount,"nod":-.38*amount,"coil":7.0*amount,"sink":0.0}

static func serpent(c:CanvasItem,feet:Vector2,scale_size:float,face:float,pose:Dictionary,t:float,tint:Color=Color.WHITE,parent:Transform2D=Transform2D.IDENTITY) -> Vector2:
	var src:Rect2=CAVE_PARTS.warden
	if _neck.is_empty():
		for y in range(SERPENT_ROWS):
			for x in range(SERPENT_COLUMNS):
				var q=src.size*Vector2(x/float(SERPENT_COLUMNS-1),y/float(SERPENT_ROWS-1))
				_neck.append(smoothstep(236.0,96.0,q.y)*smoothstep(226.0,276.0,q.x+maxf(0.0,150.0-q.y)*.5))
				_head.append(smoothstep(318.0,372.0,q.x)*smoothstep(150.0,104.0,q.y))
	var bend=around(SERPENT_NECK,pose.bow)
	var nod=around(Vector2(352,70),pose.nod)
	var floor_y=SERPENT_FEET.y+18.0
	var points=PackedVector2Array()
	for i in range(_neck.size()):
		var q=src.size*Vector2((i%SERPENT_COLUMNS)/float(SERPENT_COLUMNS-1),(i/SERPENT_COLUMNS)/float(SERPENT_ROWS-1))
		var w=_neck[i]
		if _head[i]>0.0: q=q.lerp(nod*q,_head[i])
		if w>0.0: q=q.lerp(bend*q+pose.reach,w)
		var low=1.0-w
		q.y+=pose.coil*low*smoothstep(360.0,180.0,q.y)
		q.x+=sin(t*1.9+q.y*.03)*1.8*low
		q.y=minf(q.y+pose.sink*420.0,floor_y) if pose.sink>0.0 else q.y
		points.append(q)
	var base=Transform2D(0.0,feet)*Transform2D(Vector2(face*scale_size,0),Vector2(0,scale_size),Vector2.ZERO)*Transform2D(0.0,-SERPENT_FEET)
	c.draw_set_transform_matrix(parent*base)
	_mesh(c,points,src,SERPENT_COLUMNS,SERPENT_ROWS,tint,CAVE)
	c.draw_set_transform_matrix(parent)
	return base*(bend*(nod*SERPENT_EYE)+pose.reach+Vector2(0,pose.sink*420.0))
