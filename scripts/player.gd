extends CharacterBody2D
## Virion: agile movement (jump, wall-jump, dash), spine melee and ranged quantum weapons.

signal died

const MAX_HP := 5
const MAX_ENERGY := 6
const SPEED := 260.0
const JUMP_V := -620.0
const GRAVITY := 1400.0
const WEAPONS := [
	{"name": "Dardo RNA", "cost": 1, "speed": 720.0, "dmg": 1, "life": 0.9, "pierce": false, "cd": 0.2},
	{"name": "Onda quantica", "cost": 2, "speed": 430.0, "dmg": 2, "life": 0.95, "pierce": true, "cd": 0.45},
]

var game: Node2D
var hp := MAX_HP
var energy := MAX_ENERGY
var weapon := 0
var facing := 1
var dashing := 0.0
var can_dash := true
var dash_cd := 0.0
var inv := 0.0
var coyote := 0.0
var jump_buf := 0.0
var wall_lock := 0.0
var wall_grace := 0.0
var wall_dir := 0
var atk_cd := 0.0
var shot_cd := 0.0
var regen := 0.0
var last_safe := Vector2.ZERO
var slash_t := 0.0
var slash_dir := Vector2.RIGHT
var _acid_cooldown := 0.0
var angle := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 26)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 112 * 32
	cam.limit_bottom = 18 * 32
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	add_child(cam)
	last_safe = position
	z_index = 10


func _physics_process(delta: float) -> void:
	if not game.started or game.won:
		velocity = Vector2.ZERO
		return

	inv -= delta
	dash_cd -= delta
	atk_cd -= delta
	shot_cd -= delta
	wall_lock -= delta
	jump_buf -= delta
	wall_grace -= delta
	slash_t -= delta
	_acid_cooldown -= delta

	regen += delta
	if regen > 2.5:
		regen = 0.0
		energy = mini(MAX_ENERGY, energy + 1)

	var on_floor := is_on_floor()
	if on_floor:
		coyote = 0.1
		can_dash = true
		var tx := int(floor(position.x / 32.0))
		var ty := int(floor((position.y + 20.0) / 32.0))
		if game.solid_at(tx, ty):
			last_safe = position
	else:
		coyote -= delta

	var on_wall := not on_floor and is_on_wall()
	if on_wall:
		wall_grace = 0.12
		wall_dir = -1 if get_wall_normal().x > 0 else 1
		can_dash = true

	if Input.is_action_just_pressed("swap_weapon"):
		weapon = (weapon + 1) % WEAPONS.size()
		game.say(WEAPONS[weapon].name)

	var dir := Input.get_axis("move_left", "move_right")

	if dashing > 0.0:
		dashing -= delta
		velocity = Vector2(facing * 800.0, 0.0)
		if dashing <= 0.0:
			velocity.x = facing * 260.0
	else:
		if wall_lock <= 0.0:
			velocity.x = dir * SPEED
			if dir != 0.0:
				facing = 1 if dir > 0.0 else -1
		velocity.y += GRAVITY * delta
		if on_wall and int(sign(dir)) == wall_dir and velocity.y > 80.0:
			velocity.y = 80.0

		if Input.is_action_just_pressed("jump"):
			jump_buf = 0.12
		if jump_buf > 0.0:
			if coyote > 0.0:
				velocity.y = JUMP_V
				coyote = 0.0
				jump_buf = 0.0
				game.burst(position + Vector2(0, 14), Color.WHITE, 5)
			elif wall_grace > 0.0:
				velocity.y = -580.0
				velocity.x = -wall_dir * 300.0
				facing = -wall_dir
				wall_lock = 0.16
				wall_grace = 0.0
				jump_buf = 0.0
				game.burst(position + Vector2(wall_dir * 12, 0), Color("a8f53a"), 6)
		if Input.is_action_just_released("jump") and velocity.y < -200.0:
			velocity.y *= 0.45
		if Input.is_action_just_pressed("dash") and can_dash and dash_cd <= 0.0:
			dashing = 0.2
			dash_cd = 0.4
			can_dash = false
			if dir != 0.0:
				facing = 1 if dir > 0.0 else -1

	move_and_slide()

	if dashing > 0.0 and randf() < 0.6:
		game.burst(position - Vector2(facing * 10, 0), Color("ff2f86"), 1)

	if on_floor:
		angle = lerp_angle(angle, 0.0, 0.3)
	else:
		angle += facing * delta * 4.0

	if Input.is_action_just_pressed("attack") and atk_cd <= 0.0:
		_attack(on_floor)
	if Input.is_action_just_pressed("shoot") and shot_cd <= 0.0:
		_shoot()
	queue_redraw()


