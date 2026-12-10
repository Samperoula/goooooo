class_name CargadorCombate
extends CharacterBody2D

enum Estado { ESPERA, ACERCAMIENTO, AVISO, RECUPERACION, ATURDIDO, DERROTADO }

@export var voluntad_maxima := 40
@export var velocidad := 48.0
@export var deteccion := 78.0
@export var distancia_ataque := 23.0
@export var ataques: Array[AtaqueCombate] = []
@export var permite_oferta := true
@export var invisible_hasta_farol := false

@onready var zona_visible: ZonaCombateVisible = $ZonaVisible
@onready var voluntad: Label = $Voluntad
@onready var aspecto: Polygon2D = $Aspecto

var estado: Estado = Estado.ESPERA
var salud := 0
var tiempo := 0.0
var oferta_usada := false
var direccion := Vector2.RIGHT
var objetivo: CharacterBody2D
var origen_ataque := Vector2.ZERO
var _ataque: AtaqueCombate
var _indice := 0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if ataques.is_empty():
		ataques = [AtaqueCombate.new()]
	salud = voluntad_maxima
	_actualizar_aspecto()
	aspecto.visible = not invisible_hasta_farol
	voluntad.visible = not invisible_hasta_farol


func _physics_process(delta: float) -> void:
	if not EstadoJugador.partida_activa() or estado == Estado.DERROTADO:
		return
	if not is_instance_valid(objetivo):
		objetivo = get_tree().get_first_node_in_group(&"cantuna") as CharacterBody2D
		if objetivo == null:
			return

	match estado:
		Estado.ESPERA, Estado.ACERCAMIENTO:
			_perseguir()
		Estado.AVISO:
			tiempo -= delta
			if tiempo <= 0.0:
				_impactar()
		Estado.RECUPERACION, Estado.ATURDIDO:
			tiempo -= delta
			if tiempo <= 0.0:
				estado = Estado.ESPERA
				_actualizar_aspecto()


func _perseguir() -> void:
	var distancia := global_position.distance_to(objetivo.global_position)
	if distancia > deteccion:
		estado = Estado.ESPERA
		velocity = Vector2.ZERO
		return
	if distancia <= distancia_ataque:
		_avisar()
		return
	estado = Estado.ACERCAMIENTO
	velocity = global_position.direction_to(objetivo.global_position) * velocidad
	move_and_slide()


func _avisar() -> void:
	_ataque = ataques[_indice]
	_indice = (_indice + 1) % ataques.size()
	origen_ataque = global_position
	var rumbo := origen_ataque.direction_to(objetivo.global_position)
	if not rumbo.is_zero_approx():
		direccion = rumbo
	estado = Estado.AVISO
	tiempo = _ataque.aviso
	velocity = Vector2.ZERO
	zona_visible.mostrar(_ataque, direccion, Color("#f46a55"), tiempo)
	_actualizar_aspecto()


func _impactar() -> void:
	estado = Estado.RECUPERACION
	tiempo = _ataque.recuperacion
	zona_visible.mostrar(_ataque, direccion, Color("#ffa978"), 0.12)
	_actualizar_aspecto()
	for area in ImpactosCombate.buscar(
		self, _ataque, origen_ataque, direccion, ImpactosCombate.HURTBOX_CANTUNA
	):
		var combate := area.get_node("../../Combate") as CombateCantuna
		var vida_anterior := EstadoJugador.vida
		var resultado := combate.recibir_golpe(_ataque, origen_ataque)
		if resultado == CombateCantuna.Resultado.PARRY:
			aturdir(1.4)
		if vida_anterior >= 30 and EstadoJugador.vida < 30 and puede_ofrecer():
			Dialogos.solicitar.call_deferred(&"oferta_combate", self)


func puede_ofrecer() -> bool:
	return permite_oferta and not oferta_usada and estado != Estado.DERROTADO and EstadoJugador.partida_activa()


func aceptar_ayuda() -> void:
	if estado == Estado.DERROTADO or not oferta_usada or not EstadoJugador.partida_activa():
		return
	EstadoJugador.aplicar_costo(25, 25)
	if EstadoJugador.partida_activa():
		recibir_oracion(salud)


func recibir_oracion(cantidad: int) -> void:
	if estado == Estado.DERROTADO:
		return
	salud = maxi(0, salud - cantidad)
	if salud == 0:
		estado = Estado.DERROTADO
		velocity = Vector2.ZERO
		zona_visible.limpiar()
		$Hurtbox.set_deferred("monitorable", false)
		$CollisionShape2D.set_deferred("disabled", true)
		EstadoJugador.mostrar_aviso("Cargador derrotado.")
	_actualizar_aspecto()


func recibir_herramienta(es_agua: bool) -> void:
	invisible_hasta_farol = false
	aspecto.show()
	voluntad.show()
	if es_agua:
		recibir_oracion(50)
	aturdir(1.4)


func aturdir(segundos: float) -> void:
	if estado == Estado.DERROTADO:
		return
	tiempo = maxf(tiempo, segundos) if estado == Estado.ATURDIDO else segundos
	estado = Estado.ATURDIDO
	velocity = Vector2.ZERO
	zona_visible.limpiar()
	_actualizar_aspecto()


func _actualizar_aspecto() -> void:
	voluntad.text = str(salud)
	match estado:
		Estado.AVISO:
			aspecto.color = Color("#ff7b50")
		Estado.ATURDIDO:
			aspecto.color = Color("#79bfe9")
		Estado.DERROTADO:
			aspecto.color = Color("#5d5b63")
		_:
			aspecto.color = Color("#b14753")
