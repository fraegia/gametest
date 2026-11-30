extends Control
## Health hexagons, quantum energy bar, weapon name, intro and end panels, toast.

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
	draw_string_outline(f, pos, s, align, center_w, size, 6, Color("3a1688"))
	draw_string(f, pos, s, align, center_w, size, col)


func _panel(rect: Rect2) -> void:
	draw_rect(rect, Color(0.114, 0.078, 0.275, 0.85))


func _draw() -> void:
	var p: CharacterBody2D = game.player
	if p == null:
		return
	for i in p.MAX_HP:
		var pts := _hexagon(Vector2(30 + i * 30, 34), 12)
		var full: bool = i < p.hp
		draw_colored_polygon(pts, Color("ff2f86") if full else Color(0.23, 0.09, 0.53, 0.55))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, Color.WHITE, 3.0)
	var bar := Rect2(190, 24, 150, 20)
	draw_rect(bar, Color(0.23, 0.09, 0.53, 0.6))
	if p.energy > 0:
		draw_rect(Rect2(bar.position, Vector2(150.0 * p.energy / p.MAX_ENERGY, 20)), Color("19f0ff"))
	draw_rect(bar, Color.WHITE, false, 3.0)
	for i in range(1, p.MAX_ENERGY):
		var x: float = 190.0 + 150.0 * i / p.MAX_ENERGY
		draw_line(Vector2(x, 26), Vector2(x, 42), Color(1, 1, 1, 0.6), 2.0)
	var w: Dictionary = p.WEAPONS[p.weapon]
	_text(Vector2(20, 76), "%s  -  costo %d" % [w.name, w.cost], 18, Color.WHITE)

	if game.toast_time > 0.0:
		_text(Vector2(0, 112), game.toast_text, 22, Color.WHITE, 960.0)

	if not game.started:
		_panel(Rect2(150, 150, 660, 240))
		_text(Vector2(150, 215), "VIRION", 54, Color("ff2f86"), 660.0)
		_text(Vector2(150, 270), "Eri il ceppo piu' forte dello sciame. Ora sei solo, nel plasma.", 18, Color.WHITE, 660.0)
		_text(Vector2(150, 298), "Attraversa il Plasma e raggiungi il Nucleo.", 18, Color.WHITE, 660.0)
		_text(Vector2(150, 360), "Premi un tasto o un pulsante per iniziare", 20, Color("a8f53a"), 660.0)
	elif game.won:
		_panel(Rect2(180, 160, 600, 220))
		_text(Vector2(180, 225), "Nucleo raggiunto", 40, Color("a8f53a"), 600.0)
		_text(Vector2(180, 285), "Tempo: %d s   -   Difese eliminate: %d" % [game.elapsed(), game.kills], 18, Color.WHITE, 600.0)
		_text(Vector2(180, 345), "Fine della bozza. R / Select per rigiocare", 20, Color("ff9ad2"), 600.0)