func _attack(on_floor: bool) -> void:
	atk_cd = 0.3
	var ox := facing * 34.0
	var oy := 0.0
	var w := 56.0
	var h := 44.0
	var mode := "side"
	slash_dir = Vector2(facing, 0)
	if Input.is_action_pressed("aim_up"):
		ox = 0.0
		oy = -34.0
		w = 44.0
		h = 56.0
		mode = "up"
		slash_dir = Vector2.UP
	elif Input.is_action_pressed("aim_down") and not on_floor:
		ox = 0.0
		oy = 34.0
		w = 44.0
		h = 56.0
		mode = "down"
		slash_dir = Vector2.DOWN
	slash_t = 0.16
	var rect := Rect2(position.x + ox - w / 2.0, position.y + oy - h / 2.0, w, h)
	var hit := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if rect.intersects(e.get_hit_rect()):
			hit = true
			var d := float(facing) if mode == "side" else signf(e.position.x - position.x)
			if d == 0.0:
				d = 1.0
			e.take_hit(1, d)
	for b in get_tree().get_nodes_in_group("enemy_bullets"):
		if rect.has_point(b.position):
			game.burst(b.position, Color("ff7a00"), 6)
			b.queue_free()
	if hit:
		energy = mini(MAX_ENERGY, energy + 1)
		if mode == "down":
			velocity.y = -480.0
			can_dash = true
		elif mode == "side":
			velocity.x = -facing * 120.0


func _shoot() -> void:
	var w: Dictionary = WEAPONS[weapon]
	if energy < w.cost:
		game.say("Energia insufficiente: colpisci con le spine")
		return
	energy -= w.cost
	shot_cd = w.cd
	var b := Area2D.new()
	b.set_script(load("res://scripts/bullet.gd"))
	b.position = position + Vector2(facing * 18, 0)
	b.direction = facing
	b.weapon = w
	b.game = game
	game.add_child(b)
	game.burst(b.position, Color("d23cff") if w.pierce else Color("19f0ff"), 5)


func add_energy(n: int) -> void:
	energy = mini(MAX_ENERGY, energy + n)


func on_kill() -> void:
	game.kills += 1
	add_energy(1)


func hurt(n: int, from_x: float) -> void:
	if inv > 0.0 or game.won:
		return
	hp -= n
	inv = 1.0
	dashing = 0.0
	var away := signf(position.x - from_x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * 300.0, -320.0)
	wall_lock = 0.2
	game.burst(position, Color("ff2f86"), 14)
	if hp <= 0:
		_die()


func acid_hit() -> void:
	if _acid_cooldown > 0.0:
		return
	_acid_cooldown = 0.2
	inv = 0.0
	hurt(1, position.x)
	if hp > 0:
		position = last_safe + Vector2(0, -4)
		velocity = Vector2.ZERO
		game.say("Enzima acido!")


func _die() -> void:
	hp = MAX_HP
	energy = MAX_ENERGY
	inv = 1.2
	position = game.checkpoint
	velocity = Vector2.ZERO
	died.emit()


func _draw() -> void:
	if inv > 0.0 and int(Time.get_ticks_msec() / 70) % 2 == 0:
		modulate.a = 0.35
	else:
		modulate.a = 1.0
	draw_set_transform(Vector2.ZERO, angle, Vector2(float(facing), 1.0))
	for i in 12:
		var a := i / 12.0 * TAU
		var c := Vector2(cos(a), sin(a))
		draw_line(c * 10.0, c * 16.0, Color("ffe14d"), 3.0)
		draw_circle(c * 17.0, 2.6, Color("ffe14d"))
	draw_circle(Vector2.ZERO, 12, Color("ff2f86"))
	draw_circle(Vector2(-3, -4), 6, Color("ff7ab4"))
	draw_circle(Vector2(3, -2), 3.6, Color.WHITE)
	draw_circle(Vector2(9, -2), 3.0, Color.WHITE)
	draw_circle(Vector2(4.5, -1.5), 1.8, Color("1d1446"))
	draw_circle(Vector2(10, -1.5), 1.5, Color("1d1446"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if slash_t > 0.0:
		var a := slash_dir.angle()
		var pts := PackedVector2Array()
		for k in range(-6, 7):
			pts.append(Vector2.from_angle(a + k * 0.14) * (30.0 + (1.0 - slash_t / 0.16) * 10.0))
		draw_polyline(pts, Color("ffe14d"), 6.0)
