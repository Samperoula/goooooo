class_name CombateCantuna
extends Node2D

enum Resultado { PARRY, BLOQUEO, IMPACTO }

const COMBO := [10, 10, 14]
const VENTANA_PARRY := 0.15
const VENTANA_GUARDIA := 0.50
const PULSACION_LARGA := 0.45

@onready var actor: CharacterBody2D = get_parent()
@onready var zona_visible: ZonaCombateVisible = $ZonaVisible

var entradas_habilitadas := true
var _bloquear_defensa_hasta_soltar := false
var empuje := Vector2.ZERO
var edad_guardia := INF
var enfriamiento := 0.0
var contraataque := 0.0
var fase_ataque := 0.0
var ventana_combo := 0.0
var golpe_pendiente := false
var siguiente_golpe := false
var indice := 0
var direccion_ataque := Vector2.DOWN
var edad_habilidad := -1.0
var habilidad_disparada := false
var oracion := AtaqueCombate.new()
var herramienta := AtaqueCombate.new()


func _ready() -> void:
	oracion.alcance = 26.0
	oracion.angulo = 105.0
	herramienta.forma = AtaqueCombate.Forma.ANILLO
	herramienta.alcance = 48.0


func _physics_process(delta: float) -> void:
	if not EstadoJugador.partida_activa():
		return
	edad_guardia += delta
	enfriamiento = maxf(0.0, enfriamiento - delta)
	contraataque = maxf(0.0, contraataque - delta)
	ventana_combo = maxf(0.0, ventana_combo - delta)
	empuje = empuje.move_toward(Vector2.ZERO, 550.0 * delta)
	if entradas_habilitadas:
		_leer_entrada(delta)
	_actualizar_ataque(delta)
	queue_redraw()


func _leer_entrada(delta: float) -> void:
	if not Input.is_action_pressed("defend"):
		_bloquear_defensa_hasta_soltar = false
	if (
		not _bloquear_defensa_hasta_soltar
		and Input.is_action_just_pressed("defend")
		and enfriamiento <= 0.0
		and edad_guardia > VENTANA_GUARDIA
	):
		edad_guardia = 0.0
		fase_ataque = 0.0
		golpe_pendiente = false
		siguiente_golpe = false

	if Input.is_action_just_pressed("attack") and edad_guardia > VENTANA_GUARDIA:
		if fase_ataque > 0.0:
			siguiente_golpe = true
		else:
			_comenzar_ataque()

	if Input.is_action_just_pressed("ability"):
		edad_habilidad = 0.0
		habilidad_disparada = false
	if edad_habilidad >= 0.0 and not habilidad_disparada:
		if Input.is_action_pressed("ability"):
			edad_habilidad += delta
			if edad_habilidad >= PULSACION_LARGA:
				habilidad_disparada = true
				_usar_herramienta(true)
		elif Input.is_action_just_released("ability"):
			_usar_herramienta(false)
	if not Input.is_action_pressed("ability"):
		edad_habilidad = -1.0


func _comenzar_ataque() -> void:
	if ventana_combo <= 0.0:
		indice = 0
	direccion_ataque = actor.facing_direction
	fase_ataque = 0.30
	golpe_pendiente = true
	siguiente_golpe = false


func _actualizar_ataque(delta: float) -> void:
	if fase_ataque <= 0.0:
		return
	fase_ataque = maxf(0.0, fase_ataque - delta)
	if golpe_pendiente and fase_ataque <= 0.20:
		golpe_pendiente = false
		_golpear()
	if fase_ataque <= 0.0:
		indice = (indice + 1) % COMBO.size()
		ventana_combo = 0.35
		if siguiente_golpe and entradas_habilitadas:
			_comenzar_ataque()


func _golpear() -> void:
	zona_visible.mostrar(oracion, direccion_ataque, Color("#eee4ac"), 0.14)
	var objetivos := ImpactosCombate.buscar(
		actor, oracion, global_position, direccion_ataque, ImpactosCombate.HURTBOX_ENEMIGOS
	)
	var cantidad: int = COMBO[indice]
	if not objetivos.is_empty() and contraataque > 0.0:
		cantidad *= 2
		contraataque = 0.0
	for objetivo in objetivos:
		objetivo.get_parent().recibir_oracion(cantidad)


func _usar_herramienta(es_agua: bool) -> void:
	var disponible := EstadoJugador.gastar_agua_bendita() if es_agua else EstadoJugador.gastar_aceite()
	if not disponible:
		EstadoJugador.mostrar_aviso("Herramienta sin cargas.")
		return
	var color := Color("#73c9ff") if es_agua else Color("#ffd66e")
	zona_visible.mostrar(herramienta, Vector2.RIGHT, color, 0.20)
	for objetivo in ImpactosCombate.buscar(
		actor, herramienta, global_position, Vector2.RIGHT, ImpactosCombate.HURTBOX_ENEMIGOS
	):
		objetivo.get_parent().recibir_herramienta(es_agua)


func recibir_golpe(ataque: AtaqueCombate, origen: Vector2) -> Resultado:
	var hacia_atacante := (origen - global_position).normalized()
	var al_frente: bool = actor.facing_direction.dot(hacia_atacante) >= 0.25
	var guardia_valida := ataque.defendible and (not ataque.exige_frente or al_frente)
	if guardia_valida and edad_guardia <= VENTANA_PARRY:
		edad_guardia = INF
		contraataque = 1.2
		EstadoJugador.mostrar_aviso("Parry")
		return Resultado.PARRY
	if guardia_valida and edad_guardia <= VENTANA_GUARDIA:
		edad_guardia = INF
		enfriamiento = 0.9
		empuje = -hacia_atacante * 115.0
		EstadoJugador.mostrar_aviso("Bloqueo")
		return Resultado.BLOQUEO

	match ataque.efecto:
		AtaqueCombate.Efecto.VIDA:
			EstadoJugador.recibir_dano(ataque.cantidad)
		AtaqueCombate.Efecto.ALMA:
			EstadoJugador.gastar_alma(ataque.cantidad)
		AtaqueCombate.Efecto.SOSPECHA:
			EstadoJugador.aumentar_sospecha(ataque.cantidad)
	return Resultado.IMPACTO


func multiplicador_movimiento() -> float:
	if edad_guardia <= VENTANA_GUARDIA:
		return 0.45
	return 0.74 if fase_ataque > 0.0 else 1.0


func habilitar_entrada(habilitada: bool) -> void:
	entradas_habilitadas = habilitada
	if habilitada:
		_bloquear_defensa_hasta_soltar = Input.is_action_pressed("defend")
	else:
		edad_habilidad = -1.0
		siguiente_golpe = false


func restablecer() -> void:
	edad_guardia = INF
	enfriamiento = 0.0
	contraataque = 0.0
	fase_ataque = 0.0
	ventana_combo = 0.0
	golpe_pendiente = false
	siguiente_golpe = false
	direccion_ataque = Vector2.DOWN
	indice = 0
	edad_habilidad = -1.0
	empuje = Vector2.ZERO
	zona_visible.limpiar()
	queue_redraw()


func _draw() -> void:
	if edad_guardia <= VENTANA_GUARDIA:
		var color := Color("#ffe08b") if edad_guardia <= VENTANA_PARRY else Color("#80b9e8")
		var angulo: float = actor.facing_direction.angle()
		draw_arc(Vector2.ZERO, 10.0, angulo - 0.95, angulo + 0.95, 10, color, 2.0)
