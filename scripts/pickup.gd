extends Area2D

const Art := preload("res://scripts/art.gd")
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
			Art.soft(self, Vector2(0, y), 30.0, Color(Art.AQUA, 0.45 + 0.1 * sin(t * 5.0)))
			draw_circle(Vector2(0, y), 8.5, Art.INK)
			draw_circle(Vector2(0, y), 7.0, Art.AQUA)
			draw_circle(Vector2(0, y), 3.8, Color("e8ffff"))
			draw_circle(Vector2(-2.5, y - 2.5), 1.8, Color.WHITE)
			for i in 3:
				var a := t * 1.8 + i * TAU / 3.0
				draw_circle(Vector2(cos(a), sin(a) * 0.5) * 13.0 + Vector2(0, y), 1.8, Color(1, 1, 1, 0.9))
		"ribo":
			var on := 1.0 if used else 0.0
			Art.soft(self, Vector2(0, -4), 38.0 + on * 10.0, Color(Art.MOSS, 0.28 + 0.3 * on))
			# a little lime flower that opens when activated
			for i in 6:
				var a := i * TAU / 6.0 + t * 0.4 * on
				var c := Vector2(cos(a), sin(a)) * (9.0 + 3.0 * on)
				draw_circle(c + Vector2(0, -4), 6.2, Art.INK)
				draw_circle(c + Vector2(0, -4), 5.0, Color("5fe08a") if on < 0.5 else Color("c8ff6b"))
			draw_circle(Vector2(0, -4), 7.2, Art.INK)
			draw_circle(Vector2(0, -4), 6.0, Art.SUN if on > 0.5 else Color("e6ffd0"))
			Art.soft(self, Vector2(-2, -6), 4.0, Color(1, 1, 1, 0.9))
		"goal":
			var s := 1.0 + sin(t * 2.5) * 0.05
			Art.soft(self, Vector2.ZERO, 150.0 * s, Color(1.0, 0.7, 0.9, 0.35))
			for i in 8:
				var a := t * 0.3 + i * TAU / 8.0
				draw_line(Vector2(cos(a), sin(a)) * 34.0, Vector2(cos(a), sin(a)) * 70.0, Color(1, 1, 1, 0.35), 4.0, true)
			draw_circle(Vector2.ZERO, 44.0 * s, Art.INK)
			draw_circle(Vector2.ZERO, 41.0 * s, Art.CORAL)
			draw_circle(Vector2(0, 3), 33.0 * s, Color("ff8fc4"))
			draw_circle(Vector2(0, 6), 18.0 * s, Color("ffe66b"))
			Art.soft(self, Vector2(-12, -14), 20.0, Color(1, 1, 1, 0.8))
			draw_arc(Vector2.ZERO, 54.0 * s, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0, true)
