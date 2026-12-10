@tool
class_name BarraPixelHUD
extends Control

const TAMANO_BASE := Vector2(48, 10)

@export var marco: Texture2D:
	set(nueva_textura):
		marco = nueva_textura
		update_minimum_size()
		queue_redraw()

@export var area_relleno := Rect2i(10, 6, 34, 5):
	set(nueva_area):
		area_relleno = nueva_area
		queue_redraw()

@export var color_relleno := Color("#ff3030"):
	set(nuevo_color):
		color_relleno = nuevo_color
		queue_redraw()

@export_range(0, 100, 1) var valor: int = 100:
	set(nuevo_valor):
		valor = clampi(nuevo_valor, 0, 100)
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return marco.get_size() if marco != null else TAMANO_BASE


func _draw() -> void:
	if marco == null:
		return

	if valor > 0 and area_relleno.has_area():
		var proporcion := float(valor) / 100.0
		var ancho := maxi(1, floori(proporcion * area_relleno.size.x))
		var relleno := Rect2(
			Vector2(area_relleno.position),
			Vector2(ancho, area_relleno.size.y)
		)
		draw_rect(relleno, color_relleno)

	draw_texture(marco, Vector2.ZERO)
