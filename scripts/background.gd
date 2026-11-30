extends CanvasLayer
## Layered, softly lit plasma background drawn in screen space (1920x1080):
## gradient sky, light shafts, far organic silhouettes, drifting cells, rising bubbles,
## hanging filaments and a gentle vignette. Each layer scrolls at its own speed for depth.

const Art := preload("res://scripts/art.gd")
const SW := 1920.0
const SH := 1080.0
const ZOOM := 2.0

var canvas: Control
var t := 0.0
var cells: Array = []
var bubbles: Array = []
var strands: Array = []
var lumps: Array = []
var shafts: Array = []


func _ready() -> void:
	layer = -10
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 34:
		var f := rng.randf_range(0.1, 0.5)
		cells.append({
			"x": rng.randf_range(0, 4000), "y": rng.randf_range(40, SH - 40),
			"r": rng.randf_range(40, 150) * (0.5 + f), "f": f,
			"c": [Color("ffffff"), Color("ffe66b"), Color("b6ff5c"), Color("ff9cc7"), Color("9af0ff")][rng.randi() % 5],
			"ph": rng.randf() * TAU,
		})
	for i in 60:
		bubbles.append({
			"x": rng.randf_range(0, 3000), "y": rng.randf_range(0, SH),
			"r": rng.randf_range(4, 16), "f": rng.randf_range(0.2, 0.8), "sp": rng.randf_range(10, 40),
			"ph": rng.randf() * TAU,
		})
	for i in 16:
		strands.append({"x": rng.randf_range(0, 3200), "len": rng.randf_range(200, 520), "f": rng.randf_range(0.3, 0.6), "ph": rng.randf() * TAU, "c": [Color("ffffff"), Color("b6ff5c"), Color("ffe66b")][rng.randi() % 3]})
	for i in 14:
		lumps.append({"x": rng.randf_range(0, 3400), "w": rng.randf_range(300, 700), "h": rng.randf_range(160, 380)})
	for i in 6:
		shafts.append({"x": rng.randf_range(0, 2600), "w": rng.randf_range(120, 260), "ph": rng.randf() * TAU})
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_bg)
	add_child(canvas)


func _process(delta: float) -> void:
	t += delta
	canvas.queue_redraw()


