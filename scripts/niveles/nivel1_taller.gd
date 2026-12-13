extends "res://scripts/nivel.gd"
## Nivel 1 · El taller (9 p. m.) · sin peligro.
## Orden: despertar → hablar con el fraile (carta) → mesa (puzzle de planos)
## → aparece el hombre elegante → firmar el pacto → salir por la puerta.

const Puzzle := preload("res://escenas/ui/puzzle_planos.tscn")
const DialogoDatos := preload("res://scripts/objetos/dialogo_datos.gd")

@onready var fraile: Node2D = $Fraile
@onready var hombre: Node2D = $HombreElegante
@onready var oscuridad: CanvasModulate = $Oscuridad


func iniciar() -> void:
	hombre.hide()
	$Mesa.interactuado.connect(_on_mesa)
	$Salida.interactuado.connect(_on_salida)
	$Fraile/Hablar.activo = false
	$Carta.visible = Estado.flag("carta")
	$Carta.activo = $Carta.visible
	if Estado.flag("carta") or Estado.flag("pacto_firmado"):
		fraile.queue_free()
		jugador.position = $AlLevantarse.position
		if Estado.flag("pacto_firmado"):
			oscuridad.color = Color(0.55, 0.5, 0.6)
		return
	_despertar()


func _despertar() -> void:
	Juego.en_cinematica = true
	jugador.hide()
	jugador.set_physics_process(false)
	await $Despertar.reproducir()
	jugador.position = $AlLevantarse.position
	jugador.set_physics_process(true)
	jugador.show()
	jugador.update_facing_direction(Vector2.RIGHT)
	await $Puerta.abrir()
	fraile.show()
	await _caminar_fraile($Recibidor.position, $LugarDelFraile.position)
	await $Puerta.cerrar()

	await Juego.decir([
		["Cantuña", "Achachay… (¡qué frío!) Me quedé dormido. Todavía tengo que arreglar los planos."],
		["", "Muévete con flechas o WASD. Interactúa con E, Enter, Espacio o Z."],
		["Fraile", "¡Cantuña! Traigo un mensaje del convento."],
	])
	var entrada := DialogoDatos.variante($Fraile/Hablar.dialogo_archivo)
	await Juego.decir(entrada.get("lineas", []))
	Estado.poner_flag("carta")
	$Carta.show()
	$Carta.activo = true

	await $Puerta.abrir()
	await _caminar_fraile($Recibidor.position, $Umbral.position)
	fraile.queue_free()
	await $Puerta.cerrar()
	Juego.en_cinematica = false


func _caminar_fraile(paso: Vector2, destino: Vector2) -> void:
	var animacion: AnimatedSprite2D = $Fraile/Animacion
	animacion.play(&"caminar")
	var caminar := create_tween()
	caminar.tween_property(fraile, "position", paso, 0.36)
	caminar.tween_property(fraile, "position", destino, 0.42)
	await caminar.finished
	animacion.play(&"idle")


func _on_salida(_id: String) -> void:
	if not Estado.flag("pacto_firmado"):
		await Juego.decir([["Cantuña", "No puedo irme todavía. Tengo que terminar esos planos."]])
		return
	Juego.en_cinematica = true
	await $Puerta.abrir()
	jugador.set_physics_process(false)
	jugador.update_facing_direction(Vector2.UP)
	jugador.update_animation(Vector2.UP)
	var salir := create_tween()
	salir.tween_property(jugador, "position", $Recibidor.position, 0.25)
	salir.tween_property(jugador, "position", $Umbral.position, 0.27)
	await salir.finished
	jugador.hide()
	await $Puerta.cerrar()
	await Juego.cambiar_escena(Datos.NIVEL_2)


func _on_mesa(_id: String) -> void:
	if Estado.flag("pacto_firmado"):
		await Juego.decir([["Cantuña", "Toda piedra… ¿y si falta una?"]])
		return
	if not Estado.flag("carta"):
		await Juego.decir([["Cantuña", "Los planos del atrio… están hechos pedazos. El fraile aún espera junto a la puerta."]])
		return
	Juego.en_cinematica = true
	var puzzle := Puzzle.instantiate()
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
