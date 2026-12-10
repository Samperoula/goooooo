extends Node2D


func _ready() -> void:
	var camara: Camera2D = get_node("cantuña/Camera2D")
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = 215
	camara.limit_bottom = 192
	camara.drag_horizontal_enabled = false
	camara.drag_vertical_enabled = false


func _draw() -> void:
	draw_rect(Rect2(0, 0, 215, 192), Color("#202630"))
	draw_rect(Rect2(8, 58, 199, 66), Color("#323944"))
	draw_rect(Rect2(8, 126, 199, 58), Color("#29252d"))
	draw_line(Vector2(8, 125), Vector2(206, 125), Color("#78616b"))
	for x in range(12, 205, 16):
		for y in range(60, 184, 16):
			draw_circle(Vector2(x, y), 0.6, Color("#55525d"))