func _draw_bg() -> void:
	var cam := get_viewport().get_camera_2d()
	var cx := 0.0
	var cy := 0.0
	if cam:
		var c := cam.get_screen_center_position()
		cx = c.x * ZOOM
		cy = c.y * ZOOM
	# --- sky gradient (three stops)
	var h1 := SH * 0.55
	canvas.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(SW, 0), Vector2(SW, h1), Vector2(0, h1)]), PackedColorArray([Art.SKY_TOP, Art.SKY_TOP, Art.SKY_MID, Art.SKY_MID]))
	canvas.draw_polygon(PackedVector2Array([Vector2(0, h1), Vector2(SW, h1), Vector2(SW, SH), Vector2(0, SH)]), PackedColorArray([Art.SKY_MID, Art.SKY_MID, Art.SKY_BOTTOM, Art.SKY_BOTTOM]))
	# warm glow low on the screen
	Art.soft_ellipse(canvas, Vector2(SW * 0.5, SH * 1.0), SW * 0.8, 520, Color(1.0, 0.85, 0.5, 0.35))
	Art.soft_ellipse(canvas, Vector2(SW * 0.2 - cx * 0.03, 160), 700, 420, Color(1, 1, 1, 0.22))

	# --- light shafts
	for s in shafts:
		var x: float = fposmod(s.x - cx * 0.06, SW + 600.0) - 300.0
		var sway := sin(t * 0.25 + s.ph) * 40.0
		var a := 0.07 + 0.03 * sin(t * 0.4 + s.ph)
		var pts := PackedVector2Array([Vector2(x + sway, 0), Vector2(x + sway + s.w, 0), Vector2(x - 260 + sway * 2.0 + s.w * 2.0, SH), Vector2(x - 260 + sway * 2.0, SH)])
		canvas.draw_polygon(pts, PackedColorArray([Color(1, 1, 1, a * 2.2), Color(1, 1, 1, a * 2.2), Color(1, 1, 1, 0), Color(1, 1, 1, 0)]))

	# --- far silhouettes (soft lumps rising from the bottom)
	for l in lumps:
		var x: float = fposmod(l.x - cx * 0.12, 3600.0) - 500.0
		var base := SH + 40.0 - cy * 0.03
		Art.soft_ellipse(canvas, Vector2(x, base - l.h * 0.3), l.w * 0.8, l.h, Color(0.45, 0.25, 0.9, 0.35))
	for l in lumps:
		var x: float = fposmod(l.x * 1.3 - cx * 0.2, 3800.0) - 600.0
		var base := SH + 80.0 - cy * 0.05
		Art.soft_ellipse(canvas, Vector2(x, base - l.h * 0.2), l.w * 0.6, l.h * 0.8, Color(0.30, 0.15, 0.75, 0.30))

	# --- translucent cells
	for c in cells:
		var x: float = fposmod(c.x - cx * c.f, 2600.0) - 300.0
		var y: float = c.y - cy * c.f * 0.25 + sin(t * 0.5 + c.ph) * 10.0
		var col: Color = c.c
		var r: float = c.r
		var depth: float = c.f
		Art.soft(canvas, Vector2(x, y), r * 1.5, Color(col, 0.10 + depth * 0.1))
		canvas.draw_circle(Vector2(x, y), r, Color(col, 0.10 + depth * 0.12))
		canvas.draw_arc(Vector2(x, y), r, 0.0, TAU, 40, Color(1, 1, 1, 0.18 + depth * 0.2), 3.0, true)
		Art.soft(canvas, Vector2(x - r * 0.25, y - r * 0.3), r * 0.45, Color(1, 1, 1, 0.25))
		Art.soft(canvas, Vector2(x + r * 0.2, y + r * 0.15), r * 0.3, Color(col, 0.35))

	# --- hanging filaments from the top
	for s in strands:
		var x: float = fposmod(s.x - cx * s.f, 2800.0) - 200.0
		var base := Vector2(x, -20.0 - cy * s.f * 0.2)
		var tip := base + Vector2(sin(t * 0.7 + s.ph) * 30.0, s.len)
		var col: Color = s.c
		Art.strand(canvas, base, tip, t * 1.2 + s.ph, 22.0, Color(col, 0.35), 5.0, 1.5)
		Art.soft(canvas, tip, 20.0, Color(col, 0.5))
		canvas.draw_circle(tip, 6.0, Color(1, 1, 1, 0.7))

	# --- rising bubbles
	for b in bubbles:
		var y: float = fposmod(b.y - t * b.sp - cy * b.f * 0.2, SH + 60.0) - 30.0
		var x: float = fposmod(b.x - cx * b.f, 2200.0) - 150.0 + sin(t + b.ph) * 14.0
		canvas.draw_arc(Vector2(x, y), b.r, 0.0, TAU, 20, Color(1, 1, 1, 0.45), 2.0, true)
		Art.soft(canvas, Vector2(x - b.r * 0.3, y - b.r * 0.3), b.r * 0.5, Color(1, 1, 1, 0.5))

	# --- vignette
	Art.soft_ellipse(canvas, Vector2(SW * 0.5, SH * 0.5), SW * 0.95, SH * 0.95, Color(0, 0, 0, 0.0))
	var v := Color(0.18, 0.05, 0.4, 0.28)
	canvas.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(SW, 0), Vector2(SW, 140), Vector2(0, 140)]), PackedColorArray([v, v, Color(v, 0), Color(v, 0)]))
	canvas.draw_polygon(PackedVector2Array([Vector2(0, SH - 160), Vector2(SW, SH - 160), Vector2(SW, SH), Vector2(0, SH)]), PackedColorArray([Color(v, 0), Color(v, 0), v, v]))
