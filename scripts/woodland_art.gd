extends RefCounted
## Original Woodland sprite atlases. Regions exclude transparent gutters, and
## each sprite is anchored at its feet/trunk, independently of its collision.
const PROPS = preload("res://assets/woodland/props.webp")
const ACTORS = preload("res://assets/woodland/actors.webp")
const TERRAIN = preload("res://assets/woodland/terrain.webp")
const ARENA = preload("res://assets/woodland/arena.webp")
const CELL = 362
const TILE = 192.0
const TERRAIN_CELL = 627
const PROP_BOUNDS = [
	Rect2(66,4,234,352), Rect2(80,86,201,265), Rect2(24,17,312,336), Rect2(60,175,243,173),
	Rect2(24,39,322,290), Rect2(23,39,305,284), Rect2(32,43,311,285), Rect2(22,49,319,280),
	Rect2(14,39,332,269), Rect2(37,89,290,210), Rect2(47,134,266,157), Rect2(12,98,350,195),
]
const ACTOR_BOUNDS = [
	Rect2(139,77,140,242), Rect2(94,83,197,242), Rect2(78,83,194,240), Rect2(74,74,159,243),
	Rect2(131,58,154,241), Rect2(96,50,170,250), Rect2(70,51,172,245), Rect2(69,56,176,238),
	Rect2(106,36,193,232), Rect2(80,123,212,95), Rect2(43,81,251,142), Rect2(15,24,298,253),
]
static func region(index: int, boxes: Array) -> Rect2:
	var rect: Rect2 = boxes[index]
	rect.position += Vector2(index%4, floori(float(index)/4))*CELL
	return rect

static func sprite(c: CanvasItem, tex: Texture2D, src: Rect2, feet: Vector2, height: float, tint: Color = Color.WHITE, facing: float = 1.0) -> void:
	var size = src.size * (height/src.size.y)
	var rect = Rect2(feet-Vector2(size.x*.5,size.y),size)
	if facing<0:
		rect.position.x += size.x
		rect.size.x = -size.x
	c.draw_texture_rect_region(tex, rect, src, tint, false, true)

static func prop(c: CanvasItem, index: int, feet: Vector2, height: float, tint: Color = Color.WHITE) -> void:
	sprite(c,PROPS,region(index,PROP_BOUNDS),feet,height,tint)

static func actor(c: CanvasItem, index: int, feet: Vector2, height: float, tint: Color = Color.WHITE, facing: float = 1.0) -> void:
	sprite(c,ACTORS,region(index,ACTOR_BOUNDS),feet,height,tint,facing)

static func hero_frame(direction: Vector2, moving: bool, time: float) -> int:
	var step = [0,1,0,2][floori(time*8.0)%4] if moving else 0
	if absf(direction.x)>absf(direction.y): return 6+step
	return 3+step if direction.y<0 else step

static func shadow_texture() -> GradientTexture2D:
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,.38,1.0])
	gradient.colors=PackedColorArray([Color(.01,.025,.018,.56),Color(.01,.025,.018,.32),Color(.01,.025,.018,0.0)])
	var texture=GradientTexture2D.new()
	texture.width=128
	texture.height=128
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1.0,.5)
	texture.gradient=gradient
	return texture

static func shadow(c: CanvasItem, texture: Texture2D, center: Vector2, size: Vector2, opacity: float = 1.0) -> void:
	c.draw_texture_rect(texture,Rect2(center-size*.5,size),false,Color(1,1,1,opacity))

static func hero(c: CanvasItem, feet: Vector2, direction: Vector2, moving: bool, time: float) -> void:
	var frame = hero_frame(direction,moving,time)
	c.draw_circle(feet+Vector2(0,-2),16,Color(.02,.045,.035,.45))
	actor(c,frame,feet,76,Color.WHITE,-1.0 if frame>=6 and direction.x<0 else 1.0)

static func companion(c: CanvasItem, feet: Vector2, awakened: bool, facing: float, time: float) -> void:
	var offset = Vector2(0,sin(time*5.0)*1.5)
	c.draw_circle(feet-Vector2(0,3),12,Color(.02,.04,.035,.28))
	actor(c,10 if awakened else 9,feet+offset,28 if awakened else 18,Color.WHITE,facing)

static func terrain(c: CanvasItem, index: int, dest: Rect2, tint: Color = Color.WHITE) -> void:
	var src = Rect2(Vector2(index%2,floori(float(index)/2))*TERRAIN_CELL,Vector2(TERRAIN_CELL,TERRAIN_CELL))
	c.draw_texture_rect_region(TERRAIN,dest,src,tint,false,true)

static func terrain_patch(c: CanvasItem,index: int,dest: Rect2,tint: Color = Color.WHITE) -> void:
	# Small world-aligned patches sample a continuous tile. Call with cells
	# that evenly divide TILE (e.g. 16) so no region crosses an atlas boundary.
	var origin=Vector2(index%2,floori(float(index)/2))*TERRAIN_CELL
	var off=Vector2(fposmod(dest.position.x,TILE),fposmod(dest.position.y,TILE))
	var src=Rect2(origin+off*TERRAIN_CELL/TILE,dest.size*TERRAIN_CELL/TILE)
	c.draw_texture_rect_region(TERRAIN,dest,src,tint,false,true)

static func terrain_patch_blend(c: CanvasItem,index: int,dest: Rect2,cover: PackedFloat32Array,tint: Color = Color.WHITE) -> void:
	var origin=Vector2(index%2,floori(float(index)/2))*TERRAIN_CELL
	var off=Vector2(fposmod(dest.position.x,TILE),fposmod(dest.position.y,TILE))
	var src=Rect2(origin+off*TERRAIN_CELL/TILE,dest.size*TERRAIN_CELL/TILE)
	var points=PackedVector2Array([dest.position,Vector2(dest.end.x,dest.position.y),dest.end,Vector2(dest.position.x,dest.end.y)])
	var uv=PackedVector2Array([src.position,Vector2(src.end.x,src.position.y),src.end,Vector2(src.position.x,src.end.y)])
	var colors=PackedColorArray()
	for i in range(4):
		uv[i] /= TERRAIN.get_size()
		colors.append(Color(tint.r,tint.g,tint.b,tint.a*cover[i]))
	c.draw_polygon(points,colors,uv,TERRAIN)

static func arena(c: CanvasItem, bounds: Rect2, elapsed: float) -> void:
	# Cover any landscape aspect ratio while aligning the illustrated path
	# with the existing world-space combat floor (y=548).
	var size=ARENA.get_size()
	var scale_factor=maxf(bounds.size.x/size.x,bounds.size.y/size.y)
	# Ensure cover even when the floor anchor is different from centre crop.
	scale_factor=maxf(scale_factor,(548.0-bounds.position.y)/(size.y*.735))
	scale_factor=maxf(scale_factor,(bounds.end.y-548.0)/(size.y*.265))
	var dest_size=size*scale_factor
	var origin=Vector2(bounds.get_center().x-dest_size.x*.5,548.0-dest_size.y*.735)
	c.draw_texture_rect(ARENA,Rect2(origin,dest_size),false)
	for i in range(18):
		var p=Vector2(bounds.position.x+fposmod(i*173.0+elapsed*6.0,bounds.size.x),155+fposmod(i*83.0+sin(elapsed+i)*8.0,325.0))
		c.draw_rect(Rect2(p,Vector2(2,2)),Color(.95,.78,.43,.2+.2*sin(elapsed*1.4+i)))
