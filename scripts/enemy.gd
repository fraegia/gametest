extends CharacterBody2D

const Art := preload("res://scripts/art.gd")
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
var t := 0.0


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
	t += delta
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
	var hit := flash > 0.0
	if kind == "crawler":
		# jelly cell: wobbling dome, glossy, with a lilac nucleus and a grumpy little face
		var wob := 1.0 + 0.06 * sin(t * 6.0)
		var f := float(dir)
		Art.soft_ellipse(self, Vector2(0, 14), 24.0, 7.0, Color(Art.INK, 0.25))
		var pts := PackedVector2Array()
		for i in range(0, 21):
			var a := PI + i * PI / 20.0
			pts.append(Vector2(cos(a) * 17.0 * (2.0 - wob), sin(a) * 15.0 * wob + 12.0))
		pts.append(Vector2(17.0, 12.0))
		pts.append(Vector2(-17.0, 12.0))
		var body := Color.WHITE if hit else Color("ffd9f2")
		var rim := Art.INK
		draw_colored_polygon(pts, body)
		var low := PackedVector2Array(pts)
		Art.fill_vgradient(self, low, -3.0, 12.0, Color("fff5fb") if not hit else Color.WHITE, Color("ff9fd6") if not hit else Color.WHITE)
		low.append(low[0])
		draw_polyline(low, rim, 3.0, true)
		Art.soft(self, Vector2(-6 * f, -4), 10.0, Color(1, 1, 1, 0.85))
		draw_circle(Vector2(2 * f, 3), 6.5, Color("b86bff"))
		draw_circle(Vector2(2 * f, 3), 3.5, Color("7b2ff0"))
		draw_circle(Vector2(1 * f, 2), 1.4, Color.WHITE)
		for ex in [-5.0, 3.0]:
			draw_circle(Vector2(ex * f + 5 * f, -3), 3.2, Color.WHITE)
			draw_circle(Vector2(ex * f + 6 * f, -3), 1.6, Art.INK)
		draw_line(Vector2(0, -8) , Vector2(5 * f, -6), Art.INK, 2.0, true)
	else:
		# floating medusa: glowing bell with trailing tendrils
		var pulse := 1.0 + 0.08 * sin(t * 5.0)
		Art.soft(self, Vector2.ZERO, 40.0, Color(Art.ORANGE, 0.35))
		for i in 4:
			var x := -9.0 + i * 6.0
			Art.strand(self, Vector2(x, 4), Vector2(x * 1.3 + sin(t * 3.0 + i) * 4.0, 28.0), t * 4.0 + i, 5.0, Color(Art.INK, 0.9), 4.5, 1.2)
			Art.strand(self, Vector2(x, 4), Vector2(x * 1.3 + sin(t * 3.0 + i) * 4.0, 28.0), t * 4.0 + i, 5.0, Color("ffcf5c"), 2.5, 1.2)
		var bell := PackedVector2Array()
		for i in range(0, 21):
			var a := PI + i * PI / 20.0
			bell.append(Vector2(cos(a) * 17.0 * pulse, sin(a) * 15.0 / pulse + 4.0))
		bell.append(Vector2(15, 7))
		bell.append(Vector2(-15, 7))
		Art.fill_vgradient(self, bell, -12.0, 8.0, Color("fff0a8") if not hit else Color.WHITE, Art.ORANGE if not hit else Color.WHITE)
		var o := PackedVector2Array(bell)
		o.append(o[0])
		draw_polyline(o, Art.INK, 3.0, true)
		Art.soft(self, Vector2(-5, -6), 8.0, Color(1, 1, 1, 0.8))
		draw_circle(Vector2(-5, -1), 3.4, Color.WHITE)
		draw_circle(Vector2(5, -1), 3.4, Color.WHITE)
		draw_circle(Vector2(-4, -1), 1.7, Art.INK)
		draw_circle(Vector2(6, -1), 1.7, Art.INK)
