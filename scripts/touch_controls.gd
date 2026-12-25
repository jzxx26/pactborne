extends RefCounted
## Thumb-first control geometry, stick response and button drawing.
## Geometry is pure so layouts can be tested at any aspect ratio.
const Art = preload("res://scripts/art.gd")
const STICK_RADIUS = 88.0
const STICK_DEAD = .14
const STICK_FULL = .82
const HIT_SLOP = 12.0
const EDGE = 22.0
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

static func stick_rest(safe:Rect2) -> Vector2:
	return Vector2(safe.position.x+172,safe.end.y-168)

## Any touch starting here steers; it never has to land on the ring.
static func stick_zone(view:Rect2) -> Rect2:
	return Rect2(view.position+Vector2(0,245),Vector2(view.size.x*.44,view.size.y-245))

static func stick_response(offset:Vector2) -> Vector2:
	var reach=offset.length()/STICK_RADIUS
	if reach<=STICK_DEAD: return Vector2.ZERO
	return offset.normalized()*clampf((reach-STICK_DEAD)/(STICK_FULL-STICK_DEAD),0.0,1.0)

## Centre and radius for each action, fanned around the resting right thumb.
static func cluster(safe:Rect2) -> Dictionary:
	var hub=Vector2(safe.end.x-116,safe.end.y-108)
	return {
		"interact":[hub+Vector2(-14,-14),70.0],
		"strike":[hub,68.0],
		"command":[hub+Vector2(-154,18),50.0],
		"evade":[hub+Vector2(-120,-98),50.0],
		"guard":[hub+Vector2(-6,-156),50.0],
		"heal_core":[hub+Vector2(10,-268),42.0]
	}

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
	draw_icon(c,icon,at-Vector2(0,radius*.16),radius*.40,mark)
	Art.centered(c,at+Vector2(0,radius*.62),label,int(clampf(radius*.29,13,20)),mark)

static func draw_icon(c:CanvasItem,icon:String,p:Vector2,s:float,col:Color) -> void:
	match icon:
		"sword":
			var a=p+Vector2(-.75,.75)*s
			var b=p+Vector2(.85,-.85)*s
			c.draw_line(p+Vector2(-.30,.30)*s,b,col,s*.24,true)
			c.draw_line(a,p+Vector2(-.30,.30)*s,col,s*.17,true)
			c.draw_line(p+Vector2(-.62,-.02)*s,p+Vector2(.02,.62)*s,col,s*.17,true)
		"shield":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-1)*s,p+Vector2(.80,-.68)*s,p+Vector2(.72,.22)*s,p+Vector2(0,1)*s,p+Vector2(-.72,.22)*s,p+Vector2(-.80,-.68)*s]),col)
			c.draw_line(p+Vector2(0,-.70)*s,p+Vector2(0,.62)*s,Color(.06,.12,.15,.55),s*.12,true)
		"roll":
			c.draw_arc(p,s*.72,-PI*.15,PI*1.35,28,col,s*.22,true)
			var tip=p+Vector2.from_angle(-PI*.15)*s*.72
			c.draw_colored_polygon(PackedVector2Array([tip+Vector2(-.42,-.02)*s,tip+Vector2(.42,.06)*s,tip+Vector2(.06,-.52)*s]),col)
		"flame":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(.05,-1.05)*s,p+Vector2(.36,-.40)*s,p+Vector2(.58,-.55)*s,p+Vector2(.74,.20)*s,p+Vector2(.42,.82)*s,p+Vector2(0,.98)*s,p+Vector2(-.42,.82)*s,p+Vector2(-.74,.20)*s,p+Vector2(-.40,-.32)*s]),col)
			c.draw_circle(p+Vector2(0,.50)*s,s*.25,Color(.06,.12,.15,.50))
		"heal":
			c.draw_line(p+Vector2(-.75,0)*s,p+Vector2(.75,0)*s,col,s*.42)
			c.draw_line(p+Vector2(0,-.75)*s,p+Vector2(0,.75)*s,col,s*.42)
		"door":
			c.draw_rect(Rect2(p+Vector2(-.55,-.80)*s,Vector2(1.10,1.70)*s),col,false,s*.16)
			c.draw_line(p+Vector2(-1.05,.05)*s,p+Vector2(.12,.05)*s,col,s*.18,true)
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(.34,.05)*s,p+Vector2(-.04,-.30)*s,p+Vector2(-.04,.40)*s]),col)
		"hand":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,.95)*s,p+Vector2(.72,.20)*s,p+Vector2(.26,.20)*s,p+Vector2(.26,-.85)*s,p+Vector2(-.26,-.85)*s,p+Vector2(-.26,.20)*s,p+Vector2(-.72,.20)*s]),col)

static func stick(c:CanvasItem,base:Vector2,knob:Vector2,active:bool) -> void:
	# Quiet while resting, clear under the thumb.
	var strength=1.0 if active else .55
	c.draw_circle(base,STICK_RADIUS+6,Color(.025,.07,.09,.46*strength))
	c.draw_arc(base,STICK_RADIUS,0,TAU,64,Color(.73,.82,.77,.70*strength),2.4,true)
	for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		c.draw_line(base+v*70,base+v*79,Color(.8,.87,.85,.75*strength),3,true)
	c.draw_circle(knob,37,Color(.65,.8,.75,.42*strength))
	c.draw_arc(knob,37,0,TAU,44,Color(.86,.94,.88,.95*strength),2.2,true)
