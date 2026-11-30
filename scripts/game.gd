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
const Art := preload("res://scripts/art.gd")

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
	_build_deco()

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
	_t += delta
	if _deco:
		_deco.queue_redraw()
	if _acid_node:
		_acid_node.queue_redraw()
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


func _empty(tx: int, ty: int) -> bool:
	if ty < 0 or ty >= H or tx < 0 or tx >= W:
		return false
	return grid[ty][tx] != "#"


func _body_color(y: float) -> Color:
	var k := clampf(y / (H * T), 0.0, 1.0)
	return Art.MEMBRANE.lerp(Art.MEMBRANE_DEEP, k)


func _draw_terrain(n: Node2D) -> void:
	var R := 13.0
	for y in H:
		for x in W:
			if grid[y][x] != "#":
				continue
			var up := _empty(x, y - 1)
			var dn := _empty(x, y + 1)
			var lf := _empty(x - 1, y)
			var rt := _empty(x + 1, y)
			var corners := 0
			if up and lf: corners |= 1
			if up and rt: corners |= 2
			if dn and rt: corners |= 4
			if dn and lf: corners |= 8
			var rect := Rect2(x * T, y * T, T, T)
			var pts := Art.rounded_poly(rect, R, corners)
			Art.fill_vgradient(n, pts, y * T, (y + 1) * T, _body_color(y * T), _body_color((y + 1) * T))
	# soft organelle texture inside the body
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in H:
		for x in W:
			if grid[y][x] != "#":
				continue
			if rng.randf() < 0.22 and not (_empty(x, y - 1) or _empty(x, y + 1) or _empty(x - 1, y) or _empty(x + 1, y)):
				var c := Vector2(x * T + rng.randf_range(6, 26), y * T + rng.randf_range(6, 26))
				Art.soft(n, c, rng.randf_range(10, 26), Color(Art.MEMBRANE_LIGHT, 0.28))
				n.draw_circle(c, rng.randf_range(2, 4), Color(Art.MEMBRANE_DEEP, 0.55))
			elif rng.randf() < 0.1:
				Art.soft(n, Vector2(x * T + 16, y * T + 16), 22, Color(Art.CORAL, 0.10))
	# glossy membrane rim on every exposed edge
	for y in H:
		for x in W:
			if grid[y][x] != "#":
				continue
			var x0 := float(x * T)
			var y0 := float(y * T)
			var up := _empty(x, y - 1)
			var dn := _empty(x, y + 1)
			var lf := _empty(x - 1, y)
			var rt := _empty(x + 1, y)
			if up:
				var a := x0 + (R if lf else 0.0)
				var b := x0 + T - (R if rt else 0.0)
				n.draw_rect(Rect2(a, y0, b - a, 11), Art.MOSS_DARK)
				n.draw_rect(Rect2(a, y0, b - a, 7), Art.MOSS)
				n.draw_rect(Rect2(a, y0 + 1, b - a, 2.5), Color("eaffb0"))
				if lf:
					n.draw_arc(Vector2(x0 + R, y0 + R), R, PI, PI * 1.5, 7, Art.MOSS, 7.0, true)
				if rt:
					n.draw_arc(Vector2(x0 + T - R, y0 + R), R, PI * 1.5, TAU, 7, Art.MOSS, 7.0, true)
			if lf:
				var a2 := y0 + (R if up else 0.0)
				var b2 := y0 + T - (R if dn else 0.0)
				n.draw_line(Vector2(x0 + 1.5, a2), Vector2(x0 + 1.5, b2), Color(Art.MEMBRANE_LIGHT, 0.9), 3.0, true)
			if rt:
				var a3 := y0 + (R if up else 0.0)
				var b3 := y0 + T - (R if dn else 0.0)
				n.draw_line(Vector2(x0 + T - 1.5, a3), Vector2(x0 + T - 1.5, b3), Color(Art.MEMBRANE_DEEP, 0.9), 3.0, true)
			if dn:
				var a4 := x0 + (R if lf else 0.0)
				var b4 := x0 + T - (R if rt else 0.0)
				n.draw_line(Vector2(a4, y0 + T - 1.5), Vector2(b4, y0 + T - 1.5), Color(Art.INK, 0.55), 3.0, true)
	for s in signs:
		var lines: PackedStringArray = String(s[2]).split("\n")
		for i in lines.size():
			var pos := Vector2(s[0] * T, s[1] * T + i * 20)
			n.draw_string_outline(ThemeDB.fallback_font, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 8, Color(Art.INK, 0.8))
			n.draw_string(ThemeDB.fallback_font, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _top_tiles() -> Array:
	var out := []
	for y in H:
		for x in W:
			if grid[y][x] == "#" and _empty(x, y - 1):
				out.append(Vector2i(x, y))
	return out


var _acid_node: Node2D
var _tops: Array = []
var _deco: Node2D
var _t := 0.0


func _build_deco() -> void:
	_tops = _top_tiles()
	_deco = Node2D.new()
	_deco.z_index = 0
	_deco.draw.connect(_draw_deco)
	add_child(_deco)


func _draw_deco() -> void:
	var cam_x := player.position.x if player else 0.0
	for tt in _tops:
		var wx: float = tt.x * T
		if absf(wx - cam_x) > 620.0:
			continue
		var wy: float = tt.y * T
		for k in 2:
			var bx := wx + 6.0 + k * 18.0
			var sway := sin(_t * 2.0 + bx * 0.05) * 3.0
			var h: float = 6.0 + ((tt.x * 7 + k * 5) % 5)
			var tip := Vector2(bx + sway, wy - h)
			_deco.draw_line(Vector2(bx, wy + 2), tip, Art.MOSS, 3.0, true)
			_deco.draw_circle(tip, 2.6, Color("eaffb0"))
	for tt in _tops:
		var wx2: float = tt.x * T
		if absf(wx2 - cam_x) > 620.0:
			continue
		if (tt.x * 13 + tt.y * 7) % 5 == 0:
			Art.soft(_deco, Vector2(wx2 + 16, tt.y * T - 6), 22.0, Color(Art.MOSS, 0.25 + 0.1 * sin(_t * 2.0 + wx2)))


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
	draw_node.z_index = 2
	_acid_node = draw_node


func _draw_acid(n: Node2D) -> void:
	var cam_x := player.position.x if player else 0.0
	for y in H:
		for x in W:
			if grid[y][x] != "^":
				continue
			var wx := float(x * T)
			if absf(wx - cam_x) > 640.0:
				continue
			var wy := float(y * T)
			var left_open: bool = x > 0 and grid[y][x - 1] != "^"
			# translucent glowing pool
			n.draw_polygon(PackedVector2Array([Vector2(wx, wy + 12), Vector2(wx + T, wy + 12), Vector2(wx + T, wy + T), Vector2(wx, wy + T)]), PackedColorArray([Color(1.0, 0.8, 0.25, 0.92), Color(1.0, 0.8, 0.25, 0.92), Color(1.0, 0.42, 0.2, 0.96), Color(1.0, 0.42, 0.2, 0.96)]))
			var w1 := sin(_t * 2.4 + wx * 0.07) * 3.0
			var w2 := sin(_t * 2.4 + (wx + T) * 0.07) * 3.0
			n.draw_polygon(PackedVector2Array([Vector2(wx, wy + 12 + w1), Vector2(wx + T, wy + 12 + w2), Vector2(wx + T, wy + 22), Vector2(wx, wy + 22)]), PackedColorArray([Color("fff2a0"), Color("fff2a0"), Color(1, 0.9, 0.5, 0.5), Color(1, 0.9, 0.5, 0.5)]))
			n.draw_line(Vector2(wx, wy + 12 + w1), Vector2(wx + T, wy + 12 + w2), Color.WHITE, 2.5, true)
			var bub := fposmod(_t * 18.0 + wx * 3.1, 20.0)
			n.draw_arc(Vector2(wx + 10 + sin(_t + wx) * 4.0, wy + 28 - bub), 3.0, 0.0, TAU, 10, Color(1, 1, 1, 0.8), 1.5, true)
			if (x * 3 + y) % 4 == 0:
				Art.soft(n, Vector2(wx + 16, wy + 10), 30.0, Color(1.0, 0.7, 0.2, 0.4))
			if left_open:
				pass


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
