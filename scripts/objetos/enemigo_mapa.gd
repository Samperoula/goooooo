@tool
extends Area2D
## Patrulla entre el origen de la escena y el extremo marcado por Recorrido.

signal detectado

@export var recorrido := Vector2(64, 0):
	set(valor):
		recorrido = valor
		queue_redraw()
@export var velocidad := 30.0
@export var enemigo := "cargador"
@export var apariencia: SpriteFrames

@onready var animacion: AnimatedSprite2D = $Animacion
var _inicio := Vector2.ZERO
var _avance := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_inicio = position
	if Juego.clave_enemigo(name) in Estado.enemigos_derrotados:
		queue_free()
		return
	if apariencia != null:
		animacion.sprite_frames = apariencia
	animacion.orientar(recorrido)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not Juego.jugador_puede_moverse():
		return
	var largo := recorrido.length()
	if largo == 0:
		return
	var velocidad_actual := velocidad * (1.4 if Estado.nivel_alma() == 2 else 1.0)
	_avance += delta * velocidad_actual / largo
	position = _inicio + recorrido * pingpong(_avance, 1.0)
	animacion.orientar(recorrido if fmod(_avance, 2.0) < 1.0 else -recorrido)


func _al_tocar(cuerpo: Node) -> void:
	if not Engine.is_editor_hint() and cuerpo.is_in_group("jugador"):
		detectado.emit()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_line(Vector2.ZERO, recorrido, Color(1, 0.2, 0.2, 0.6), 1.0)
