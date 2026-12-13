extends "res://scripts/nivel.gd"
## Nivel 4 · El atrio, en la superficie (amanecer).
## Parte A: el Diablo patrulla la plaza con su mirada roja.
##          Hay que acercarse al hueco sin ser visto y sacar la piedra falsa.
##          Oferta 3: "Dime dónde está la piedra" (aceptar = Condenación).
## Parte B: combate por turnos durante seis campanadas.
## El mapa y sus encuentros se editan en nivel4_atrio.tscn.

const DANO_MIRADA := 40
const SOSPECHA_MIRADA := 15
const ENCUADRE_ATRIO := Vector2(0, -16)

@onready var diablo: Node2D = $Diablo
@onready var hueco: Area2D = $Hueco
@onready var piedra_falsa: Sprite2D = $Hueco/PiedraFalsa


func iniciar() -> void:
	hueco.interactuado.connect(_on_hueco)
	diablo.detectado.connect(_on_visto)
	jugador.camara.offset = ENCUADRE_ATRIO
	if Estado.flag("piedra_falsa_retirada"):
		hueco.activo = true
		hueco.pista = "Enfrentar al Diablo"
	elif Estado.flag("piedra_falsa_colocada"):
		piedra_falsa.show()
		hueco.activo = true
	else:
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	diablo.congelado = true
	jugador.camara.offset = Vector2(0, -108)
	Sonido.tocar("campana")
	await get_tree().create_timer(0.8, false).timeout
	await Juego.decir([
		["", "Amanece. Suenan las campanas de San Francisco."],
		["Cantuña", "Inti ya casi sale… (el sol)"],
		["", "El atrio está terminado… salvo por un hueco en el suelo."],
		["Diablo", "FALTA UNA. ¿DÓNDE ESTÁ, CANTUÑA?"],
	])
	var encuadre := create_tween()
	encuadre.tween_property(jugador.camara, "offset", ENCUADRE_ATRIO, 0.85)
	Sonido.tocar("trueno")
	await Juego.fade.destello(Color(0.8, 0.1, 0.05), 2)
	piedra_falsa.visible = true
	var escala := piedra_falsa.scale
	piedra_falsa.scale = escala * 0.1
	var t := create_tween()
	t.tween_property(piedra_falsa, "scale", escala, 0.5)
	await t.finished
	await Juego.decir([
		["Diablo", "No importa. Traje otra. Cuando salga el sol, la obra estará completa."],
		["Cantuña", "Una piedra falsa… Si se queda en el hueco, el pacto se cumple."],
		["", "Bordea la plaza o usa los muretes de los lados. Acércate al hueco cuando el Diablo mire en otra dirección."],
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
	Estado.sospecha += SOSPECHA_MIRADA
	await Juego.decir([
		["Diablo", "¡TE VEO, CANTUÑA!"],
		["", "Su mirada te quema. (−%d Vida, +%d Sospecha)" % [DANO_MIRADA, SOSPECHA_MIRADA]],
	])
	if Juego.revisar_final():
		return
	if r == "revive":
		await revivir_en_mapa()
		return
	if r == "rosario":
		await Juego.decir([["", "¡El rosario se rompe y te salva!"]])
	await Juego.fade.oscurecer(0.3)
	volver_al_checkpoint()
	await Juego.fade.aclarar(0.3)
	Juego.en_cinematica = false


func _on_hueco(_id: String) -> void:
	if Estado.flag("piedra_falsa_retirada"):
		_enfrentar_diablo()
		return
	if not piedra_falsa.visible:
		return
	Juego.en_cinematica = true
	diablo.congelado = true
	Sonido.tocar("piedra")
	var t := create_tween()
	t.tween_property(piedra_falsa, "position", piedra_falsa.position + Vector2(0, 20), 0.4)
	t.parallel().tween_property(piedra_falsa, "modulate:a", 0.0, 0.4)
	await t.finished
	piedra_falsa.visible = false
	Estado.poner_flag("piedra_falsa_retirada")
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
	Juego.en_cinematica = false
	_enfrentar_diablo()


func _enfrentar_diablo() -> void:
	Juego.iniciar_batalla("lucifer", Juego.clave_enemigo("Lucifer"), jugador.global_position)
