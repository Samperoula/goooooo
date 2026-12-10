extends Interactable

func can_interact(actor: Node) -> bool:
	return super.can_interact(actor) and EstadoJugador.partida_activa() and EstadoJugador.hito in [
		EstadoJugador.Hito.RECONSTRUIR_PLANOS, EstadoJugador.Hito.FIRMAR_PACTO
	]


func interact(actor: Node) -> void:
	if can_interact(actor):
		Dialogos.cinematica_solicitada.emit(&"aparicion_diablo")
