class_name AtaqueCuerpoACuerpo
extends ShapeCast2D

enum Fase { LISTO, PREPARACION, RECUPERACION }

@export_range(1, 100) var dano: int = 25
@export_range(0.01, 2.0, 0.01) var preparacion: float = 0.10
@export_range(0.01, 3.0, 0.01) var recuperacion: float = 0.22
@export_range(1.0, 64.0, 1.0) var desplazamiento: float = 12.0
@export_flags_2d_physics var mascara_paredes: int = 1

@onready var atacante: CharacterBody2D = get_parent() as CharacterBody2D

var fase: Fase = Fase.LISTO
var tiempo_restante: float = 0.0
var direccion_golpe: Vector2 = Vector2.RIGHT


func _ready() -> void:
	enabled = false
	target_position = Vector2.ZERO
	collide_with_bodies = true
	collide_with_areas = false


func esta_ocupado() -> bool:
	return fase != Fase.LISTO


func esta_preparando() -> bool:
	return fase == Fase.PREPARACION


func iniciar(direccion: Vector2) -> void:
	if esta_ocupado() or direccion.is_zero_approx():
		return

	direccion_golpe = direccion.normalized()
	fase = Fase.PREPARACION
	tiempo_restante = preparacion


func avanzar(delta: float) -> void:
	if not esta_ocupado():
		return

	tiempo_restante -= delta
	if tiempo_restante > 0.0:
		return

	if fase == Fase.PREPARACION:
		fase = Fase.RECUPERACION
		tiempo_restante = recuperacion
		_aplicar_impacto()
	else:
		cancelar()


func cancelar() -> void:
	fase = Fase.LISTO
	tiempo_restante = 0.0


func sin_pared_hasta(destino: Vector2) -> bool:
	var origen := atacante.global_position
	if origen.is_equal_approx(destino):
		return true

	var consulta := PhysicsRayQueryParameters2D.create(
		origen, destino, mascara_paredes
	)
	consulta.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


func _aplicar_impacto() -> void:
	global_position = atacante.global_position + direccion_golpe * desplazamiento
	global_rotation = direccion_golpe.angle()
	force_shapecast_update()

	var golpeados: Dictionary = {}
	for indice in range(get_collision_count()):
		var objetivo := get_collider(indice) as CharacterBody2D
		if not is_instance_valid(objetivo) or objetivo == atacante:
			continue
		if objetivo.is_queued_for_deletion() or not objetivo.has_method(&"recibir_golpe"):
			continue

		var id := objetivo.get_instance_id()
		if golpeados.has(id):
			continue

		var hacia_objetivo := objetivo.global_position - atacante.global_position
		if hacia_objetivo.dot(direccion_golpe) <= 0.0:
			continue
		if not sin_pared_hasta(objetivo.global_position):
			continue

		golpeados[id] = true
		objetivo.call(&"recibir_golpe", dano)
