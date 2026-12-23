extends RefCounted
## Original Woodland sprite atlases. Regions exclude transparent gutters, and
## each sprite is anchored at its feet/trunk, independently of its collision.
const PROPS = preload("res://assets/woodland/props.webp")
const TERRAIN = preload("res://assets/woodland/terrain.webp")
const ARENA = preload("res://assets/woodland/arena.webp")
const CELL = 362
const TILE = 192.0
const TERRAIN_CELL = 627
# Whole strides walked per 282 world units; integral over the gait wrap.
const STRIDES = 3.5
const PROP_BOUNDS = [
	Rect2(66,4,234,352), Rect2(80,86,201,265), Rect2(24,17,312,336), Rect2(60,175,243,173),
	Rect2(24,39,322,290), Rect2(23,39,305,284), Rect2(32,43,311,285), Rect2(22,49,319,280),
	Rect2(14,39,332,269), Rect2(37,89,290,210), Rect2(47,134,266,157), Rect2(12,98,350,195),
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

static func walk_direction(previous: Vector2,movement: Vector2) -> Vector2:
	if movement.length_squared()<.000001: return previous
	# Diagonal joystick noise should not flip between front and side sheets.
	var horizontal=absf(previous.x)>absf(previous.y)
	if horizontal and absf(movement.y)>absf(movement.x)*1.2: horizontal=false
	elif not horizontal and absf(movement.x)>absf(movement.y)*1.2: horizontal=true
	return Vector2(signf(movement.x),0) if horizontal else Vector2(0,signf(movement.y))

static func advance_gait(previous:float,distance:float) -> float:
	# Motion at half joystick deflection plays half as quickly. Stationary
	# collisions never advance the gait; prevent unbounded clock growth.
	return fposmod(previous+maxf(distance,0.0)/282.0,12.0)

static func gait_phase(gait:float) -> float:
	return gait*STRIDES*TAU

# White radial falloff, tinted at draw time: lamplight, smoke and fireflies.
static func glow_texture() -> GradientTexture2D:
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,.35,1.0])
	gradient.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.38),Color(1,1,1,0)])
	return _radial(gradient,Vector2(1.0,.5),64)

static func vignette_texture() -> GradientTexture2D:
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,.52,1.0])
	gradient.colors=PackedColorArray([Color(.01,.03,.05,0),Color(.01,.03,.05,0),Color(.01,.03,.05,.40)])
	return _radial(gradient,Vector2(1.0,1.0),256)

static func _radial(gradient:Gradient,edge:Vector2,size:int) -> GradientTexture2D:
	var texture=GradientTexture2D.new()
	texture.width=size
	texture.height=size
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=edge
	texture.gradient=gradient
	return texture

static func glow(c:CanvasItem,texture:Texture2D,center:Vector2,size:Vector2,tint:Color) -> void:
	c.draw_texture_rect(texture,Rect2(center-size*.5,size),false,tint)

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

# Soft ambient shadow masks for scenery only. The left half is elliptical
# (roots, stones and round objects); the right is a rounded foundation with
# a flatter central band. The actor contact texture above stays unchanged.
const PROP_SHADOW_CELL = 128

static func prop_shadow_image() -> Image:
	var image=Image.create(PROP_SHADOW_CELL*2,PROP_SHADOW_CELL,false,Image.FORMAT_RGBA8)
	for y in range(PROP_SHADOW_CELL):
		for x in range(PROP_SHADOW_CELL):
			var uv=Vector2(float(x),float(y))/float(PROP_SHADOW_CELL-1)*2.0-Vector2.ONE
			var radial=uv.length()
			var foundation=Vector2(maxf(absf(uv.x)-.58,0.0)/.42,maxf(absf(uv.y)-.22,0.0)/.78).length()
			var edge=maxf(absf(uv.x),absf(uv.y))
			var fade=1.0-smoothstep(.90,1.0,edge)
			var ellipse_alpha=.42*(1.0-smoothstep(.12,1.0,radial))*fade
			var foundation_alpha=.42*(1.0-smoothstep(.12,1.0,foundation))*fade
			image.set_pixel(x,y,Color(.075,.10,.067,ellipse_alpha))
			image.set_pixel(x+PROP_SHADOW_CELL,y,Color(.075,.10,.067,foundation_alpha))
	return image

static func prop_shadow_texture() -> ImageTexture:
	return ImageTexture.create_from_image(prop_shadow_image())

static func prop_shadow_region(foundation:bool) -> Rect2:
	return Rect2(PROP_SHADOW_CELL if foundation else 0,0,PROP_SHADOW_CELL,PROP_SHADOW_CELL)

static func shadow(c: CanvasItem, texture: Texture2D, center: Vector2, size: Vector2, opacity: float = 1.0) -> void:
	c.draw_texture_rect(texture,Rect2(center-size*.5,size),false,Color(1,1,1,opacity))

static func terrain_region(index:int) -> Rect2:
	return Rect2(Vector2(index%2,floori(float(index)/2))*TERRAIN_CELL,Vector2(TERRAIN_CELL,TERRAIN_CELL))

static func terrain(c: CanvasItem, index: int, dest: Rect2, tint: Color = Color.WHITE) -> void:
	c.draw_texture_rect_region(TERRAIN,dest,terrain_region(index),tint,false,true)

static func terrain_patch_region(index:int,dest:Rect2) -> Rect2:
	var origin=terrain_region(index).position
	var off=Vector2(fposmod(dest.position.x,TILE),fposmod(dest.position.y,TILE))
	return Rect2(origin+off*TERRAIN_CELL/TILE,dest.size*TERRAIN_CELL/TILE)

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
	for i in range(22):
		var p=Vector2(bounds.position.x+fposmod(i*173.0+elapsed*(6.0+i%4*3.0),bounds.size.x),155+fposmod(i*83.0+sin(elapsed*.8+i)*16.0,365.0))
		var pulse=maxf(0.0,sin(elapsed*1.3+i*2.1))
		c.draw_circle(p,5.5,Color(.98,.80,.40,.10*pulse))
		c.draw_circle(p,1.6,Color(1.0,.90,.58,.15+.65*pulse))

## Drifting low mist over the arena floor, drawn in front of the fighters.
static func arena_mist(c:CanvasItem,texture:Texture2D,bounds:Rect2,elapsed:float) -> void:
	for i in range(9):
		var wide=520.0+i%3*140.0
		var x=bounds.position.x-wide*.5+fposmod(i*311.0+elapsed*(9.0+i%4*5.0),bounds.size.x+wide)
		glow(c,texture,Vector2(x,566+i%3*17),Vector2(wide,84),Color(.62,.76,.90,.085))
