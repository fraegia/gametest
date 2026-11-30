extends Node2D
## One-shot burst of soft glowing droplets.

const Art := preload("res://scripts/art.gd")

var parts: Array = []
var color := Color.WHITE
var age := 0.0


func setup(c: Color, count: int) -> void:
	color = c
	for i in count:
		var a := randf() * TAU
		var s := randf_range(50.0, 240.0)
		parts.append({"p": Vector2.ZERO, "v": Vector2(cos(a), sin(a)) * s, "r": randf_range(2.0, 5.0)})


func _process(delta: float) -> void:
	age += delta
	for p in parts:
		p.p += p.v * delta
		p.v *= 0.93
		p.v.y -= 20.0 * delta
	queue_redraw()
	if age > 0.6:
		queue_free()


func _draw() -> void:
	var a := clampf(1.0 - age / 0.6, 0.0, 1.0)
	for p in parts:
		Art.soft(self, p.p, p.r * 3.2 * a + 2.0, Color(color, 0.45 * a))
		draw_circle(p.p, p.r * a + 0.4, Color(1, 1, 1, 0.85 * a))
