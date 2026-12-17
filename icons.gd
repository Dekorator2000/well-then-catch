extends Control
# Малі значки, намальовані кодом: чашка гарячої кави та динамік

var kind := "cup"
var muted := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(40, 46)


func _draw() -> void:
	if kind == "cup":
		_cup()
	else:
		_speaker()


func _cup() -> void:
	var brown := Color(0.35, 0.2, 0.1)
	# блюдце, чашка, ручка, кава
	draw_colored_polygon(PackedVector2Array([Vector2(3, 38), Vector2(37, 38), Vector2(33, 44), Vector2(7, 44)]), Color(0.92, 0.9, 0.86))
	draw_colored_polygon(PackedVector2Array([Vector2(5, 18), Vector2(31, 18), Vector2(28, 38), Vector2(8, 38)]), Color.WHITE)
	draw_arc(Vector2(32, 26), 6.5, -PI / 2.0, PI / 2.0, 12, Color.WHITE, 4.0)
	draw_polyline(PackedVector2Array([Vector2(5, 18), Vector2(8, 38), Vector2(28, 38), Vector2(31, 18)]), brown, 2.0)
	var top := PackedVector2Array()
	for i in 20:
		top.append(Vector2(18 + cos(TAU * i / 20.0) * 13, 18 + sin(TAU * i / 20.0) * 4))
	draw_colored_polygon(top, brown)
	# пара над гарячою кавою
	for x in [11.0, 18.0, 25.0]:
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(Vector2(x + sin(i * 0.9 + x) * 2.5, 13 - i * 1.5))
		draw_polyline(pts, Color(1, 1, 1, 0.9), 2.5)


func _speaker() -> void:
	var body := PackedVector2Array([Vector2(5, 16), Vector2(14, 16), Vector2(25, 6), Vector2(25, 38), Vector2(14, 28), Vector2(5, 28)])
	draw_colored_polygon(body, Color.WHITE)
	if muted:
		draw_line(Vector2(8, 4), Vector2(40, 40), Color(0.1, 0.1, 0.15), 9.0)
		draw_line(Vector2(8, 4), Vector2(40, 40), Color(1, 0.25, 0.25), 5.0)
	else:
		draw_arc(Vector2(25, 22), 8, -0.9, 0.9, 10, Color.WHITE, 3.5)
		draw_arc(Vector2(25, 22), 15, -0.9, 0.9, 12, Color.WHITE, 3.5)
