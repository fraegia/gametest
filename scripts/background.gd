extends CanvasLayer
## Bright gradient plasma with drifting translucent cells (parallax).

var cells: Array = []
var canvas: Control


func _ready() -> void:
	layer = -10
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		var f := rng.randf_range(0.15, 0.55)
		cells.append({
			"x": rng.randf_range(0, 3600), "y": rng.randf_range(0, 540),
			"s": rng.randf_range(0.3, 1.4) * f * 2.0, "f": f,
			"c": [Color.WHITE, Color("ffe14d"), Color("a8f53a"), Color("ff9ad2"), Color("9af0ff")][rng.randi() % 5],
		})
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_bg)
	add_child(canvas)


func _process(_delta: float) -> void:
	canvas.queue_redraw()


func _draw_bg() -> void:
	var cam := get_viewport().get_camera_2d()
	var cx := 0.0
	if cam:
		cx = cam.get_screen_center_position().x - 480.0
	# vertical gradient built from strips
	var top := Color("2fd0ff")
	var bottom := Color("ff4fb8")
	var strips := 27
	for i in strips:
		var t := float(i) / (strips - 1)
		canvas.draw_rect(Rect2(0, i * 20, 960, 21), top.lerp(bottom, t))
	for c in cells:
		var x: float = fposmod(c.x - cx * c.f, 1200.0) - 120.0
		var col: Color = c.c
		col.a = 0.22 + c.f * 0.3
		canvas.draw_circle(Vector2(x, c.y), 40.0 * c.s, col)
