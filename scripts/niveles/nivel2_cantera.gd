extends "res://scripts/nivel.gd"
## Cantera con patrullas, el obrero y los turnos de conversación con el Capataz.

const Turnos := preload("res://scripts/objetos/turnos_dialogo.gd")


func iniciar() -> void:
	aplicar_tema($Paredes, preload("res://resources/derivados/cantera_borde.png"), preload("res://resources/Export/Nivel2-3/pared.png"))
	aplicar_tema($Obstaculos, preload("res://resources/derivados/cantera_borde.png"), preload("res://resources/Export/Nivel2-3/pared.png"))
	$Piso.texture = preload("res://resources/Export/Nivel2-3/suelo.png")
	$Piso.self_modulate = Color.WHITE
	for p in [Vector2(120, 150), Vector2(410, 152), Vector2(600, 150), Vector2(700, 150)]:
		decorar("calaveras", p)
	_mas_peligros()
	$Cargador1.detectado.connect(advertencia_cantera)
	$Cargador2.detectado.connect(advertencia_cantera)
	$Obrero/Hablar.interactuado.connect(_on_obrero)
	if Estado.flag("obrero_ayudado") or Estado.flag("obrero_diablo"):
		_liberar_obrero_visual()
	if not Estado.flag("oferta1_resuelta"):
		crear_zona(Rect2(560, 40, 16, 130), _oferta_diablo)
	if Estado.flag("piedra_marcada"):
		$Capataz.queue_free()
		$Piedras.queue_free()
	else:
		crear_zona(Rect2(648, 40, 12, 130), _arena_capataz)
	if not Estado.flag("cantera_intro"):
		Estado.poner_flag("cantera_intro")
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	await get_tree().create_timer(0.5).timeout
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
	var r := await Juego.preguntar("Diablo", "Puedo ordenarle que se aparte. ¿Quieres?", ["Rechazar", "Aceptar (−20 Alma, +20 Sospecha)"])
	Estado.poner_flag("oferta1_resuelta")
	if r == 1:
		Estado.alma -= 20
		Estado.sospecha += 20
		Estado.poner_flag("capataz_saltado")
		await Juego.decir([["Diablo", "Hecho. Aunque me pregunto… ¿para qué quieres pasar tan rápido?"]])
		if Juego.revisar_final():
			return
	else:
		await Juego.decir([["Cantuña", "Me las arreglaré solo."]])
	Juego.en_cinematica = false


func _arena_capataz() -> void:
	guardar_checkpoint(Vector2(614, 80))
	Juego.en_cinematica = true
	if Estado.flag("capataz_saltado"):
		await Juego.decir([["Capataz", "Grrr… El amo dice que te deje pasar."]])
	elif not await Turnos.resolver("res://dialogos/capataz.json"):
		return
	await Juego.decir([
		["", "El Capataz afloja la cuerda. La piedra marcada cae a tus pies."],
		["", "Cantuña recoge la piedra marcada."],
	])
	Sonido.tocar("piedra")
	Estado.poner_flag("piedra_marcada")
	$Piedras.queue_free()
	var t := create_tween()
	t.tween_property($Capataz, "modulate:a", 0.0, 0.65)
	t.tween_callback($Capataz.queue_free)
	Juego.en_cinematica = false


## Más demonios, almas y rocas en el camino (dificultad de la cantera).
func _mas_peligros() -> void:
	var Pared := preload("res://scripts/objetos/pared.gd")
	var arriba := preload("res://resources/derivados/cantera_borde.png")
	var frente := preload("res://resources/Export/Nivel2-3/pared.png")
	for r in [Rect2(110, 40, 16, 30), Rect2(250, 128, 20, 40), Rect2(350, 40, 16, 32), Rect2(420, 122, 24, 46), Rect2(560, 40, 14, 26)]:
		var roca := Pared.new()
		roca.position = r.position
		roca.tamano = r.size
		roca.cara_frontal = 8.0
		roca.textura_arriba = arriba
		roca.textura_frente = frente
		$Obstaculos.add_child(roca)
	var Enemigo := preload("res://scripts/objetos/enemigo_mapa.gd")
	for e in [
		["Cargador3", Vector2(84, 60), Vector2(0, 96), 42.0],
		["Cargador4", Vector2(388, 96), Vector2(0, 64), 50.0],
		["Cargador5", Vector2(560, 142), Vector2(64, 0), 55.0],
		["Cargador6", Vector2(470, 60), Vector2(60, 0), 45.0],
	]:
		var en := Enemigo.new()
		en.name = e[0]
		en.position = e[1]
		en.recorrido = e[2]
		en.velocidad = e[3]
		en.detectado.connect(advertencia_cantera)
		add_child(en)
	var Vigia := preload("res://scripts/objetos/vigia.gd")
	for a in [["alma_c1", Vector2(240, 100), [Vector2.ZERO, Vector2(56, 0)]], ["alma_c2", Vector2(612, 70), [Vector2.ZERO, Vector2(0, 80)]]]:
		var v := Vigia.new()
		v.name = a[0]
		v.position = a[1]
		v.puntos = PackedVector2Array(a[2])
		v.alcance = 52
		v.angulo = 60
		v.velocidad = 30
		v.detectado.connect(func(_v): advertencia_cantera())
		add_child(v)
