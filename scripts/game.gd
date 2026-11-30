extends Node2D
## Virion - level 1 draft ("Il Plasma").
## Builds the whole level in code so the draft stays easy to edit: change the
## rects in _build_grid() and the entity lists, and the level changes.

const T := 32
const W := 112
const H := 18

const COL_VIOLET := Color("6a2fe0")
const COL_VIOLET_DARK := Color("4a1aa8")
const COL_LIME := Color("a8f53a")
const COL_ORANGE := Color("ff7a00")
const COL_CYAN := Color("19f0ff")
const COL_PINK := Color("ff2f86")
const COL_YELLOW := Color("ffe14d")

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const HudScript := preload("res://scripts/hud.gd")
const BgScript := preload("res://scripts/background.gd")
const BurstScript := preload("res://scripts/burst.gd")

# '#' solid, '^' acid, '.' empty
var grid: Array = []

# [kind, tile x, tile y]
var enemy_spawns := [
	["crawler", 20, 15], ["crawler", 66, 15], ["crawler", 72, 15], ["crawler", 76, 15], ["crawler", 99, 15],
	["floater", 48, 7], ["floater", 57, 6], ["floater", 70, 9],
]
var pickup_spawns := [
	["orb", 14, 10], ["orb", 52, 12], ["orb", 69, 11],
	["ribo", 29, 15], ["ribo", 61, 15], ["ribo", 93, 15],
	["goal", 106, 14],
]
var signs := [
	[2, 10, "Espulso dallo sciame.\nRitrova la strada verso il Nucleo."],
	[8, 7, "Attacco a spine: ogni colpo\nricarica energia"],
	[21, 12, "Enzima acido: non toccarlo"],
	[33, 12, "Salta\ntra le\npareti"],
	[39, 6, "Sparo a distanza\nCambia arma"],
	[76, 9, "Scatto: salta e scatta\nper superare la vasca"],
	[101, 9, "Il Nucleo"],
]

var player: CharacterBody2D
var enemies_root: Node2D
var fx_root: Node2D
var checkpoint := Vector2.ZERO
var started := false
var won := false
var kills := 0
var t0 := 0.0
var toast_text := ""
var toast_time := 0.0


func _ready() -> void:
	_build_grid()
	add_child(BgScript.new())
	_build_walls()
	_build_acid()

	enemies_root = Node2D.new()
	add_child(enemies_root)
	for p in pickup_spawns:
		_spawn_pickup(p[0], p[1], p[2])

	player = CharacterBody2D.new()
	player.set_script(PlayerScript)
	player.position = Vector2(3 * T + 16, 15 * T + 12)
	player.game = self
	add_child(player)
	checkpoint = player.position
	player.died.connect(_on_player_died)

	fx_root = Node2D.new()
	add_child(fx_root)

	_spawn_enemies()

	var hud := CanvasLayer.new()
	var hud_ctrl := Control.new()
	hud_ctrl.set_script(HudScript)
	hud_ctrl.game = self
	hud_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_ctrl)
	add_child(hud)


func _process(delta: float) -> void:
	toast_time -= delta
	if not started and (Input.is_anything_pressed()):
		started = true
		t0 = Time.get_ticks_msec() / 1000.0
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()


func say(msg: String) -> void:
	toast_text = msg
	toast_time = 2.2


func burst(pos: Vector2, color: Color, count: int = 10) -> void:
	var b := Node2D.new()
	b.set_script(BurstScript)
	b.position = pos
	b.setup(color, count)
	fx_root.add_child(b)


func elapsed() -> int:
	return int(Time.get_ticks_msec() / 1000.0 - t0)


func win() -> void:
	won = true
	burst(player.position, COL_PINK, 40)
	burst(player.position, COL_YELLOW, 40)


func solid_at(tx: int, ty: int) -> bool:
	if ty < 0 or ty >= H or tx < 0 or tx >= W:
		return true
	return grid[ty][tx] == "#"


func _rect(x: int, y: int, w: int, h: int, c: String = "#") -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			if j >= 0 and j < H and i >= 0 and i < W:
				grid[j][i] = c


func _build_grid() -> void:
	for y in H:
		var row := []
		row.resize(W)
		row.fill(".")
		grid.append(row)
	_rect(0, 0, W, 1)
	_rect(0, 0, 1, H)
	_rect(W - 1, 0, 1, H)
	_rect(0, 16, W, 2)
	# start area
	_rect(9, 13, 3, 1)
	_rect(13, 11, 3, 1)
	_rect(17, 13, 2, 1)
	_rect(23, 16, 5, 1, "^")
	# wall-jump shaft
	_rect(31, 4, 2, 9)
	_rect(36, 4, 2, 12)
	# acid lake with platforms
	_rect(41, 16, 19, 1, "^")
	_rect(41, 13, 3, 1)
	_rect(46, 11, 3, 1)
	_rect(51, 13, 3, 1)
	_rect(55, 10, 3, 1)
	# arena
	_rect(62, 1, 16, 6)
	_rect(68, 12, 4, 1)
	# dash pit
	_rect(79, 13, 3, 3)
	_rect(82, 16, 9, 1, "^")


