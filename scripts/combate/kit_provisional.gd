extends Interactable

func can_interact(actor: Node) -> bool:
	return super.can_interact(actor) and EstadoJugador.partida_activa() and EstadoJugador.hito == EstadoJugador.Hito.RECOGER_HERRAMIENTAS


func interact(actor: Node) -> void:
	if not can_interact(actor):
		return
	EstadoJugador.recoger_herramienta(EstadoJugador.Herramienta.FAROL)
	EstadoJugador.recoger_herramienta(EstadoJugador.Herramienta.AGUA_BENDITA)
	EstadoJugador.recoger_herramienta(EstadoJugador.Herramienta.ROSARIO)
	set_enabled(false)
	hide()
