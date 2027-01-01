extends RefCounted
## Thumb-first control geometry, stick response and button drawing.
## Geometry is pure so layouts can be tested at any aspect ratio.
const Art = preload("res://scripts/art.gd")
## Built by tools/build_ui_icons.py: 120px cells with 4px gutters.
const ICON_SHEET = preload("res://assets/ui/icons.webp")
const ICONS = ["sword","shield","evade","ember","heal","door","lock","pouch","gear","tide","stone","small","jolt","talk","turn"]
const STICK_RADIUS = 88.0
const STICK_DEAD = .14
const STICK_FULL = .82
const HIT_SLOP = 12.0
const EDGE = 22.0
# One button holds every element. Each keeps its direction for the whole game,
# in the order it was learned, and a fight takes four at most.
const PETALS = [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
const PETAL_REACH = 92.0
const PETAL_SIZE = 34.0
const FLICK = 26.0
const PETAL_DELAY = .16
const TAP_TIME = .32
# How long an early tap waits for its action to become available.
const BUFFER = .24
const RETREAT_HOLD = .55
const GOLD = Color("#deb879")
const PALE = Color("#f0e8d5")
const INK = Color("#12212b")
const RED = Color("#e0786c")

## Logical area free of notches and rounded corners. `safe` and `window` are
## in physical pixels; absurd values from a device are capped.
static func safe_rect(view:Rect2,window:Vector2,safe:Rect2) -> Rect2:
	var left=0.0
	var top=0.0
	var right=0.0
	var bottom=0.0
	if window.x>0 and window.y>0 and safe.size.x>0 and safe.size.y>0:
		left=clampf(safe.position.x/window.x,0,.12)*view.size.x
		top=clampf(safe.position.y/window.y,0,.12)*view.size.y
		right=clampf((window.x-safe.end.x)/window.x,0,.12)*view.size.x
		bottom=clampf((window.y-safe.end.y)/window.y,0,.12)*view.size.y
	return view.grow_individual(-maxf(left,EDGE),-maxf(top,EDGE),-maxf(right,EDGE),-maxf(bottom,EDGE))

static func mirror(safe:Rect2,p:Vector2) -> Vector2:
	return Vector2(safe.position.x+safe.end.x-p.x,p.y)

static func stick_rest(safe:Rect2,scale:float=1.0,left_handed:bool=false) -> Vector2:
	var p=Vector2(safe.position.x+84+88*scale,safe.end.y-80-88*scale)
	return mirror(safe,p) if left_handed else p

## Any touch starting here steers; it never has to land on the ring.
static func stick_zone(view:Rect2,left_handed:bool=false) -> Rect2:
	var zone=Rect2(view.position+Vector2(0,245),Vector2(view.size.x*.44,view.size.y-245))
	if left_handed: zone.position.x=view.end.x-zone.size.x
	return zone

static func stick_response(offset:Vector2,scale:float=1.0) -> Vector2:
	var reach=offset.length()/(STICK_RADIUS*scale)
	if reach<=STICK_DEAD: return Vector2.ZERO
	return offset.normalized()*clampf((reach-STICK_DEAD)/(STICK_FULL-STICK_DEAD),0.0,1.0)

## Centre and radius for each action, fanned around the resting right thumb.
static func cluster(safe:Rect2,scale:float=1.0,left_handed:bool=false) -> Dictionary:
	var hub=Vector2(safe.end.x-116*scale,safe.end.y-108*scale)
	var spots={
		"interact":[Vector2(-14,-14),70.0],
		"strike":[Vector2.ZERO,68.0],
		"element":[Vector2(-160,12),56.0],
		"small":[Vector2(-166,6),46.0],
		"evade":[Vector2(-120,-98),50.0],
		"guard":[Vector2(-6,-156),50.0],
		"heal_core":[Vector2(10,-268),42.0]
	}
	for name in spots:
		var p:Vector2=hub+spots[name][0]*scale
		spots[name]=[mirror(safe,p) if left_handed else p,spots[name][1]*scale]
	return spots

## Which direction a thumb went, or -1 while it is still on the button.
static func flick(offset:Vector2,scale:float=1.0) -> int:
	if offset.length()<FLICK*scale: return -1
	var best=0
	for i in range(PETALS.size()):
		if offset.dot(PETALS[i])>offset.dot(PETALS[best]): best=i
	return best

static func petal(at:Vector2,index:int,scale:float=1.0) -> Vector2:
	return at+PETALS[index]*PETAL_REACH*scale

static func round_button(c:CanvasItem,at:Vector2,radius:float,icon:String,label:String,primary:bool,enabled:bool,held:bool,cooldown:float=0.0) -> void:
	var size=radius*(.93 if held else 1.0)
	var fill=Color("#c5a46f",.94) if primary else Color(.08,.17,.20,.80)
	var mark=INK if primary else PALE
	if held: fill=fill.lightened(.22)
	if not enabled:
		fill=Color(.07,.12,.14,.62)
		mark=Color(.62,.69,.67,.62)
	c.draw_circle(at+Vector2(0,3),size+3,Color(0,0,0,.26))
	c.draw_circle(at,size,fill)
	c.draw_arc(at,size,0,TAU,56,Color(1,.90,.68,.95) if primary and enabled else Color(.72,.83,.78,.62 if enabled else .28),2.2,true)
	if cooldown>.01:
		# The bright rim refills clockwise as the action recovers.
		c.draw_arc(at,size-5,-PI*.5,-PI*.5+TAU*(1.0-clampf(cooldown,0,1)),48,Color(GOLD,.85),4,true)
	draw_icon(c,icon,at-Vector2(0,size*.15),size*1.06,Color(1,1,1,1) if enabled else Color(.62,.66,.68,.60))
	var font=int(clampf(radius*.27,12,20))
	# A dark plate of offset text keeps labels legible over painted icons.
	Art.centered(c,at+Vector2(0,radius*.70)+Vector2(1,1.5),label,font,Color(1,.93,.76,.55) if primary else Color(0,0,0,.65))
	Art.centered(c,at+Vector2(0,radius*.70),label,font,mark)

## Which key does this, shown on the rim of a button for PC players.
static func key_badge(c:CanvasItem,at:Vector2,label:String) -> void:
	var font=14
	var wide=maxf(26.0,ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x+14.0)
	Art.panel(c,Rect2(at-Vector2(wide*.5,12),Vector2(wide,24)),Color(.94,.90,.80,.97),Color("#5a4a34"),6)
	Art.centered(c,at+Vector2(0,5),label,font,INK)

static func draw_icon(c:CanvasItem,icon:String,center:Vector2,size:float,tint:Color=Color.WHITE) -> void:
	var cell=ICONS.find(icon)
	if cell<0: return
	c.draw_texture_rect_region(ICON_SHEET,Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),Rect2(cell*128+4,4,120,120),tint)

static func stick(c:CanvasItem,base:Vector2,knob:Vector2,active:bool,scale:float=1.0) -> void:
	var ring=STICK_RADIUS*scale
	# Quiet while resting, clear under the thumb.
	var strength=1.0 if active else .55
	c.draw_circle(base,ring+6,Color(.025,.07,.09,.46*strength))
	c.draw_arc(base,ring,0,TAU,64,Color(.73,.82,.77,.70*strength),2.4,true)
	for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		c.draw_line(base+v*ring*.80,base+v*ring*.90,Color(.8,.87,.85,.75*strength),3,true)
	c.draw_circle(knob,37*scale,Color(.65,.8,.75,.42*strength))
	c.draw_arc(knob,37*scale,0,TAU,44,Color(.86,.94,.88,.95*strength),2.2,true)