func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	# merge horizontal runs into one shape each
	for y in H:
		var x := 0
		while x < W:
			if grid[y][x] == "#":
				var start := x
				while x < W and grid[y][x] == "#":
					x += 1
				var shape := RectangleShape2D.new()
				shape.size = Vector2((x - start) * T, T)
				var cs := CollisionShape2D.new()
				cs.shape = shape
				cs.position = Vector2(start * T + (x - start) * T / 2.0, y * T + T / 2.0)
				body.add_child(cs)
			else:
				x += 1
	var draw_node := Node2D.new()
	draw_node.z_index = -1
	draw_node.draw.connect(_draw_terrain.bind(draw_node))
	add_child(draw_node)


func _draw_terrain(n: Node2D) -> void:
	for y in H:
		for x in W:
			if grid[y][x] != "#":
				continue
			var r := Rect2(x * T, y * T, T, T)
			n.draw_rect(r, COL_VIOLET)
			var top: bool = y > 0 and grid[y - 1][x] != "#"
			if top:
				n.draw_rect(Rect2(x * T, y * T, T, 9), COL_LIME)
				n.draw_rect(Rect2(x * T, y * T + 2, T, 2), Color("e2ff9a"))
				n.draw_rect(Rect2(x * T, y * T + 8, T, 2), Color("7fcf1c"))
			else:
				n.draw_circle(Vector2(x * T + 9, y * T + 10), 3, COL_VIOLET_DARK)
				n.draw_circle(Vector2(x * T + 24, y * T + 20), 2.5, COL_VIOLET_DARK)
	for s in signs:
		var lines: PackedStringArray = String(s[2]).split("\n")
		for i in lines.size():
			var pos := Vector2(s[0] * T, s[1] * T + i * 20)
			n.draw_string_outline(ThemeDB.fallback_font, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color("3a1688"))
			n.draw_string(ThemeDB.fallback_font, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _build_acid() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	add_child(area)
	for y in H:
		var x := 0
		while x < W:
			if grid[y][x] == "^":
				var start := x
				while x < W and grid[y][x] == "^":
					x += 1
				var shape := RectangleShape2D.new()
				shape.size = Vector2((x - start) * T, 20)
				var cs := CollisionShape2D.new()
				cs.shape = shape
				cs.position = Vector2(start * T + (x - start) * T / 2.0, y * T + 22)
				area.add_child(cs)
			else:
				x += 1
	area.body_entered.connect(_on_acid_entered)
	var draw_node := Node2D.new()
	draw_node.draw.connect(_draw_acid.bind(draw_node))
	add_child(draw_node)
	var tw := create_tween().set_loops()
	tw.tween_property(draw_node, "modulate:a", 0.8, 0.6)
	tw.tween_property(draw_node, "modulate:a", 1.0, 0.6)


func _draw_acid(n: Node2D) -> void:
	for y in H:
		for x in W:
			if grid[y][x] == "^":
				n.draw_rect(Rect2(x * T, y * T + 6, T, T - 6), COL_ORANGE)
				n.draw_rect(Rect2(x * T, y * T + 6, T, 6), Color("ffc21a"))
				n.draw_circle(Vector2(x * T + 10, y * T + 20), 2, Color("fff0a0"))
				n.draw_circle(Vector2(x * T + 23, y * T + 25), 1.5, Color("fff0a0"))


func _on_acid_entered(body: Node) -> void:
	if body == player:
		player.acid_hit()


func _spawn_pickup(kind: String, tx: int, ty: int) -> void:
	var p := Area2D.new()
	p.set_script(PickupScript)
	p.kind = kind
	p.game = self
	p.position = Vector2(tx * T + 16, ty * T + (0 if kind == "goal" else 16))
	add_child(p)


func _spawn_enemies() -> void:
	for c in enemies_root.get_children():
		c.queue_free()
	for e in enemy_spawns:
		var en := CharacterBody2D.new()
		en.set_script(EnemyScript)
		en.kind = e[0]
		en.game = self
		en.player = player
		en.position = Vector2(e[1] * T + 16, e[2] * T + 14)
		enemies_root.add_child(en)


func _on_player_died() -> void:
	for b in get_tree().get_nodes_in_group("enemy_bullets"):
		b.queue_free()
	_spawn_enemies()
	say("Sei tornato all'ultimo ribosoma")
