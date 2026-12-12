extends CharacterBody2D

const FACTOR_SIGILO := 0.4
const RUIDO_MINIMO := 45.0

@export var max_speed: float = 100.0
@export var acceleration: float = 1500.0
@export var friction: float = 4000.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interactor: Area2D = get_node_or_null("Interactor")
@onready var camara: Camera2D = $Camera2D
@onready var luz: PointLight2D = $Luz

var facing_direction := Vector2.DOWN


func _ready() -> void:
	add_to_group("jugador")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	sprite.play("idle")
	update_interactor()


func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if Juego.jugador_puede_moverse():
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		update_facing_direction(direction)
		var speed := max_speed * (FACTOR_SIGILO if Input.is_action_pressed("sigilo") else 1.0)
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
	update_animation(direction)


func update_facing_direction(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		facing_direction = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	else:
		facing_direction = Vector2.DOWN if direction.y > 0.0 else Vector2.UP
	update_interactor()


func update_animation(direction: Vector2) -> void:
	sprite.flip_h = direction != Vector2.ZERO and facing_direction == Vector2.LEFT
	if direction == Vector2.ZERO:
		play_if_available(&"idle")
	elif facing_direction == Vector2.UP:
		play_if_available(&"up")
	elif facing_direction == Vector2.DOWN:
		play_if_available(&"down")
	else:
		play_if_available(&"right")


func update_interactor() -> void:
	if interactor != null:
		interactor.set_facing_direction(facing_direction)


func play_if_available(animation_name: StringName) -> void:
	if sprite.sprite_frames.has_animation(animation_name):
		if sprite.animation != animation_name or not sprite.is_playing():
			sprite.play(animation_name)


func haciendo_ruido() -> bool:
	return velocity.length() > RUIDO_MINIMO


func poner_limites_camara(rect: Rect2) -> void:
	camara.limit_left = int(rect.position.x)
	camara.limit_top = int(rect.position.y)
	camara.limit_right = int(rect.end.x)
	camara.limit_bottom = int(rect.end.y)
	camara.reset_smoothing()
