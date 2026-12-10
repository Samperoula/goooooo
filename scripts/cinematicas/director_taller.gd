class_name DirectorTaller
extends CanvasLayer

signal dialogo_solicitado(id: StringName)
signal terminado

enum Fase { INACTIVA, ENTRADA, DIALOGO, SALIDA }

@onready var plano: Control = $Plano
@onready var animacion: AnimationPlayer = $AnimationPlayer
@onready var actor: AnimatedSprite2D = $Plano/Diablo

var fase: Fase = Fase.INACTIVA
var _pista: StringName
var _clip: StringName
var _pista_lista := false
var _clip_listo := false


func _ready() -> void:
	animacion.animation_finished.connect(_al_terminar_pista)
	actor.animation_finished.connect(_al_terminar_clip)
	cancelar()


func comenzar() -> void:
	fase = Fase.ENTRADA
	plano.show()
	_reproducir(&"entrada", &"aparecer")


func continuar() -> void:
	if fase != Fase.DIALOGO:
		return
	fase = Fase.SALIDA
	_reproducir(&"salida", &"irse")


func cancelar() -> void:
	fase = Fase.INACTIVA
	animacion.stop()
	actor.stop()
	plano.hide()


func _reproducir(pista: StringName, clip: StringName) -> void:
	_pista = pista
	_clip = clip
	var cuadros := actor.sprite_frames
	var puede_esperar := (
		cuadros.has_animation(clip)
		and cuadros.get_frame_count(clip) > 0
		and not cuadros.get_animation_loop(clip)
		and cuadros.get_animation_speed(clip) > 0.0
	)
	_pista_lista = not animacion.has_animation(pista)
	_clip_listo = not puede_esperar
	if puede_esperar:
		actor.stop()
		actor.play(clip)
	else:
		push_warning("Se esperaba un clip finito con cuadros: %s" % clip)
	if not _pista_lista:
		animacion.play(pista)
		animacion.advance(0.0)
	_avanzar_si_listo()


func _al_terminar_pista(nombre: StringName) -> void:
	if nombre == _pista:
		_pista_lista = true
		_avanzar_si_listo()


func _al_terminar_clip() -> void:
	if actor.animation == _clip:
		_clip_listo = true
		_avanzar_si_listo()


func _avanzar_si_listo() -> void:
	if not _pista_lista or not _clip_listo:
		return
	if fase == Fase.ENTRADA:
		fase = Fase.DIALOGO
		if actor.sprite_frames.has_animation(&"espera"):
			actor.play(&"espera")
		dialogo_solicitado.emit(&"pacto_taller")
	elif fase == Fase.SALIDA:
		cancelar()
		terminado.emit()
