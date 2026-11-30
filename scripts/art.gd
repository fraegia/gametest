extends RefCounted
## Drawing helpers shared by every script: soft glows, gradient shapes, rounded outlines.
## Everything is drawn from code, so the look can be tuned from this one place.

# Palette: bright, friendly, microscopic
const SKY_TOP := Color("56e0ff")
const SKY_MID := Color("9a7bff")
const SKY_BOTTOM := Color("ff7fc8")
const MEMBRANE := Color("7b4dff")
const MEMBRANE_DEEP := Color("4a2bd0")
const MEMBRANE_LIGHT := Color("a98bff")
const MOSS := Color("b6ff5c")
const MOSS_DARK := Color("5fd36b")
const CORAL := Color("ff4f9a")
const CORAL_LIGHT := Color("ff9cc7")
const SUN := Color("ffe66b")
const AQUA := Color("3df5ff")
const ORANGE := Color("ff9a3c")
const INK := Color("2a1370")

static var _glow: GradientTexture2D


static func glow() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


## Soft round light, centered on pos with radius r.
static func soft(ci: CanvasItem, pos: Vector2, r: float, col: Color) -> void:
	ci.draw_texture_rect(glow(), Rect2(pos - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, col)


## Soft ellipse light.
static func soft_ellipse(ci: CanvasItem, pos: Vector2, rx: float, ry: float, col: Color) -> void:
	ci.draw_texture_rect(glow(), Rect2(pos - Vector2(rx, ry), Vector2(rx * 2.0, ry * 2.0)), false, col)


static func rounded_poly(rect: Rect2, r: float, corners: int = 15, seg: int = 6) -> PackedVector2Array:
	# corners is a bitmask: 1 top-left, 2 top-right, 4 bottom-right, 8 bottom-left
	var pts := PackedVector2Array()
	var p := rect.position
	var s := rect.size
	r = minf(r, minf(s.x, s.y) * 0.5)
	var centers := [
		[Vector2(p.x + r, p.y + r), PI, 1],
		[Vector2(p.x + s.x - r, p.y + r), PI * 1.5, 2],
		[Vector2(p.x + s.x - r, p.y + s.y - r), 0.0, 4],
		[Vector2(p.x + r, p.y + s.y - r), PI * 0.5, 8],
	]
	var squares := [p, Vector2(p.x + s.x, p.y), p + s, Vector2(p.x, p.y + s.y)]
	for i in 4:
		if corners & centers[i][2]:
			for k in range(seg + 1):
				var a: float = centers[i][1] + k * (PI * 0.5) / seg
				pts.append(centers[i][0] + Vector2(cos(a), sin(a)) * r)
		else:
			pts.append(squares[i])
	return pts


## Filled convex polygon with a vertical colour gradient.
static func fill_vgradient(ci: CanvasItem, pts: PackedVector2Array, top_y: float, bottom_y: float, c_top: Color, c_bottom: Color) -> void:
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c_top.lerp(c_bottom, clampf(inverse_lerp(top_y, bottom_y, p.y), 0.0, 1.0)))
	ci.draw_polygon(pts, cols)


static func outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, col, w, true)


## A glossy ball: dark rim, body gradient, highlight. Used for cells and bubbles.
static func ball(ci: CanvasItem, pos: Vector2, r: float, body: Color, rim: Color, shine: float = 1.0) -> void:
	ci.draw_circle(pos, r, rim)
	ci.draw_circle(pos + Vector2(0, -r * 0.06), r * 0.88, body)
	soft(ci, pos + Vector2(-r * 0.3, -r * 0.35), r * 0.55, Color(1, 1, 1, 0.55 * shine))


## Wavy polyline between two points (filaments, tentacles).
static func strand(ci: CanvasItem, a: Vector2, b: Vector2, t: float, amp: float, col: Color, w: float, waves: float = 2.0, seg: int = 14) -> void:
	var pts := PackedVector2Array()
	var d := b - a
	var n := d.orthogonal().normalized()
	for i in range(seg + 1):
		var k := float(i) / seg
		pts.append(a + d * k + n * sin(t + k * waves * TAU) * amp * sin(k * PI))
	ci.draw_polyline(pts, col, w, true)
