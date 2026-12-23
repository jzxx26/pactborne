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
