extends RefCounted
## Original procedural illustration primitives.
const INK = Color("#101b22")
const GOLD = Color("#d9b77b")
const PALE = Color("#e8e1cb")
const MINT = Color("#a1cbb5")
const DIM = Color("#91a69f")
const F = 0.0
static var panel_styles: Dictionary = {}

static func poly(c: CanvasItem, pts: Array, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(pts), color)

static func text(c: CanvasItem, p: Vector2, msg: String, size: int = 22, color: Color = PALE) -> void:
	c.draw_string(ThemeDB.fallback_font, p, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func centered(c: CanvasItem, p: Vector2, msg: String, size: int = 22, color: Color = PALE) -> void:
	var width = ThemeDB.fallback_font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	text(c, p - Vector2(width / 2, 0), msg, size, color)

static func panel(c: CanvasItem, rect: Rect2, color: Color = Color("#15242b"), border: Color = Color("#526c65"), radius: int = 12) -> void:
	# Panel styles are immutable and reused across frames, rather than
	# allocating a new StyleBoxFlat for every button/health bar every redraw.
	var key=[color,border,radius]
	if not panel_styles.has(key):
		if panel_styles.size()>=128: panel_styles.clear()
		var s = StyleBoxFlat.new()
		s.bg_color = color
		s.border_color = border
		s.set_border_width_all(1)
		s.set_corner_radius_all(radius)
		panel_styles[key]=s
	c.draw_style_box(panel_styles[key], rect)

static func line(c: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float = 2) -> void:
	c.draw_line(a, b, color, width, true)

static func bar(c: CanvasItem, rect: Rect2, fraction: float, fill: Color) -> void:
	panel(c, rect, Color("#10191e"), Color("#3b5356"), 4)
	var w = maxf(0, (rect.size.x - 4) * clampf(fraction, 0, 1))
	if w > 0:
		panel(c, Rect2(rect.position + Vector2(2, 2), Vector2(w, rect.size.y - 4)), fill, fill, 3)

static func sky(c: CanvasItem, t: float, battle: bool = false, bounds: Rect2 = Rect2(0,0,1280,720)) -> void:
	var left = bounds.position.x
	var right = bounds.end.x
	var top = bounds.position.y
	var bottom = bounds.end.y
	for i in range(36):
		var color = Color("#142632").lerp(Color("#627f77"),float(i)/36.0)
		var band = bounds.size.y/36.0
		c.draw_rect(Rect2(left,top+i*band,bounds.size.x,band+1),color)
	var moon = Vector2(1010,148)
	for i in range(8,0,-1):
		c.draw_circle(moon,54+i*8,Color(0.8,0.88,0.72,0.009*(9-i)))
	c.draw_circle(moon,52,Color("#d7d7ac"))
	for j in range(3):
		var points: Array = []
		for x in range(int(left)-35,int(right)+40,32):
			var y = 360+j*62+sin(x*.007+j*2.1)*65+sin(x*.019+j*3)*27
			points.append(Vector2(x,y))
		points.append(Vector2(right+40,bottom+20))
		points.append(Vector2(left-40,bottom+20))
		poly(c,points,[Color("#40595d"),Color("#304949"),Color("#223e3e")][j])
	for i in range(int(bounds.size.x/70)+3):
		var x = left+fposmod(i*79.0+31,bounds.size.x+30)
		var y = 470+sin(i*1.7)*32
		tree(c,Vector2(x,y),.54+(i%3)*.16,Color("#1c3435"))
	for i in range(30):
		var p = Vector2(left+fposmod(i*173.0+t*(4.0+i%5),bounds.size.x),100+fposmod(i*73.0+sin(t+i)*8,430))
		c.draw_circle(p,1.5,Color(1,.85,.45,.5))
	if battle:
		var ground = [Vector2(left-10,550)]
		for x in range(int(left),int(right)+120,125):
			ground.append(Vector2(x,545+sin(x*.013)*10))
		ground.append(Vector2(right+20,bottom+20))
		ground.append(Vector2(left-20,bottom+20))
		poly(c,ground,Color("#182c2b"))
		line(c,Vector2(left+30,550),Vector2(right-30,550),Color("#61806c"),2)
		for i in range(110):
			var x = left+fposmod(i*127.0,bounds.size.x)
			var y = 555+fposmod(i*39.0,maxf(165,bottom-555))
			c.draw_rect(Rect2(x,y,8+i%8,2),Color("#39483e"))

static func tree(c: CanvasItem, p: Vector2, s: float, col: Color = Color("#24483e")) -> void:
	c.draw_rect(Rect2(p.x-5*s, p.y-28*s,10*s,31*s),Color("#45473a"))
	for i in range(3):
		var y = p.y - (16 + i * 22)*s
		var w = (35-i*6)*s
		poly(c,[Vector2(p.x,y-48*s),Vector2(p.x-w,y+5*s),Vector2(p.x+w,y+5*s)],col.lightened(i*0.035))
		line(c,Vector2(p.x,y-43*s),Vector2(p.x-w,y+5*s),col.lightened(.06),2*s)

static func building(c: CanvasItem, p: Vector2, width: float, height: float, roof: Color, illuminated: bool = true) -> void:
	c.draw_rect(Rect2(p+Vector2(5, 12),Vector2(width+5,height)),Color("#162a2b"))
	c.draw_rect(Rect2(p, Vector2(width,height)), Color("#9a8d70"))
	c.draw_rect(Rect2(p+Vector2(0,height-10),Vector2(width,10)),Color("#6e6a58"))
	poly(c,[p+Vector2(-8,4),p+Vector2(width/2,-height*.45),p+Vector2(width+8,4),p+Vector2(width+3,14),p+Vector2(-3,14)],roof)
	line(c,p+Vector2(width/2,-height*.45),p+Vector2(width+8,4),roof.lightened(.17),3)
	c.draw_rect(Rect2(p.x+width/2-10,p.y+height-29,20,29),Color("#293a36"))
	for i in [-1,1]:
		var q = p+Vector2(width/2+i*width*.29-8, height*.42)
		c.draw_rect(Rect2(q,Vector2(16,18)),Color("#394d45"))
		c.draw_rect(Rect2(q+Vector2(3,3),Vector2(10,12)), Color("#d3a461") if illuminated else Color("#506a67"))
		line(c,q+Vector2(8,2),q+Vector2(8,16),Color("#43554a"),2)

static func serpent(c: CanvasItem, p: Vector2, s: float, t: float, awakened: bool, face: float = 1) -> void:
	var body: PackedVector2Array = []
	for i in range(22):
		var v = float(i)/21.0
		body.append(p+Vector2((-55+v*90)*s*face, (sin(v*11+t*4)*7 - pow(v,5)*28)*s))
	c.draw_polyline(body,Color("#0b1e27"),14*s,true)
	c.draw_polyline(body,Color("#45645e"),5*s,true)
	var head = body[body.size()-1]
	c.draw_circle(head,11*s,Color("#142d34"))
	poly(c,[head+Vector2(7*s*face,4*s),head+Vector2(20*s*face,-1*s),head+Vector2(5*s*face,-11*s)],Color("#142d34"))
	c.draw_circle(head+Vector2(6*s*face,-3*s),2.5*s,Color("#e8c871") if not awakened else Color("#ff9960"))
	if awakened:
		var h2 = head+Vector2(-18*s*face,-19*s)
		line(c,body[body.size()-4],h2,Color("#123039"),10*s)
		c.draw_circle(h2,8*s,Color("#1b3638"))
		c.draw_circle(h2+Vector2(4*s*face,-2*s),2*s,Color("#fca365"))
		c.draw_arc(head,18*s,0,TAU,30,Color(1,.5,.19,.35),2*s)

static func fighter(c: CanvasItem, p: Vector2, face: float, t: float, action: float, block: bool, flash: float, s: float = 1.0) -> void:
	var bob = sin(t*5)*1.8
	var q = p+Vector2(0,bob)
	var tint = Color("#f0d0b3") if flash > 0 else Color("#18262f")
	var coat = Color("#476a65") if flash <= 0 else Color("#dbc2ae")
	var head = q+Vector2(0,-110*s)
	c.draw_set_transform(q,0,Vector2(face*s,s))
	# Layered silhouette and readable weapon pose.
	c.draw_circle(Vector2(0,-110),14,tint)
	poly(c,[Vector2(-14,-116),Vector2(-8,-130),Vector2(12,-124),Vector2(17,-111),Vector2(0,-114)],Color("#102129"))
	poly(c,[Vector2(-13,-94),Vector2(14,-91),Vector2(18,-48),Vector2(-21,-46)],coat)
	poly(c,[Vector2(-16,-89),Vector2(-30,-36),Vector2(-3,-42),Vector2(8,-91)],Color("#243f46"))
	line(c,Vector2(-6,-48),Vector2(-14,-23),tint,13)
	line(c,Vector2(-14,-23),Vector2(-24,0),tint,12)
	line(c,Vector2(8,-48),Vector2(17,-25),tint,13)
	line(c,Vector2(17,-25),Vector2(27,0),tint,12)
	line(c,Vector2(-28,0),Vector2(-7,0),Color("#0c1923"),8)
	line(c,Vector2(21,0),Vector2(37,0),Color("#0c1923"),8)
	line(c,Vector2(-10,-83),Vector2(-23,-67),tint,10)
	line(c,Vector2(-23,-67),Vector2(-10,-49),tint,9)
	var hand = Vector2(35,-72) if not block else Vector2(25,-97)
	if action > 0:
		hand = Vector2(54,-86)
	line(c,Vector2(12,-83),Vector2(23,-66),tint,12)
	line(c,Vector2(23,-66),hand,tint,10)
	var tip = hand+Vector2(49,-59) if not block else hand+Vector2(0,-68)
	if action > 0:
		tip = hand+Vector2(67,19)
	line(c,hand,tip,Color("#d2daCB"),6)
	line(c,hand+Vector2(-9,-6),hand+Vector2(9,6),Color("#d5ac66"),5)
	if action > 0:
		c.draw_arc(Vector2(12,-59),100,-1.1,0.8,24,Color(0.97,0.87,0.6,action*2.2),9,true)
	if block:
		c.draw_arc(Vector2(12,-62),52,-1.4,1.4,24,Color("#86c1cc"),4,true)
	c.draw_set_transform(Vector2.ZERO)

static func enemy(c: CanvasItem, p: Vector2, face: float, t: float, boss: bool, warning: float, flash: float, training: bool) -> void:
	var scale_size: float = 1.33 if boss else 0.85
	if training:
		scale_size = 0.8
	c.draw_set_transform(p,0,Vector2(face*scale_size,scale_size))
	var col = Color("#dcd1b8") if flash > 0 else (Color("#49383b") if boss else Color("#344c45"))
	var light = Color("#8c6554") if boss else Color("#698876")
	if training:
		col = Color("#a18860")
		light = Color("#c2a97a")
	var lean = -sin(warning*8)*6 if warning > 0 else sin(t*5)*2
	poly(c,[Vector2(-65,-38),Vector2(-55,-94),Vector2(0,-121+lean),Vector2(45,-88),Vector2(69,-41),Vector2(47,-15),Vector2(-50,-18)],col)
	poly(c,[Vector2(-57,-92),Vector2(-20,-130),Vector2(18,-123),Vector2(52,-88),Vector2(0,-75)],light)
	for x in [-47,-15,28,51]:
		line(c,Vector2(x,-38),Vector2(x+5,-4),col,20)
		line(c,Vector2(x-5,-3),Vector2(x+13,-3),Color("#101e25"),10)
	poly(c,[Vector2(29,-92),Vector2(64,-104),Vector2(87,-79),Vector2(65,-55),Vector2(32,-60)],col)
	poly(c,[Vector2(53,-101),Vector2(58,-136),Vector2(70,-104)],light)
	c.draw_circle(Vector2(72,-85),4,Color("#ffb36c") if boss else Color("#c7e2ac"))
	if boss:
		for i in range(4):
			poly(c,[Vector2(-53+i*22,-106),Vector2(-66+i*22,-150-i%2*10),Vector2(-28+i*22,-114)],Color("#b56d4d"))
	if warning > 0:
		c.draw_arc(Vector2(6,-70),112,0,TAU,40,Color(1,.43,.3,.65),4,true)
		c.draw_circle(Vector2(0,-159),8,Color("#eea26c"))
	c.draw_set_transform(Vector2.ZERO)

static func map_ground(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0,0,1280,720), Color("#182c2c"))
	c.draw_rect(Rect2(20,100,870,490),Color("#314a3b"))
	for i in range(550):
		var x = 28+(i*131)%851
		var y = 107+(i*53)%470
		c.draw_rect(Rect2(x,y,3+(i%5),2),[Color("#405744"),Color("#253d36"),Color("#53634d")][i%3])
	# Old river and stone paths.
	var river = PackedVector2Array([Vector2(41,120),Vector2(77,195),Vector2(69,280),Vector2(42,365),Vector2(86,482),Vector2(71,578)])
	c.draw_polyline(river,Color("#1c424c"),48,true)
	c.draw_polyline(river,Color("#39636a"),29,true)
	for i in range(10):
		line(c,Vector2(49+i%2*13,150+i*41),Vector2(68+i%2*9,153+i*41),Color("#688b87"),1)
	for pair in [[Vector2(138,345),Vector2(850,345)],[Vector2(430,160),Vector2(430,520)],[Vector2(205,225),Vector2(722,225)],[Vector2(205,465),Vector2(722,465)]]:
		line(c,pair[0],pair[1],Color("#6c6d53"),34)
		line(c,pair[0],pair[1],Color("#9b9270"),25)
	for x in range(145,850,24):
		line(c,Vector2(x,335),Vector2(x+4,354),Color("#827d60"),1)
	for p in [Vector2(130,155),Vector2(115,290),Vector2(125,500),Vector2(840,177),Vector2(853,487),Vector2(675,159),Vector2(320,165),Vector2(320,560),Vector2(570,560)]:
		tree(c,p,.53)
	c.draw_circle(Vector2(430,345),41,Color("#6e7667"))
	c.draw_circle(Vector2(430,345),30,Color("#244a52"))
	c.draw_arc(Vector2(430,345),33,0,TAU,40,Color("#b3b090"),4,true)
	c.draw_circle(Vector2(430,345),8,Color("#9ec5bd"))
	for p in [Vector2(170,190),Vector2(520,190),Vector2(170,430),Vector2(520,430)]:
		c.draw_circle(p+Vector2(22,9),9,Color("#b2a56c"))
		c.draw_circle(p+Vector2(22,9),4,Color("#f9ce8a"))
