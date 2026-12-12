extends "res://scripts/nivel.gd"
## Nivel 4 · El atrio, en la superficie (amanecer).
## Parte A: el diablo busca entre las columnas con su mirada roja (si te ve: −40 Vida).
##          Hay que acercarse al hueco sin ser visto y sacar la piedra falsa.
##          Oferta 3: "Dime dónde está la piedra" (aceptar = Condenación).
## Parte B: seis turnos de conversación con Lucifer hasta el amanecer.
##
## MAPA: '#' pared · 'o' columna · P inicio · L altar · H hueco · D diablo (inicio de ruta)

const Turnos := preload("res://scripts/objetos/turnos_dialogo.gd")

const MAPA := [
	"########################################",
	"########################################",
	"########################################",
	"#x....................................x#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#.............D........................#",
	"#......................................#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#..................H...................#",
	"#......................................#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#......................................#",
	"#......................................#",
	"#..o...o...o...o...o...o...o...o...o...#",
	"#......................................#",
	"#...............v.L.P.v................#",
	"########################################",
]

const RUTA_DIABLO := [Vector2(0, 0), Vector2(10, 0), Vector2(10, 7), Vector2(0, 7)]
const DANO_MIRADA := 40

var diablo: Node2D
var hueco: Node2D
var piedra_falsa: Sprite2D


func iniciar() -> void:
	var m := construir_mapa(PackedStringArray(MAPA), Color(0.4, 0.36, 0.33), Color(0.5, 0.46, 0.42), Color(0.62, 0.58, 0.52), {
		"arriba": preload("res://resources/arte/atrio_pared_arriba.png"),
		"frente": preload("res://resources/arte/atrio_pared.png"),
		"piso": preload("res://resources/arte/atrio_piso.png"),
		"columna": preload("res://resources/arte/columna.png"),
	})
	for p in m.get("v", []):
		decorar("vela", p)
	for p in m.get("x", []):
		decorar("cruz", p)
	if Estado.checkpoint.escena != Juego.escena_actual:
		jugador.global_position = m["P"][0]
		jugador.camara.reset_smoothing()
	if has_node("Inicio") == false:
		var ini := Marker2D.new()
		ini.name = "Inicio"
		ini.position = m["P"][0]
		add_child(ini)

	var fachada := Sprite2D.new()
	fachada.texture = preload("res://resources/arte/fachada.png")
	fachada.centered = false
	fachada.z_index = 2
	add_child(fachada)

	var altar := preload("res://scripts/objetos/altar.gd").new()
	altar.id = "altar3"
	altar.radio = 18
	altar.position = m["L"][0]
	add_child(altar)

	# Hueco con la piedra falsa
	hueco = preload("res://scripts/objetos/interactuable.gd").new()
	hueco.position = m["H"][0]
	hueco.radio = 16
	var agujero := Polygon2D.new()
	agujero.polygon = PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	agujero.color = Color(0.08, 0.06, 0.05)
	hueco.add_child(agujero)
	piedra_falsa = crear_item()
	piedra_falsa.modulate = Color(0.85, 0.56, 0.53)
	hueco.pista = "Sacar piedra"
	piedra_falsa.visible = false
	hueco.add_child(piedra_falsa)
	hueco.activo = false
	hueco.interactuado.connect(_on_hueco)
	add_child(hueco)

	# El diablo y su mirada
	diablo = preload("res://scripts/objetos/vigia.gd").new()
	diablo.estilo = "diablo"
	diablo.position = m["D"][0]
	var ruta := PackedVector2Array()
	for p in RUTA_DIABLO:
		ruta.append(p * TAM)
	diablo.puntos = ruta
	diablo.alcance = 92
	diablo.angulo = 70
	diablo.velocidad = 34
	diablo.pausa = 0.8
	diablo.color_cono = Color(1, 0.1, 0.05, 0.22)
	diablo.detectado.connect(_on_visto)
	add_child(diablo)

	if Estado.flag("piedra_falsa_colocada"):
		piedra_falsa.visible = true
		hueco.activo = true
	else:
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	diablo.congelado = true
	Sonido.tocar("campana")
	await get_tree().create_timer(0.8).timeout
	await Juego.decir([
		["", "Amanece. Suenan las campanas de San Francisco."],
		["Cantuña", "Inti ya casi sale… (el sol)"],
		["", "El atrio está terminado… salvo por un hueco en el suelo."],
		["Diablo", "FALTA UNA. ¿DÓNDE ESTÁ, CANTUÑA?"],
	])
	Sonido.tocar("trueno")
	await Juego.fade.destello(Color(0.8, 0.1, 0.05), 2)
	piedra_falsa.visible = true
	piedra_falsa.scale = Vector2(0.1, 0.1)
	var t := create_tween()
	t.tween_property(piedra_falsa, "scale", Vector2.ONE, 0.5)
	await t.finished
	await Juego.decir([
		["Diablo", "No importa. Traje otra. Cuando salga el sol, la obra estará completa."],
		["Cantuña", "Una piedra falsa… Si se queda en el hueco, el pacto se cumple."],
		["", "Escóndete entre las columnas. Acércate al hueco sin que su mirada roja te toque y saca la piedra falsa."],
	])
	Estado.poner_flag("piedra_falsa_colocada")
	hueco.activo = true
	diablo.congelado = false
	Juego.en_cinematica = false


