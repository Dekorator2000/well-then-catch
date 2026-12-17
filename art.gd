extends Node2D
# Уся графіка: об'ємний корпус консолі, екран, їжачок (картинка) та яблука

const INK := Color(0.1, 0.12, 0.1)
const APPLE := Color(0.82, 0.12, 0.1)
const LEAF := Color(0.2, 0.45, 0.2)
const WOOD := Color(0.5, 0.33, 0.18)
const SPR := Vector2(237, 290)   # розмір їжачка на екрані
const HOP := 140.0               # висота верхнього рівня (їжачок стрибає на пеньок)
const HEADER := {"pl": "GRA NA EKRANIE", "uk": "ГРА НА ЕКРАНІ", "en": "GAME ON SCREEN", "de": "SPIEL AUF DEM SCHIRM"}

var game                  # посилання на main.gd
var tex: Texture2D        # їжачок з кошиком
var wave: Texture2D       # їжачок, що махає (для меню)
var emblem: Texture2D     # круглий значок з їжачком
var preview := false      # малюємо лише їжачка для меню
var overlay := false      # верхній шар: відблиски скла і кнопок


func _ready() -> void:
	tex = load("res://hedgehog.png")
	wave = load("res://hedgehog_wave.png")
	emblem = load("res://emblem.png")


# --- Малі помічники для "об'ємної" графіки ---
func _rr(rect: Rect2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if r <= 0.0:
		return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var cs := [Vector2(rect.end.x - r, rect.position.y + r), Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r), Vector2(rect.position.x + r, rect.position.y + r)]
	for k in 4:
		for i in 7:
			var a: float = (k * 0.5 + i / 6.0 * 0.5 - 0.5) * PI
			pts.append(cs[k] + Vector2.from_angle(a) * r)
	return pts


func _grad(rect: Rect2, r: float, top: Color, bottom: Color) -> void:
	var pts := _rr(rect, r)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bottom, clampf((p.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
	draw_polygon(pts, cols)


func _shadow(rect: Rect2, r: float, depth: float) -> void:
	for i in 8:
		var g := float(i) * depth / 8.0
		var moved := Rect2(rect.position + Vector2(0, depth * 0.6), rect.size).grow(g)
		draw_colored_polygon(_rr(moved, r + g), Color(0, 0, 0, 0.05))


func _oval(c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, color)


func _apple(p: Vector2, alpha: float) -> void:
	draw_circle(p + Vector2(-6, 2), 15, Color(APPLE, alpha))
	draw_circle(p + Vector2(6, 2), 15, Color(APPLE, alpha))
	draw_circle(p + Vector2(-8, -3), 4, Color(1, 1, 1, alpha * 0.5))
	draw_line(p + Vector2(0, -10), p + Vector2(3, -23), Color(INK, alpha), 4)
	_oval(p + Vector2(11, -19), Vector2(9, 5), Color(LEAF, alpha))


func _pear(p: Vector2, alpha: float) -> void:
	var body := Color(0.72, 0.82, 0.18, alpha)
	draw_circle(p + Vector2(0, 7), 15, body)
	draw_circle(p + Vector2(0, -8), 10, body)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -6), p + Vector2(9, -6), p + Vector2(14, 6), p + Vector2(-14, 6)]), body)
	draw_circle(p + Vector2(-6, 5), 4, Color(1, 1, 1, alpha * 0.45))
	draw_line(p + Vector2(0, -17), p + Vector2(3, -26), Color(INK, alpha), 4)
	_oval(p + Vector2(10, -22), Vector2(8, 4), Color(LEAF, alpha))


func _text(y: float, text: String, size: int) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(232, y), text, HORIZONTAL_ALIGNMENT_CENTER, 816, size, INK)


func _tri(a: Vector2, b: Vector2, c: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c]), INK)


