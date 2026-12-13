extends "res://scripts/nivel.gd"
## Nivel 3 · Las criptas (3 a. m.) · sigilo.
## Cruzar el laberinto sin ser visto y esconder la piedra marcada detrás de una calavera.
## - Almas en pena (cono de visión) → combate por turnos o diálogo para calmarlas.
## - El Escribano oye los pasos: pasar con Shift (sigilo). Si te oye, el diablo te revive (−25 Alma).
## - 3 páginas del contrato (cláusulas para la pelea final).
## - Fraile falso (decisión) y oferta 2 del diablo.
## El mapa y sus encuentros se editan en nivel3_criptas.tscn.

const FRAGMENTOS := {
	"1": ["«El pacto será cumplido…»", ""],
	"2": ["«…si y solo si TODA piedra ocupa su lugar…»", Datos.CLAUSULA_SI_Y_SOLO_SI],
	"3": ["«…al primer rayo del sol.»", Datos.CLAUSULA_PRIMER_RAYO],
}

@onready var almas: Node2D = $Almas
@onready var escribano: Node2D = $Escribano
@onready var fraile: Node2D = $FraileFalso


func iniciar() -> void:
	for pagina in $Paginas.get_children():
		if Estado.flag("pagina_" + pagina.id):
			pagina.queue_free()
		else:
			pagina.interactuado.connect(_on_pagina.bind(pagina))

	if Estado.flag("fraile_resuelto"):
		fraile.queue_free()
	else:
		$FraileFalso/Hablar.interactuado.connect(_on_fraile.bind(fraile))

	var oferta_aceptada := Estado.flag("oferta2_aceptada")
	escribano.sordo = oferta_aceptada
	escribano.atrapado.connect(_on_escribano)
	for alma in almas.get_children():
		if Juego.clave_enemigo(alma.name) in Estado.enemigos_derrotados:
			alma.queue_free()
		else:
			alma.congelado = oferta_aceptada
			alma.detectado.connect(_on_alma_detecta)

	$Nicho.interactuado.connect(_on_nicho)
	if Estado.flag("oferta2_resuelta"):
		$OfertaDiablo.queue_free()
	else:
		$OfertaDiablo.body_entered.connect(_al_entrar_oferta)

	if not Estado.flag("criptas_intro"):
		Estado.poner_flag("criptas_intro")
		_entrada()


func _al_entrar_oferta(cuerpo: Node2D) -> void:
	if cuerpo == jugador and Juego.jugador_puede_moverse():
		$OfertaDiablo.queue_free()
		_oferta_diablo()


func _entrada() -> void:
	Juego.en_cinematica = true
	await get_tree().create_timer(0.5, false).timeout
	await Juego.decir([
		["", "3 de la madrugada. Las criptas del convento."],
		["", "Se oye una pluma que escribe sin parar… y lamentos."],
		["Cantuña", "Achachay… (¡qué frío!) Aquí descansan los muertos del convento."],
		["Cantuña", "Tengo que esconder la piedra en un nicho al fondo de las criptas (abajo a la derecha). Sin que nadie me vea."],
		["", "Mantén SHIFT para caminar en sigilo. Las paredes te ocultan de los conos de luz."],
	])
	Juego.en_cinematica = false


func _on_pagina(id: String, nodo: Node) -> void:
	Sonido.tocar("pagina")
	Estado.poner_flag("pagina_" + id)
	Estado.paginas += 1
	var f: Array = FRAGMENTOS[id]
	if f[1] != "":
		Estado.agregar_clausula(f[1])
	nodo.queue_free()
	var lineas := [["", "Encuentras una página del contrato (%d/3):" % Estado.paginas], ["", f[0]]]
	if Estado.paginas == 3:
		lineas.append(["Cantuña", "«El pacto será cumplido si y solo si TODA piedra ocupa su lugar al primer rayo del sol.»"])
		lineas.append(["Cantuña", "Si falta una sola piedra cuando salga el sol… el pacto se rompe."])
	elif f[1] != "":
		lineas.append(["", "Nueva cláusula para discutir con el diablo: «%s»" % f[1]])
	await Juego.decir(lineas)


