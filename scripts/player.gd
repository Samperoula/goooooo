extends CharacterBody2D

@export_range(1.0, 200.0) var velocidad: float = 42.0
@export_range(1.0, 40.0) var distancia_ataque: float = 18.0
@export_range(1, 200) var vida_maxima: int = 50
@export var lateral_mira_a_izquierda: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var ataque: AtaqueCuerpoACuerpo = $Ataque
@onready var color_base: Color = sprite.modulate
@onready var vida: int = vida_maxima

var jugador: CharacterBody2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_detenerse()


func _physics_process(delta: float) -> void:
	if not EstadoJugador.partida_activa():
		ataque.cancelar()
		_detenerse()
		return

	if ataque.esta_ocupado():
		ataque.avanzar(delta)
		_detenerse()
		return

	if not is_instance_valid(jugador):
		_detenerse()
		return

	var hacia_jugador := jugador.global_position - global_position
	if hacia_jugador.length_squared() <= distancia_ataque * distancia_ataque:
		if ataque.sin_pared_hasta(jugador.global_position):
			ataque.iniciar(_direccion_cardinal(hacia_jugador))
			_detenerse()
			return

	velocity = hacia_jugador.normalized() * velocidad
	move_and_slide()

	var movimiento_real := get_real_velocity()
	if movimiento_real.length_squared() < 1.0:
		_detenerse()
	else:
		_animar_movimiento(_direccion_cardinal(movimiento_real))


func recibir_golpe(cantidad: int) -> void:
	if cantidad <= 0 or vida == 0:
		return

	vida = maxi(vida - cantidad, 0)
	if vida == 0:
		ataque.cancelar()
		queue_free()


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.is_in_group(&"jugador"):
		jugador = body as CharacterBody2D


func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == jugador:
		jugador = null


func _direccion_cardinal(direccion: Vector2) -> Vector2:
	if absf(direccion.x) > absf(direccion.y):
		return Vector2.LEFT if direccion.x < 0.0 else Vector2.RIGHT
	return Vector2.UP if direccion.y < 0.0 else Vector2.DOWN


func _animar_movimiento(direccion: Vector2) -> void:
	sprite.modulate = color_base
	match direccion:
		Vector2.UP:
			_reproducir(&"up")
		Vector2.DOWN:
			_reproducir(&"down")
		_:
			var reflejar := (direccion == Vector2.LEFT) != lateral_mira_a_izquierda
			_reproducir(&"right", reflejar)


func _detenerse() -> void:
	velocity = Vector2.ZERO
	sprite.modulate = color_base
	if ataque.esta_preparando():
		sprite.modulate = color_base * Color(1.0, 0.55, 0.55)
	_reproducir(&"idle")


func _reproducir(nombre: StringName, reflejar: bool = false) -> void:
	sprite.flip_h = reflejar
	if sprite.animation != nombre or not sprite.is_playing():
		sprite.play(nombre)
