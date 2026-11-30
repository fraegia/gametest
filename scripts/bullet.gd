extends Area2D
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
		draw_polyline(pts, Color("d23cff"), 7.0)
		draw_polyline(pts, Color.WHITE, 3.0)
	else:
		draw_rect(Rect2(-11, -4, 22, 8), Color("19f0ff"))
		draw_rect(Rect2(-5, -2, 14, 4), Color.WHITE)
