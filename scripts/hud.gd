extends Control
## HUD drawn at 1920x1080: glossy hexagon health, glowing energy bar, weapon name,
## intro and end panels, and a short toast line.

const Art := preload("res://scripts/art.gd")
const K := 2.0

var game: Node2D


func _process(_delta: float) -> void:
	queue_redraw()


func _hexagon(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 6:
		var a := PI / 6.0 + k * PI / 3.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


func _text(pos: Vector2, s: String, size: int, col: Color, center_w: float = -1.0) -> void:
	var f := ThemeDB.fallback_font
	var align := HORIZONTAL_ALIGNMENT_LEFT if center_w < 0 else HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(f, pos * K, s, align, center_w * K if center_w > 0 else -1.0, int(size * K), 10, Color(Art.INK, 0.85))
	draw_string(f, pos * K, s, align, center_w * K if center_w > 0 else -1.0, int(size * K), col)


func _panel(rect: Rect2) -> void:
	var r := Rect2(rect.position * K, rect.size * K)
	var pts := Art.rounded_poly(r, 36.0)
	Art.fill_vgradient(self, pts, r.position.y, r.end.y, Color(0.22, 0.12, 0.5, 0.92), Color(0.14, 0.06, 0.38, 0.92))
	Art.outline(self, pts, Color(1, 1, 1, 0.55), 4.0)


func _draw() -> void:
	var p: CharacterBody2D = game.player
	if p == null:
		return
	for i in p.MAX_HP:
		var c := Vector2(36 + i * 36, 38) * K
		var full: bool = i < p.hp
		var pts := _hexagon(c, 15.0 * K)
		if full:
			Art.soft(self, c, 30.0 * K, Color(Art.CORAL, 0.35))
		draw_colored_polygon(pts, Color(Art.INK, 0.9))
		draw_colored_polygon(_hexagon(c, 12.5 * K), Art.CORAL if full else Color(0.3, 0.2, 0.6, 0.6))
		if full:
			Art.soft(self, c + Vector2(-4, -5) * K, 7.0 * K, Color(1, 1, 1, 0.85))
	var bar := Rect2(Vector2(230, 26) * K, Vector2(170, 24) * K)
	var bp := Art.rounded_poly(bar, 12.0 * K)
	Art.fill_vgradient(self, bp, bar.position.y, bar.end.y, Color(0.12, 0.05, 0.35, 0.9), Color(0.25, 0.12, 0.55, 0.9))
	if p.energy > 0:
		var fill := Rect2(bar.position + Vector2(3, 3) * K, Vector2((bar.size.x - 6.0 * K) * p.energy / p.MAX_ENERGY, bar.size.y - 6.0 * K))
		var fp := Art.rounded_poly(fill, 9.0 * K)
		Art.fill_vgradient(self, fp, fill.position.y, fill.end.y, Color("a8fffb"), Art.AQUA)
		Art.soft(self, Vector2(fill.end.x, fill.get_center().y), 18.0 * K, Color(Art.AQUA, 0.5))
	Art.outline(self, bp, Color(1, 1, 1, 0.85), 3.0)
	for i in range(1, p.MAX_ENERGY):
		var x: float = bar.position.x + bar.size.x * i / p.MAX_ENERGY
		draw_line(Vector2(x, bar.position.y + 6.0 * K), Vector2(x, bar.end.y - 6.0 * K), Color(Art.INK, 0.35), 2.0)
	var w: Dictionary = p.WEAPONS[p.weapon]
	_text(Vector2(24, 82), "%s  -  costo %d" % [w.name, w.cost], 17, Color.WHITE)

	if game.toast_time > 0.0:
		_text(Vector2(0, 124), game.toast_text, 22, Color.WHITE, 960.0)

	if not game.started:
		_panel(Rect2(150, 140, 660, 260))
		_text(Vector2(150, 215), "VIRION", 56, Art.CORAL_LIGHT, 660.0)
		_text(Vector2(150, 272), "Eri il ceppo piu' forte dello sciame. Ora sei solo, nel plasma.", 18, Color.WHITE, 660.0)
		_text(Vector2(150, 300), "Attraversa il Plasma e raggiungi il Nucleo.", 18, Color.WHITE, 660.0)
		_text(Vector2(150, 366), "Premi un tasto o un pulsante per iniziare", 20, Art.MOSS, 660.0)
	elif game.won:
		_panel(Rect2(180, 150, 600, 240))
		_text(Vector2(180, 225), "Nucleo raggiunto", 42, Art.MOSS, 600.0)
		_text(Vector2(180, 290), "Tempo: %d s   -   Difese eliminate: %d" % [game.elapsed(), game.kills], 18, Color.WHITE, 600.0)
		_text(Vector2(180, 350), "Fine della bozza. R / Select per rigiocare", 20, Art.CORAL_LIGHT, 600.0)
