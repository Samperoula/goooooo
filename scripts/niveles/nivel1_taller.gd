extends "res://scripts/nivel.gd"
## Nivel 1 · El taller (9 p. m.) · sin peligro.
## Orden: despertar → hablar con el fraile (carta) → mesa (puzzle de planos)
## → aparece el hombre elegante → firmar el pacto → salir por la puerta.

const Puzzle := preload("res://scripts/ui/puzzle_planos.gd")

@onready var fraile: Node2D = $Fraile
@onready var hombre: Node2D = $HombreElegante
@onready var oscuridad: CanvasModulate = $Oscuridad


func iniciar() -> void:
	hombre.hide()
	$Mesa.interactuado.connect(_on_mesa)
	$Salida.interactuado.connect(_on_salida)
	$Fraile/Hablar.interactuado.connect(_on_fraile)
	$Carta.visible = Estado.flag("carta")
	$Carta.activo = $Carta.visible
	if Estado.flag("carta"):
		fraile.queue_free()
	if Estado.flag("pacto_firmado"):
		oscuridad.color = Color(0.55, 0.5, 0.6)
		return
	_despertar()


func _despertar() -> void:
	Juego.en_cinematica = true
	var mascara: int = jugador.collision_mask
	jugador.collision_mask = 0
	await get_tree().create_timer(0.6, false).timeout
	await Juego.decir([
		["Cantuña", "Achachay… (¡qué frío!) Me quedé dormido. Todavía tengo que arreglar los planos."],
		["", "Muévete con las FLECHAS o WASD. Interactúa con ENTER, ESPACIO, Z o E."],
		["Fraile", "¡Cantuña! Traigo un mensaje del convento."],
	])
	var levantarse := create_tween()
	jugador.set_physics_process(false)
	jugador.update_facing_direction(Vector2.RIGHT)
	jugador.update_animation(Vector2.RIGHT)
	levantarse.tween_property(jugador, "position", $AlLevantarse.position, 0.27)
	await levantarse.finished
	jugador.collision_mask = mascara
	jugador.set_physics_process(true)
	jugador.update_animation(Vector2.ZERO)
	Juego.en_cinematica = false


func _on_fraile(_id: String) -> void:
	$Fraile/Hablar.activo = false
	$Carta.show()
	$Carta.activo = true
	var t := create_tween()
	t.tween_property(fraile, "modulate:a", 0.0, 0.6)
	t.tween_callback(fraile.queue_free)


func _on_salida(_id: String) -> void:
	if Estado.flag("pacto_firmado"):
		Juego.cambiar_escena(Datos.NIVEL_2)
	else:
		await Juego.decir([["Cantuña", "No puedo irme todavía. Tengo que terminar esos planos."]])


func _on_mesa(_id: String) -> void:
	if Estado.flag("pacto_firmado"):
		await Juego.decir([["Cantuña", "Toda piedra… ¿y si falta una?"]])
		return
	if not Estado.flag("carta"):
		await Juego.decir([["Cantuña", "Los planos del atrio… están hechos pedazos. El fraile aún espera junto a la puerta."]])
		return
	Juego.en_cinematica = true
	var puzzle := Puzzle.new()
	Juego.contenedor.get_parent().add_child(puzzle)  # dentro de la pantalla, encima del nivel
	await puzzle.resuelto
	await Juego.decir([["Cantuña", "Ya están en orden… Faltan cientos de piedras. Es imposible."]])
	await _pacto()
	Juego.en_cinematica = false


func _pacto() -> void:
	# Las velas se apagan
	var t := create_tween()
	t.tween_property(oscuridad, "color", Color(0.12, 0.08, 0.12), 1.2)
	await t.finished
	jugador.luz.enabled = true
	hombre.visible = true
	hombre.modulate.a = 0.0
	var t2 := create_tween()
	t2.tween_property(hombre, "modulate:a", 1.0, 1.0)
	await t2.finished
	await Juego.decir([
		["Cantuña", "¿Pitak kanki? (¿Quién eres?)"],
		["Hombre elegante", "Imposible para ti, Cantuña. No para mí."],
		["Hombre elegante", "Mis obreros terminarán el atrio antes del primer rayo del sol."],
		["Hombre elegante", "Solo te pido una cosa a cambio… tu alma."],
	])
	while true:
		var r := await Juego.preguntar("Hombre elegante", "Firma aquí. Toda piedra estará en su lugar.", ["Firmar", "Negarme"])
		if r == 0:
			break
		await Juego.decir([
			["Cantuña", "No… tiene que haber otra forma."],
			["Hombre elegante", "¿La cárcel, entonces? Piénsalo bien."],
		])
	await Juego.fade.destello(Color(0.8, 0.1, 0.1), 2)
	await Juego.decir([
		["Hombre elegante", "TODA piedra estará en su lugar. Te lo prometo."],
		["", "El hombre desaparece. En el suelo quedan un farol, un rosario y un frasco de agua bendita."],
		["", "Obtienes: Farol (6 de aceite), Rosario (1 carga), Agua bendita (2 usos) y el Contrato."],
	])
	var t3 := create_tween()
	t3.tween_property(hombre, "modulate:a", 0.0, 0.5)
	await t3.finished
	hombre.visible = false
	Estado.tiene_herramientas = true
	Estado.clausulas.append(Datos.CLAUSULA_TODA_PIEDRA)
	Estado.poner_flag("pacto_firmado")
	var t4 := create_tween()
	t4.tween_property(oscuridad, "color", Color(0.55, 0.5, 0.6), 1.0)
	await Juego.decir([
		["Cantuña", "Ñuka shunku… (mi corazón) no deja de latir."],
		["Cantuña", "“Toda piedra”… ¿y si falta una?"],
		["Cantuña", "Si escondo una sola piedra antes del amanecer, el pacto no se cumple."],
		["Cantuña", "Tengo que bajar a la cantera, bajo los cimientos de la iglesia."],
		["", "Sal por la puerta junto al reloj."],
	])
