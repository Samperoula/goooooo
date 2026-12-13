extends "res://scripts/nivel.gd"
## Los encuentros se colocan sobre las zonas transitables en la escena.

func iniciar() -> void:
	for patrulla in get_children():
		if patrulla.is_in_group("cargadores"):
			patrulla.detectado.connect(_combatir.bind(patrulla.enemigo, patrulla.name))
	var vigia := $VigiaCantera
	if Juego.clave_enemigo(vigia.name) in Estado.enemigos_derrotados:
		vigia.queue_free()
	else:
		vigia.detectado.connect(_al_ver_el_vigia)
	$Obrero/Hablar.interactuado.connect(_on_obrero)
	$OfertaDiablo.body_entered.connect(_al_entrar_oferta)
	$EntradaArena.body_entered.connect(_al_entrar_arena)
	if Estado.flag("obrero_ayudado") or Estado.flag("obrero_diablo"):
		_liberar_obrero_visual()
	if Estado.flag("piedra_marcada"):
		$Capataz.queue_free()
		$Piedras.queue_free()
	if not Estado.flag("cantera_intro"):
		Estado.poner_flag("cantera_intro")
		_entrada()


func _combatir(enemigo: String, nodo: StringName) -> void:
	Juego.iniciar_batalla(enemigo, Juego.clave_enemigo(nodo), jugador.global_position, Datos.SOSPECHA_POR_PATRULLA)


func _al_ver_el_vigia(vigia: Node2D) -> void:
	_combatir("alma", vigia.name)


func _al_entrar_oferta(cuerpo: Node2D) -> void:
	if cuerpo == jugador and Juego.jugador_puede_moverse() and not Estado.flag("oferta1_resuelta"):
		_oferta_diablo()


func _al_entrar_arena(cuerpo: Node2D) -> void:
	if cuerpo == jugador and Juego.jugador_puede_moverse() and not Estado.flag("piedra_marcada"):
		_arena_capataz()


func _entrada() -> void:
	Juego.en_cinematica = true
	await get_tree().create_timer(0.5, false).timeout
	await Juego.decir([
		["", "Medianoche. La cantera bajo los cimientos de San Francisco."],
		["Cantuña", "Supaykuna… (demonios) cargando rumikuna. Que no me vean."],
		["", "Cuidado: aquí abajo hay muchos demonios y almas que vagan. Esquívalos."],
	])
	Juego.en_cinematica = false


func _on_obrero(_id: String) -> void:
	if Estado.flag("obrero_resuelto"):
		if Estado.flag("obrero_ayudado"):
			await Juego.decir([["Obrero", "Recuerda: el de la capa negra le teme a su propia palabra."]])
		return
	await Juego.decir([["Obrero", "¡Yanapaway, wawki! (¡Ayúdame, hermano!) Una piedra me aplastó la pierna…"]])
	var r := await Juego.preguntar("Cantuña", "¿Qué hago?", ["Ayudarlo", "Ignorarlo", "Pedirle al diablo (−10 Alma)"])
	match r:
		0:
			await Juego.decir([
				["", "Empujas la piedra con todas tus fuerzas. El obrero queda libre."],
				["Obrero", "Yupaychani, wawki. (Gracias, hermano.) Escucha: el de la capa negra le teme a su propia palabra."],
				["", "Pista guardada en el Contrato."],
			])
			Estado.poner_flag("obrero_ayudado")
			Estado.clausulas.append(Datos.PISTA_OBRERO)
		1:
			await Juego.decir([["Cantuña", "Lo siento. No tengo tiempo."]])
		2:
			Estado.alma -= 10
			Estado.poner_flag("obrero_diablo")
			await Juego.decir([
				["Diablo", "Un favor pequeño… pero favor al fin."],
				["", "La piedra se levanta sola. El obrero huye sin mirarte. (−10 Alma)"],
			])
			if Juego.revisar_final():
				return
	Estado.poner_flag("obrero_resuelto")
	if r != 1:
		_liberar_obrero_visual()


func _liberar_obrero_visual() -> void:
	if $Obrero.has_node("PiedraEncima"):
		$Obrero/PiedraEncima.queue_free()


func _oferta_diablo() -> void:
	Juego.en_cinematica = true
	await Juego.decir([
		["Diablo", "Cantuña… más adelante te espera mi Capataz."],
		["Diablo", "Es grande. Es cruel. Y no le gustan los ladrones."],
	])
	var r := await Juego.preguntar("Diablo", "Puedo ordenarle que se aparte. ¿Quieres?", ["Rechazar", "Aceptar (−30 Alma, +20 Sospecha)"])
	Estado.poner_flag("oferta1_resuelta")
	if r == 1:
		Estado.alma -= 30
		Estado.sospecha += 20
		Estado.poner_flag("capataz_saltado")
		await Juego.decir([["Diablo", "Hecho. Aunque me pregunto… ¿para qué quieres pasar tan rápido?"]])
		if Juego.revisar_final():
			return
	else:
		await Juego.decir([["Cantuña", "Me las arreglaré solo."]])
	Juego.en_cinematica = false


func _arena_capataz() -> void:
	guardar_checkpoint($AntesArena.global_position)
	if not Estado.flag("capataz_saltado"):
		Juego.iniciar_batalla("capataz", Juego.clave_enemigo($Capataz.name), jugador.global_position)
		return

	Juego.en_cinematica = true
	await Juego.decir([
		["Capataz", "Grrr… El amo dice que te deje pasar."],
		["", "El Capataz afloja la cuerda y Cantuña recoge la piedra marcada."],
	])
	Sonido.tocar("piedra")
	Estado.poner_flag("piedra_marcada")
	$Piedras.queue_free()
	var t := create_tween()
	t.tween_property($Capataz, "modulate:a", 0.0, 0.65)
	t.tween_callback($Capataz.queue_free)
	Juego.en_cinematica = false