func _on_visto(_v: Node2D) -> void:
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	await Juego.fade.destello(Color(1, 0.1, 0.05), 2)
	var r := Estado.danar(DANO_MIRADA)
	await Juego.decir([["Diablo", "¡TE VEO, CANTUÑA!"], ["", "Su mirada te quema. (−%d Vida)" % DANO_MIRADA]])
	Juego.en_cinematica = false
	if r == "revive":
		await revivir_en_mapa()
		return
	if r == "rosario":
		await Juego.decir([["", "¡El rosario se rompe y te salva!"]])
	await Juego.fade.oscurecer(0.3)
	volver_al_checkpoint()
	await Juego.fade.aclarar(0.3)


func _on_hueco(_id: String) -> void:
	if not piedra_falsa.visible:
		return
	Juego.en_cinematica = true
	diablo.congelado = true
	Sonido.tocar("piedra")
	var t := create_tween()
	t.tween_property(piedra_falsa, "position", Vector2(0, 20), 0.4)
	t.parallel().tween_property(piedra_falsa, "modulate:a", 0.0, 0.4)
	await t.finished
	piedra_falsa.visible = false
	await Juego.decir([["", "Cantuña arranca la piedra falsa del hueco y la lanza lejos."]])
	# Oferta 3: la última tentación
	await Juego.decir([["Diablo", "…Estás cansado, Cantuña. Yo también."]])
	var r := await Juego.preguntar("Diablo", "Dime dónde escondiste la piedra y te dejo en paz…",
		["Nunca", "Decirle dónde está"])
	if r == 1:
		await Juego.decir([
			["Cantuña", "Está… en las criptas. Detrás de una calavera."],
			["Diablo", "Gracias, Cantuña. Eso era todo lo que necesitaba."],
		])
		Estado.sospecha = Estado.SOSPECHA_MAX
		Juego.en_cinematica = false
		Juego.revisar_final()
		return
	await Juego.decir([
		["Cantuña", "Nunca. Shuk rumi illanmi. (Falta una piedra.) Y así se quedará."],
		["Diablo", "Entonces… basta de juegos."],
	])
	await _campanadas()


func _campanadas() -> void:
	Sonido.ambiente("lucifer")
	if not await Turnos.resolver("res://dialogos/campanadas.json"):
		return
	await Juego.decir([
		["", "El primer rayo del sol cae sobre el atrio. Aún falta una piedra."],
		["Lucifer", "El plazo se cumplió. La obra, no."],
	])
	var verdad := Estado.flag("obrero_ayudado") and Estado.flag("fraile_desenmascarado")
	Juego.ir_a_final("verdad_oculta" if verdad else "salvacion")
