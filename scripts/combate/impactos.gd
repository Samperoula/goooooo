class_name ImpactosCombate
extends RefCounted

const MUROS := 1
const HURTBOX_CANTUNA := 16
const HURTBOX_ENEMIGOS := 32


static func buscar(
	actor: Node2D, zona: AtaqueCombate, origen: Vector2, direccion: Vector2, mascara: int
) -> Array[Area2D]:
	var espacio := actor.get_world_2d().direct_space_state
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = zona.forma_fisica()
	consulta.transform = Transform2D(direccion.angle(), origen)
	consulta.collide_with_bodies = false
	consulta.collide_with_areas = true
	consulta.collision_mask = mascara

	var areas: Array[Area2D] = []
	for hallazgo in espacio.intersect_shape(consulta):
		var area := hallazgo.collider as Area2D
		if area == null or areas.has(area):
			continue
		var rayo := PhysicsRayQueryParameters2D.create(origen, area.global_position, MUROS)
		rayo.hit_from_inside = true
		if espacio.intersect_ray(rayo).is_empty():
			areas.append(area)
	return areas
