extends Area2D
## Quantum orb (+energy), ribosome (checkpoint) and the Nucleus (goal).

var kind := "orb"
var game: Node2D
var used := false
var t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60, 80) if kind == "goal" else Vector2(34, 34)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body)
	add_to_group("pickups")


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _on_body(body: Node) -> void:
	if body != game.player or game.won:
		return
	match kind:
		"orb":
			game.player.add_energy(3)
			game.burst(global_position, Color("19f0ff"), 12)
			game.say("+3 energia quantica")
			queue_free()
		"ribo":
			for p in get_tree().get_nodes_in_group("pickups"):
				if p.kind == "ribo":
					p.used = false
			used = true
			game.checkpoint = global_position + Vector2(0, -6)
			game.player.hp = game.player.MAX_HP
			game.burst(global_position, Color("a8f53a"), 16)
			game.say("Ribosoma attivato: punto di salvataggio")
		"goal":
			game.win()


func _draw() -> void:
	match kind:
		"orb":
			var y := sin(t * 3.0) * 4.0
			draw_circle(Vector2(0, y), 9, Color(0.1, 0.94, 1.0, 0.35))
			draw_circle(Vector2(0, y), 5, Color("19f0ff"))
			draw_circle(Vector2(-2, y - 2), 2, Color.WHITE)
		"ribo":
			var a := 1.0 if used else 0.7
			draw_circle(Vector2.ZERO, 24, Color(0.66, 0.96, 0.23, 0.25 * a))
			draw_circle(Vector2(0, 6), 14, Color(0.23, 0.82, 0.42, a))
			draw_circle(Vector2(0, -6), 11, Color(0.61, 1.0, 0.42, a))
			draw_circle(Vector2(-5, -8), 3, Color.WHITE)
		"goal":
			var s := 1.0 + sin(t * 2.5) * 0.06
			for r in range(60, 0, -6):
				var k := (60.0 - r) / 60.0
				draw_circle(Vector2.ZERO, r * s, Color(1.0, 0.24 + k * 0.5, 0.78, 0.18 + k * 0.5))
			draw_circle(Vector2(-8, -10), 8, Color.WHITE)
