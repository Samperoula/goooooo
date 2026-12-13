extends Node2D
## Presentación del enemigo durante los turnos.

@export var cargador: SpriteFrames
@export var latigo: SpriteFrames
@export var capataz: SpriteFrames
@export var alma: SpriteFrames
@export var lucifer: SpriteFrames

@onready var animacion: AnimatedSprite2D = $Animacion
@onready var rocas: Node2D = $Rocas

var piedras := 0:
	set(valor):
		piedras = valor
		if is_node_ready():
			_actualizar_piedras()


func preparar(tipo: String, id: String) -> void:
	var apariencias := {"normal": cargador, "capataz": capataz, "alma": alma, "lucifer": lucifer}
	animacion.sprite_frames = latigo if id == "latigo" else apariencias[tipo]
	var escala := 8.0 if tipo in ["capataz", "lucifer"] else 6.0
	animacion.scale = Vector2.ONE * escala
	var textura := animacion.sprite_frames.get_frame_texture(&"idle", 0)
	animacion.position.y = -roundf(textura.get_height() * escala / 2.0)
	animacion.play(&"idle")
	rocas.visible = tipo == "capataz"
	if tipo == "alma":
		var flotar := create_tween().set_loops()
		var altura := animacion.position.y
		flotar.tween_property(animacion, "position:y", altura - 8.0, 0.8).set_trans(Tween.TRANS_SINE)
		flotar.tween_property(animacion, "position:y", altura, 0.8).set_trans(Tween.TRANS_SINE)


func golpe() -> void:
	animacion.position.x = 6.0
	animacion.self_modulate = Color(1.45, 1.10, 1.10)
	var t := create_tween().set_parallel()
	t.tween_property(animacion, "position:x", 0.0, 0.17)
	t.tween_property(animacion, "self_modulate", Color.WHITE, 0.25)


func _actualizar_piedras() -> void:
	for i in rocas.get_child_count():
		var soporte := rocas.get_child(i)
		soporte.get_node("Cuerda").visible = i < piedras
		soporte.get_node("Colgante").visible = i < piedras
		soporte.get_node("Caida").visible = i >= piedras
