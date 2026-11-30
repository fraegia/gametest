extends CharacterBody2D
## Crawler: patrols the ground. Floater: hovers and spits acid bubbles at the player.

var kind := "crawler"
var game: Node2D
var player: CharacterBody2D
var hp := 3
var dir := -1
var knock := 0.0
var home := Vector2.ZERO
var phase := 0.0
var fire := 1.5
var flash := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group("enemies")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32, 24) if kind == "crawler" else Vector2(26, 30)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	home = position
	if kind == "floater":
		hp = 2
		phase = randf() * 6.0
		fire = 1.5 + randf()


func get_hit_rect() -> Rect2:
	var s := Vector2(36, 28) if kind == "crawler" else Vector2(32, 34)
	return Rect2(position - s / 2.0, s)


func take_hit(n: int, d: float) -> void:
	hp -= n
	knock = 0.18
	velocity.x = d * 220.0
	if kind == "floater":
		velocity.y = -40.0
	flash = 0.08
	game.burst(position, Color("ffe14d"), 8)
	if hp <= 0:
		game.burst(position, Color.WHITE, 18)
		game.burst(position, Color("a8f53a"), 10)
		player.on_kill()
		queue_free()


func _physics_process(delta: float) -> void:
	if not game.started or game.won:
		return
	knock -= delta
	flash -= delta
	if kind == "crawler":
		velocity.y += 1400.0 * delta
		if knock <= 0.0:
			if is_on_wall():
				dir = -dir
			if is_on_floor():
				var ax := int(floor((position.x + dir * 18.0) / 32.0))
				var row := int(floor((position.y + 14.0) / 32.0))
				if not game.solid_at(ax, row):
					dir = -dir
			velocity.x = dir * 70.0
	else:
		phase += delta * 2.2
		var d := player.position - position
		var near := absf(d.x) < 380.0 and absf(d.y) < 300.0
		if knock <= 0.0:
			var tx := clampf(player.position.x, home.x - 170.0, home.x + 170.0) if near else home.x
			velocity.x = clampf((tx - position.x) * 0.9, -55.0, 55.0)
			velocity.y = (home.y + sin(phase) * 16.0 - position.y) * 3.0
		fire -= delta
		if near and fire <= 0.0:
			fire = 2.4
			_spit(d.normalized())
	move_and_slide()
	if get_hit_rect().intersects(Rect2(player.position - Vector2(11, 13), Vector2(22, 26))):
		player.hurt(1, position.x)
	queue_redraw()


func _spit(d: Vector2) -> void:
	var b := Area2D.new()
	b.set_script(load("res://scripts/enemy_bullet.gd"))
	b.position = position
	b.velocity = d * 210.0
	b.game = game
	b.player = player
	game.add_child(b)


func _draw() -> void:
	var tint := Color.WHITE if flash > 0.0 else Color(1, 1, 1, 1)
	if kind == "crawler":
		var body_col := Color.WHITE if flash > 0.0 else Color("fff4e6")
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(dir), 1.0))
		draw_circle(Vector2.ZERO, 15, body_col)
		draw_circle(Vector2(-4, 2), 5, Color("b23cff"))
		draw_circle(Vector2(4, 0), 5, Color("b23cff"))
		draw_circle(Vector2(0, 6), 4, Color("b23cff"))
		draw_circle(Vector2(10, -2), 2, Color("1d1446"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var c := Color.WHITE if flash > 0.0 else Color("ff7a00")
		draw_line(Vector2(0, 16), Vector2(0, 0), c, 6.0)
		draw_line(Vector2(0, 0), Vector2(-11, -12), c, 6.0)
		draw_line(Vector2(0, 0), Vector2(11, -12), c, 6.0)
		draw_circle(Vector2(-11, -12), 5, Color("ffd000"))
		draw_circle(Vector2(11, -12), 5, Color("ffd000"))
		draw_circle(Vector2.ZERO, 4, tint)
		draw_circle(Vector2.ZERO, 2, Color("1d1446"))