func _on_fraile(_id: String, fraile: Node2D) -> void:
	await Juego.decir([["Fraile", "Hijo… ¿qué haces aquí a estas horas? Confiésate antes del amanecer."]])
	var r := await Juego.preguntar("Cantuña", "(Su sombra no coincide con su cuerpo…)",
		["Confesarme", "Hacerle una pregunta", "Seguir mi camino"])
	match r:
		0:
			Estado.sospecha += 30
			await Juego.decir([
				["Cantuña", "Padre… escondo algo. Una piedra."],
				["Fraile", "Una piedra… Qué interesante. Ve en paz, hijo. Je, je…"],
				["", "(+30 Sospecha)"],
			])
			if Juego.revisar_final():
				return
		1:
			await Juego.decir([
				["Cantuña", "Padre, ¿qué oración rezan los franciscanos al toque del Ángelus?"],
				["Fraile", "¿El… Ángelus? Eh… la de… siempre. ¿Qué importa eso?"],
				["Cantuña", "Cualquier fraile lo sabría. ¡Tú no eres un fraile!"],
				["Fraile", "…Muy listo, Cantuña. Muy listo."],
				["", "La figura se deshace en humo negro. Tu sospecha era cierta."],
			])
			Estado.poner_flag("fraile_desenmascarado")
		2:
			await Juego.decir([["Cantuña", "No tengo tiempo, padre."]])
			return
	Estado.poner_flag("fraile_resuelto")
	var t := create_tween()
	t.tween_property(fraile, "modulate:a", 0.0, 0.6)
	t.tween_callback(fraile.queue_free)


func _on_escribano() -> void:
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	Estado.sospecha += 15
	await Juego.decir([["Escribano", "¡¿Quién anda ahí?! ¡Pasos! ¡AMO, UN INTRUSO!"], ["", "(+15 Sospecha)"]])
	Juego.en_cinematica = false
	if Juego.revisar_final():
		return
	await revivir_en_mapa()


func _on_alma_detecta(vigia: Node2D) -> void:
	Juego.iniciar_batalla("alma", Juego.clave_enemigo(vigia.name), jugador.global_position, Datos.SOSPECHA_POR_PATRULLA)


func _oferta_diablo() -> void:
	Juego.en_cinematica = true
	await Juego.decir([["Diablo", "Estas criptas son un laberinto, Cantuña. Y están llenas de almas… celosas."]])
	var r := await Juego.preguntar("Diablo", "Puedo mostrarte el camino. Nadie te verá.",
		["Rechazar", "Aceptar (−15 Alma, +25 Sospecha)"])
	Estado.poner_flag("oferta2_resuelta")
	if r == 1:
		Estado.alma -= 15
		Estado.sospecha += 25
		Estado.poner_flag("oferta2_aceptada")
		for alma in almas.get_children():
			alma.congelado = true
		escribano.sordo = true
		await Juego.decir([["Diablo", "Las almas se apartan. Aunque… ¿qué querrás esconder al fondo?"]])
		if Juego.revisar_final():
			return
	else:
		await Juego.decir([["Cantuña", "Encontraré el camino yo solo."]])
	Juego.en_cinematica = false


func _on_nicho(_id: String) -> void:
	await Juego.decir([
		["", "Un nicho con una calavera. Detrás hay un hueco del tamaño de una piedra."],
		["", "Cantuña esconde la piedra marcada detrás de la calavera."],
	])
	Estado.poner_flag("piedra_escondida")
	Sonido.tocar("susurro", 0.6)
	await Juego.decir([["", "Desde la oscuridad se oye una voz: «…¿Seguro?»"]])
	await Juego.decir([["Cantuña", "Ahora solo tengo que llegar al amanecer."]])
	Estado.checkpoint = {"escena": "", "pos": Vector2.ZERO}
	Juego.cambiar_escena(Datos.NIVEL_4)
