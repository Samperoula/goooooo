extends Control

enum Modo { APAGADO, JUEGO, DIALOGO, CINEMATICA, FINAL }

const PRUEBA := preload("res://scenes/levels/prueba_sistemas.tscn")
const TALLER := preload("res://scenes/levels/cuarto_nivel1.tscn")

@export var usar_nivel_de_prueba := true

@onready var pantalla: SubViewportContainer = $MarginContainer2/screen_container
@onready var viewport_rpg: SubViewport = pantalla.get_node("RPGViewport")
@onready var hud: CanvasLayer = viewport_rpg.get_node("Hud")
@onready var dialogo: VistaDialogo = viewport_rpg.get_node("DialogoUI")
@onready var director: DirectorTaller = viewport_rpg.get_node("DirectorTaller")

var modo: Modo = Modo.APAGADO
var mundo: Node2D
var actor: CharacterBody2D
var _nivel: StringName
var _oferta_pendiente: WeakRef
var _pausa_propia := false
var _pausa_previa := false


func _ready() -> void:
	var escena := PRUEBA if usar_nivel_de_prueba else TALLER
	mundo = escena.instantiate() as Node2D
	mundo.process_mode = Node.PROCESS_MODE_DISABLED
	viewport_rpg.add_child(mundo)
	actor = mundo.get_node("cantuña")
	_nivel = mundo.name
	EstadoJugador.fijar_checkpoint(_nivel, actor.global_position)
	EstadoJugador.reaparicion_solicitada.connect(_reaparecer)
	EstadoJugador.condenacion.connect(_al_condenar)
	EstadoJugador.progreso_cambiado.connect(_al_cambiar_progreso)
	Dialogos.solicitado.connect(_abrir_dialogo)
	Dialogos.cinematica_solicitada.connect(_comenzar_cinematica)
	dialogo.terminado.connect(_dialogo_terminado)
	director.dialogo_solicitado.connect(_dialogo_de_cinematica)
	director.terminado.connect(_cinematica_terminada)
	_aplicar_modo(Modo.APAGADO)


func _exit_tree() -> void:
	_pausar_mundo(false)


func _input(evento: InputEvent) -> void:
	if dialogo.activo and dialogo.manejar(evento):
		get_viewport().set_input_as_handled()


func _on_tv_button_pressed() -> void:
	if modo == Modo.APAGADO:
		_aplicar_modo(Modo.JUEGO if EstadoJugador.partida_activa() else Modo.FINAL)
		return
	_oferta_pendiente = null
	dialogo.cerrar()
	director.cancelar()
	_aplicar_modo(Modo.APAGADO)


func _aplicar_modo(nuevo: Modo) -> void:
	modo = nuevo
	pantalla.visible = modo != Modo.APAGADO
	if modo == Modo.APAGADO or modo == Modo.FINAL:
		mundo.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		mundo.process_mode = Node.PROCESS_MODE_PAUSABLE
	actor.habilitar_controles(modo == Modo.JUEGO)
	if modo != Modo.DIALOGO and modo != Modo.CINEMATICA:
		_pausar_mundo(false)
	hud.visible = modo != Modo.CINEMATICA


func _pausar_mundo(pausar: bool) -> void:
	if pausar and not _pausa_propia:
		_pausa_previa = get_tree().paused
		_pausa_propia = true
		get_tree().paused = true
	elif not pausar and _pausa_propia:
		_pausa_propia = false
		get_tree().paused = _pausa_previa


func _abrir_dialogo(id: StringName, fuente: Node) -> void:
	if not EstadoJugador.partida_activa():
		return
	var oferta := id == &"oferta_combate"
	if oferta:
		if not is_instance_valid(fuente) or not fuente.puede_ofrecer():
			return
		if modo == Modo.DIALOGO:
			_oferta_pendiente = weakref(fuente)
			return
	if modo != Modo.JUEGO:
		return
	var datos := Dialogos.obtener(id)
	if datos.is_empty():
		return
	if oferta:
		fuente.oferta_usada = true
	_aplicar_modo(Modo.DIALOGO)
	_pausar_mundo(datos.get("pausa_mundo", false))
	dialogo.abrir(datos, fuente)


func _dialogo_terminado() -> void:
	if modo == Modo.CINEMATICA:
		director.continuar()
	elif modo == Modo.DIALOGO:
		_aplicar_modo(Modo.JUEGO)
		if _oferta_pendiente != null:
			var fuente := _oferta_pendiente.get_ref() as Node
			_oferta_pendiente = null
			_abrir_dialogo(&"oferta_combate", fuente)


func _comenzar_cinematica(id: StringName) -> void:
	if modo != Modo.JUEGO or id != &"aparicion_diablo":
		return
	EstadoJugador.avanzar_hito(EstadoJugador.Hito.RECONSTRUIR_PLANOS, EstadoJugador.Hito.FIRMAR_PACTO)
	if EstadoJugador.hito != EstadoJugador.Hito.FIRMAR_PACTO:
		return
	_aplicar_modo(Modo.CINEMATICA)
	_pausar_mundo(true)
	director.comenzar()


func _dialogo_de_cinematica(id: StringName) -> void:
	var datos := Dialogos.obtener(id)
	if datos.is_empty():
		director.continuar()
	else:
		dialogo.abrir(datos)


func _cinematica_terminada() -> void:
	if modo == Modo.CINEMATICA:
		_aplicar_modo(Modo.JUEGO)


func _reaparecer(nivel: StringName, posicion: Vector2) -> void:
	if nivel == _nivel:
		actor.reaparecer.call_deferred(posicion)


func _al_cambiar_progreso() -> void:
	if EstadoJugador.hito == EstadoJugador.Hito.AMANECER:
		_al_condenar(&"")


func _al_condenar(_motivo: StringName) -> void:
	dialogo.cerrar()
	director.cancelar()
	_oferta_pendiente = null
	if modo != Modo.APAGADO:
		_aplicar_modo(Modo.FINAL)
