extends Area2D

const Art := preload("res://scripts/art.gd")
## Player projectile: Dardo RNA (single hit) and Onda quantica (piercing).

var direction := 1
var weapon: Dictionary = {}
var game: Node2D
var age := 0.0
var hit_set: Array = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 44) if weapon.pierce else Vector2(22, 8)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body)
	z_index = 11


func _physics_process(delta: float) -> void:
	age += delta
	position.x += direction * weapon.speed * delta
	if age > weapon.life:
		game.burst(position, Color("19f0ff"), 4)
		queue_free()
	queue_redraw()


func _on_body(body: Node) -> void:
	if body.is_in_group("enemies"):
		if hit_set.has(body):
			return
		hit_set.append(body)
		body.take_hit(weapon.dmg, direction)
		if not weapon.pierce:
			queue_free()
	else:
		game.burst(position, Color("19f0ff"), 6)
		queue_free()


func _draw() -> void:
	if weapon.pierce:
		var pts := PackedVector2Array()
		for k in range(-6, 7):
			pts.append(Vector2(direction * (cos(k * 0.2) * 12.0 - 10.0), k * 3.4))
		Art.soft(self, Vector2.ZERO, 32.0, Color(0.85, 0.3, 1.0, 0.45))
		draw_polyline(pts, Color(0.85, 0.3, 1.0, 0.85), 8.0, true)
		draw_polyline(pts, Color.WHITE, 3.0, true)
	else:
		Art.soft(self, Vector2(-direction * 6.0, 0), 22.0, Color(Art.AQUA, 0.55))
		Art.strand(self, Vector2(-direction * 26.0, 0), Vector2.ZERO, age * 30.0, 2.0, Color(Art.AQUA, 0.6), 4.0, 1.0)
		draw_circle(Vector2.ZERO, 6.0, Art.INK)
		draw_circle(Vector2.ZERO, 4.8, Art.AQUA)
		draw_circle(Vector2(direction * 1.0, -1.0), 2.0, Color.WHITE)
