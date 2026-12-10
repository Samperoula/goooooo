class_name ZonaCombateVisible
extends Node2D

var _puntos: PackedVector2Array
var _color: Color
var _restante := 0.0
var _duracion := 0.0


func mostrar(zona: AtaqueCombate, direccion: Vector2, color: Color, tiempo: float) -> void:
	_puntos = zona.contorno()
	global_rotation = direccion.angle()
	_color = color
	_duracion = maxf(tiempo, 0.01)
	_restante = _duracion
	queue_redraw()


func limpiar() -> void:
	_restante = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _restante > 0.0:
		_restante = maxf(_restante - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	if _restante <= 0.0:
		return
	var borde := _color
	borde.a *= lerpf(0.55, 1.0, _restante / _duracion)
	draw_colored_polygon(_puntos, Color(borde, borde.a * 0.23))
	var linea := _puntos.duplicate()
	linea.append(_puntos[0])
	draw_polyline(linea, borde, 1.0)
