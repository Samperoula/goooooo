extends Node2D
## Base de todos los niveles del mapa. Cada nivel extiende este script.
## Requiere un hijo "Jugador" (escenas/player.tscn) y un Marker2D "Inicio".

var muestra_hud := true

@export var limites := Rect2(0, 0, 320, 180)  ## Límites de la cámara
@export var oscuro := false                    ## Enciende la luz alrededor de Cantuña
@export var ambiente := "cueva"                 ## Sonido de fondo (ver sonido.gd)

@onready var jugador: CharacterBody2D = $Jugador

func _ready() -> void:
	jugador.poner_limites_camara(limites)
	jugador.luz.enabled = oscuro
	var retorno: Variant = Juego.consumir_posicion_retorno()
	if retorno is Vector2:
		jugador.global_position = retorno
	elif Estado.checkpoint.escena == Juego.escena_actual:
		jugador.global_position = Estado.checkpoint.pos
	elif has_node("Inicio"):
		jugador.global_position = $Inicio.global_position
	jugador.camara.reset_smoothing()
	Sonido.ambiente(ambiente)
	if Estado.nivel_alma() >= 1:
		add_child(preload("res://scripts/objetos/alucinaciones.gd").new())
	iniciar()


## Sobrescribe esto en cada nivel para su lógica propia.
func iniciar() -> void:
	pass


## Marca el punto donde Cantuña revive si el diablo lo levanta.
func guardar_checkpoint(pos: Vector2) -> void:
	Estado.checkpoint = {"escena": Juego.escena_actual, "pos": pos}


## Reinicia la sala: vuelve al último punto de control (o al inicio).
func volver_al_checkpoint() -> void:
	if Estado.checkpoint.escena == Juego.escena_actual:
		jugador.global_position = Estado.checkpoint.pos
	elif has_node("Inicio"):
		jugador.global_position = $Inicio.global_position
	jugador.velocity = Vector2.ZERO
	jugador.camara.reset_smoothing()


## El diablo te revive en el mapa cuando Vida llega a 0. Devuelve true si el juego terminó.
func revivir_en_mapa() -> bool:
	Juego.en_cinematica = true
	await Juego.fade.oscurecer(0.5)
	volver_al_checkpoint()
	await Juego.decir([
		["Diablo", "Levántate, Cantuña. Tu alma no se me escapa tan fácil."],
		["", "El diablo te revive. (−25 Alma)"],
	])
	Estado.revivir()
	await Juego.fade.aclarar(0.3)
	Juego.en_cinematica = false
	return Juego.revisar_final()
