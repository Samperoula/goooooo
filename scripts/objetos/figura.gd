@tool
extends Node2D
## Personaje provisional dibujado con formas (hasta que Arte haga los sprites).
## El origen está en los pies.

@export var color_cuerpo := Color(0.45, 0.35, 0.25):
	set(v):
		color_cuerpo = v
		queue_redraw()
@export var color_ojos := Color(0, 0, 0, 0):
	set(v):
		color_ojos = v
		queue_redraw()
@export var alto := 18.0:
	set(v):
		alto = v
		queue_redraw()
@export var ancho := 10.0:
	set(v):
		ancho = v
		queue_redraw()
@export var flotar := false
@export var textura: Texture2D:  ## Si tiene sprite, se dibuja en lugar de las formas
	set(v):
		textura = v
		queue_redraw()


func _process(_delta: float) -> void:
	if flotar and not Engine.is_editor_hint():
		position.y += sin(Time.get_ticks_msec() / 300.0) * 0.08


func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	if textura:
		var t := textura.get_size()
		draw_rect(Rect2(-t.x / 2.0 + 2, -1, t.x - 4, 2), Color(0, 0, 0, 0.35))
		draw_texture(textura, Vector2(-t.x / 2.0, -t.y + 1))
		return
	# sombra
	draw_rect(Rect2(-ancho / 2.0, -1, ancho, 2), Color(0, 0, 0, 0.35))
	# cuerpo (túnica)
	var pts := PackedVector2Array([
		Vector2(-ancho / 2.0, 0), Vector2(ancho / 2.0, 0),
		Vector2(ancho / 3.0, -alto * 0.7), Vector2(-ancho / 3.0, -alto * 0.7)])
	draw_colored_polygon(pts, color_cuerpo)
	# cabeza
	draw_circle(Vector2(0, -alto * 0.82), ancho * 0.32, color_cuerpo.lightened(0.15))
	if color_ojos.a > 0:
		draw_rect(Rect2(-2.5, -alto * 0.86, 1.5, 1.5), color_ojos)
		draw_rect(Rect2(1, -alto * 0.86, 1.5, 1.5), color_ojos)
