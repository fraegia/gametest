extends Node2D
## One-shot particle burst, drawn directly.

var parts: Array = []
var color := Color.WHITE
var age := 0.0


func setup(c: Color, count: int) -> void:
	color = c
	for i in count:
		var a := randf() * TAU
		var s := randf_range(60.0, 260.0)
		parts.append({"p": Vector2.ZERO, "v": Vector2(cos(a), sin(a)) * s})


func _process(delta: float) -> void:
	age += delta
	for p in parts:
		p.p += p.v * delta
		p.v *= 0.94
	queue_redraw()
	if age > 0.5:
		queue_free()


func _draw() -> void:
	var a := clampf(1.0 - age / 0.5, 0.0, 1.0)
	for p in parts:
		draw_circle(p.p, 4.0 * a + 0.5, Color(color, a))
