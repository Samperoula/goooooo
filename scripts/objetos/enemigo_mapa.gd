@tool
extends Area2D
## Patrulla de la cantera. El nivel decide qué sucede al detectar a Cantuña.

signal detectado

@export var recorrido := Vector2(64, 0):
	set(v):
		recorrido = v
		queue_redraw()
@export var velocidad := 30.0
@export var textura: Texture2D = preload("res://resources/derivados/cargador.png")
@export var color := Color(0.55, 0.12, 0.1):
	set(v):
		color = v
		queue_redraw()

var _inicio := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 1
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # que se vean en la oscuridad
	material = m
	var forma := RectangleShape2D.new()
	forma.size = Vector2(12, 12)
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = Vector2(0, -6)
	add_child(col)
	_inicio = position
	body_entered.connect(_al_tocar)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not Juego.jugador_puede_moverse():
		return
	var largo := recorrido.length()
	if largo == 0:
		return
	var vel := velocidad * (1.4 if Estado.nivel_alma() == 2 else 1.0)  # alma baja = más rápidos
	_t += delta * vel / largo
	position = _inicio + recorrido * pingpong(_t, 1.0)
	scale.x = 1 if fmod(_t, 2.0) < 1.0 else -1


func _al_tocar(cuerpo: Node) -> void:
	if cuerpo.is_in_group("jugador"):
		detectado.emit()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_line(Vector2.ZERO, recorrido, Color(1, 0.2, 0.2, 0.6), 1.0)
	if textura:
		draw_rect(Rect2(-6, -1, 12, 2), Color(0, 0, 0, 0.35))
		draw_texture(textura, Vector2(-8, -16))
		return
	# Cuerpo provisional: demonio encorvado con piedra en la espalda
	draw_rect(Rect2(-6, -1, 12, 2), Color(0, 0, 0, 0.35))
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(5, -10), Vector2(-4, -12)]), color)
	draw_rect(Rect2(-6, -18, 9, 7), Color(0.45, 0.42, 0.38))  # piedra
	draw_rect(Rect2(2, -9, 2, 2), Color(1, 0.8, 0.1))  # ojo
	draw_line(Vector2(4, -11), Vector2(7, -14), color.lightened(0.3), 1.0)  # cuerno