# --- Головний малюнок ---
func _draw() -> void:
	if game == null:
		return
	if preview:
		if wave:
			draw_texture_rect(wave, Rect2(100, 215, 238, 380), false)
		return
	if overlay:
		_gloss()
		return
	_console()
	_branches()

	var slot: int = game.hero_slot
	var top := slot % 2 == 0
	var side := 1.0 if slot >= 2 else -1.0
	var mood: String = game.message_key
	var bounce := -10.0 if (mood == "catch" or mood == "win") else 0.0
	var tint := Color.WHITE
	if mood == "miss":
		tint = Color(1, 0.7, 0.7)
	elif mood == "over":
		tint = Color(0.75, 0.75, 0.75)
	if top:
		_grad(Rect2(530, 432, 220, 26), 12, WOOD.lightened(0.25), WOOD.darkened(0.3))
		draw_line(Vector2(560, 458), Vector2(560, 566), WOOD.darkened(0.25), 12)
		draw_line(Vector2(720, 458), Vector2(720, 566), WOOD.darkened(0.25), 12)
	else:
		_oval(Vector2(640, 574), Vector2(95, 10), Color(0, 0, 0, 0.22))
	var shift := -HOP if top else 0.0
	draw_set_transform(Vector2(640, 0), 0.0, Vector2(side, 1))
	if tex:
		draw_texture_rect(tex, Rect2(Vector2(-SPR.x / 2.0, 575.0 - SPR.y + shift + bounce), SPR), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for item in game.items:
		var pos: Vector2 = game._segment_center(item["gutter"], item["step"])
		if item["kind"] == "pear":
			_pear(pos, 1.0)
		else:
			_apple(pos, 1.0)


func _console() -> void:
	# Стіл, тінь і корпус із фаскою та блиском
	_grad(Rect2(0, 0, 1280, 720), 0, Color(0.2, 0.22, 0.27), Color(0.07, 0.08, 0.11))
	_shadow(Rect2(8, 8, 1264, 700), 80, 22)
	_grad(Rect2(6, 4, 1268, 706), 80, Color(0.98, 0.99, 1.0), Color(0.58, 0.62, 0.69))
	_grad(Rect2(16, 14, 1248, 686), 72, Color(0.92, 0.94, 0.97), Color(0.74, 0.78, 0.85))
	draw_line(Vector2(90, 8), Vector2(1190, 8), Color(1, 1, 1, 0.9), 3)
	# Рамка екрана
	_shadow(Rect2(226, 8, 828, 612), 40, 14)
	_grad(Rect2(226, 8, 828, 612), 40, Color(0.16, 0.18, 0.22), Color(0.36, 0.39, 0.45))
	_grad(Rect2(232, 12, 816, 604), 36, Color(0.97, 0.98, 1.0), Color(0.78, 0.82, 0.88))
	_text(36, HEADER[game.lang], 26)
	_text(610, "WELL THEN, CATCH!", 24)
	_grad(Rect2(244, 44, 792, 544), 26, Color(0.16, 0.18, 0.22), Color(0.45, 0.48, 0.54))
	_grad(Rect2(250, 50, 780, 532), 20, Color(0.6, 0.67, 0.53), Color(0.72, 0.78, 0.64))
	_grad(Rect2(250, 50, 780, 46), 20, Color(0, 0, 0, 0.25), Color(0, 0, 0, 0))
	for p in [Vector2(246, 26), Vector2(1034, 26), Vector2(246, 602), Vector2(1034, 602)]:
		draw_circle(p, 6, Color(0.5, 0.54, 0.6))
		draw_circle(p + Vector2(-1.5, -1.5), 3, Color(0.92, 0.94, 0.98))
		draw_line(p + Vector2(-4, 3), p + Vector2(4, -3), Color(0.3, 0.33, 0.38), 1.5)
	# Емблема з їжачком
	draw_circle(Vector2(118, 100), 58, Color(0.2, 0.22, 0.27))
	draw_circle(Vector2(118, 100), 53, Color(0.95, 0.96, 0.98))
	if emblem:
		draw_texture_rect(emblem, Rect2(66, 48, 104, 104), false)
	# Трава
	for x in range(290, 1020, 46):
		_oval(Vector2(x, 570), Vector2(30, 14), Color(LEAF, 0.7))


func _branches() -> void:
	for gutter in 4:
		var a: Vector2 = game._segment_center(gutter, 0) + Vector2(0, 26)
		var b: Vector2 = game._segment_center(gutter, 4) + Vector2(0, 26)
		for i in 5:
			var p := a.lerp(b, i / 4.0)
			draw_line(p, Vector2(p.x, minf(p.y + 60.0, 556.0)), Color(WOOD, 0.9), 7)
		draw_line(a, b, WOOD.darkened(0.2), 12)
		draw_line(a + Vector2(0, -4), b + Vector2(0, -4), WOOD.lightened(0.3), 3)
		var out := -1.0 if gutter < 2 else 1.0
		_oval(a + Vector2(out * 26, -24), Vector2(34, 13), LEAF)
		for step in 5:
			_apple(game._segment_center(gutter, step), 0.12)


func _gloss() -> void:
	# Відблиск на склі екрана
	draw_colored_polygon(PackedVector2Array([Vector2(262, 58), Vector2(700, 58), Vector2(470, 574), Vector2(262, 574)]), Color(1, 1, 1, 0.07))
	draw_colored_polygon(PackedVector2Array([Vector2(730, 58), Vector2(820, 58), Vector2(590, 574), Vector2(500, 574)]), Color(1, 1, 1, 0.04))
	# Блиск і затінок на круглих кнопках
	for c in [Vector2(120, 285), Vector2(120, 525), Vector2(1160, 285), Vector2(1160, 525)]:
		draw_arc(c, 76, 0.4, PI - 0.4, 24, Color(0, 0, 0, 0.25), 6)
		_oval(c + Vector2(-20, -42), Vector2(46, 22), Color(1, 1, 1, 0.4))
	# Світлодіоди: яка гра увімкнена (А - зелений, Б - червоний, пауза - жовтий)
	var colors := [Color(0.2, 1.0, 0.3), Color(1.0, 0.2, 0.15), Color(1.0, 0.85, 0.15)]
	var lit := [not game.hard, game.hard, game.menu.visible]
	for i in 3:
		var c := Vector2(1086, 53 + i * 55)
		draw_circle(c, 10, Color(0.15, 0.17, 0.2))
		var col: Color = colors[i]
		draw_circle(c, 7, col if lit[i] else col.darkened(0.75))
		if lit[i]:
			draw_circle(c, 13, Color(col, 0.25))
			draw_circle(c + Vector2(-2, -2), 2.5, Color(1, 1, 1, 0.85))
	# Виразні стрілки на кнопках: куди стане їжачок
	_arrow(Vector2(120, 285), Vector2(-1, -1))
	_arrow(Vector2(120, 525), Vector2(-1, 1))
	_arrow(Vector2(1160, 285), Vector2(1, -1))
	_arrow(Vector2(1160, 525), Vector2(1, 1))


func _arrow(c: Vector2, dir: Vector2) -> void:
	var d := dir.normalized()
	var n := d.orthogonal()
	var navy := Color(0.03, 0.05, 0.35)
	var tail := c - d * 44.0
	var base := c + d * 6.0
	var tip := c + d * 52.0
	var white_head := PackedVector2Array([tip, base + n * 36.0, base - n * 36.0])
	var mid := (tip + base + n * 36.0 + base - n * 36.0) / 3.0
	var dark_head := PackedVector2Array()
	for p in white_head:
		dark_head.append(mid + (p - mid) * 1.22)
	draw_colored_polygon(dark_head, navy)
	draw_line(tail, base, navy, 30.0)
	draw_line(tail, base + d * 12.0, Color.WHITE, 19.0)
	draw_colored_polygon(white_head, Color.WHITE)
