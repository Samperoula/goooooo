extends CanvasLayer

@onready var vida_barra: BarraPixelHUD = %Vida
@onready var alma_barra: BarraPixelHUD = %Alma
@onready var sospecha_barra: BarraPixelHUD = %Sospecha
#@onready var vida_texto: Label = %VidaTexto
#@onready var alma_texto: Label = %AlmaTexto
#@onready var sospecha_texto: Label = %SospechaTexto
@onready var aceite_texto: Label = %AceiteTexto
@onready var agua_texto: Label = %AguaTexto
@onready var rosario_texto: Label = %RosarioTexto
@onready var objetivo: Label = %Objetivo
@onready var contrato: Label = %Contrato
#@onready var campanadas: Label = %Campanadas
@onready var aviso: Label = %Aviso
@onready var aviso_timer: Timer = $AvisoTimer


func _ready() -> void:
	EstadoJugador.estadisticas_cambiadas.connect(_actualizar_estadisticas)
	EstadoJugador.recursos_cambiados.connect(_actualizar_recursos)
	EstadoJugador.progreso_cambiado.connect(_actualizar_progreso)
	EstadoJugador.aviso_solicitado.connect(_mostrar_aviso)
	EstadoJugador.condenacion.connect(_mostrar_condenacion)
	aviso_timer.timeout.connect(aviso.hide)
	_actualizar_estadisticas()
	_actualizar_recursos()
	_actualizar_progreso()
	aviso.hide()
	if EstadoJugador.motivo_condena != &"":
		_mostrar_condenacion(EstadoJugador.motivo_condena)


func _actualizar_estadisticas() -> void:
	vida_barra.valor = EstadoJugador.vida
	alma_barra.valor = EstadoJugador.alma
	sospecha_barra.valor = EstadoJugador.sospecha
	#vida_texto.text = "Vida %d" % EstadoJugador.vida
	#alma_texto.text = "Alma %d" % EstadoJugador.alma
	#sospecha_texto.text = "Sospecha %d" % EstadoJugador.sospecha


func _actualizar_recursos() -> void:
	aceite_texto.text = "%s" % _cantidad(
		EstadoJugador.Herramienta.FAROL, EstadoJugador.aceite
	)
	agua_texto.text = "%s" % _cantidad(
		EstadoJugador.Herramienta.AGUA_BENDITA, EstadoJugador.agua_bendita
	)
	rosario_texto.text = "%s" % _cantidad(
		EstadoJugador.Herramienta.ROSARIO, EstadoJugador.rosario
	)


func _cantidad(tipo: EstadoJugador.Herramienta, cargas: int) -> String:
	return str(cargas) if EstadoJugador.tiene_herramienta(tipo) else "—"


func _actualizar_progreso() -> void:
	objetivo.text = EstadoJugador.objetivo_actual()
	contrato.text = "Contrato %d/%d" % [
		EstadoJugador.cantidad_paginas(), EstadoJugador.PAGINAS.size()
	]
	#campanadas.text = "Campanadas %d/%d" % [
	#	EstadoJugador.campanadas, EstadoJugador.TOTAL_CAMPANADAS
	#]
	#campanadas.visible = EstadoJugador.hito >= EstadoJugador.Hito.RESISTIR


func _mostrar_aviso(texto: String) -> void:
	aviso.text = texto
	aviso.visible = not texto.is_empty()
	aviso_timer.stop()
	if aviso.visible:
		aviso_timer.start()


func _mostrar_condenacion(motivo: StringName) -> void:
	aviso_timer.stop()
	objetivo.text = "Condenación"
	aviso.text = (
		"Me pagaste antes de tiempo."
		if motivo == &"sin_alma" else "El diablo encontró la piedra."
	)
	aviso.show()
