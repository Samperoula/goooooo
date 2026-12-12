extends Control
## Enciende el tubo y conserva el juego dentro de la pantalla de la TV.

@onready var pantalla: SubViewportContainer = $MarcoPantalla/screen_container
@onready var viewport: SubViewport = pantalla.get_node("RPGViewport")
@onready var tubo: ShaderMaterial = pantalla.material
@onready var prologo: Control = viewport.get_node("Prologo")
@onready var texto: Label = prologo.get_node("Texto")
@onready var boton: TextureButton = $tv_button
@onready var estatica: AudioStreamPlayer = $Estatica

var encendida := false
var iniciando := false


func _ready() -> void:
	Juego.registrar(viewport.get_node("Escena"), viewport.get_node("HUD"),
		viewport.get_node("Dialogo"), viewport.get_node("Fade"))
	Juego.reinicio_solicitado.connect(_on_tv_button_pressed)
	boton.pressed.connect(_on_tv_button_pressed)
	$Volumen.pressed.connect(_cambiar_volumen)
	$Formato.pressed.connect(_pantalla_completa)
	_actualizar_volumen()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pantalla_completa"):
		get_viewport().set_input_as_handled()
		_pantalla_completa()
	elif not encendida and event.is_action_pressed("aceptar"):
		get_viewport().set_input_as_handled()
		_on_tv_button_pressed()


func _on_tv_button_pressed() -> void:
	if iniciando or not Juego.jugador_puede_moverse():
		return
	iniciando = true
	boton.release_focus()
	boton.disabled = true
	Juego.en_cinematica = true
	Juego.limpiar_partida()
	encendida = true
	$LED.show()
	boton.tooltip_text = "Reiniciar partida"

	prologo.show()
	texto.modulate.a = 0.0
	tubo.set_shader_parameter("encendido", 0.0)
	tubo.set_shader_parameter("estatica", 1.0)
	Sonido.tocar("encendido")
	estatica.volume_db = -12.0
	estatica.play()

	var encendido := create_tween()
	encendido.tween_method(_apertura, 0.0, 0.27, 0.16)
	encendido.tween_method(_apertura, 0.27, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	encendido.tween_interval(1.9)
	encendido.tween_method(_ruido, 1.0, 0.035, 0.47)
	encendido.parallel().tween_property(estatica, "volume_db", -48.0, 0.47)
	await encendido.finished
	estatica.stop()

	var relato := create_tween()
	relato.tween_property(texto, "modulate:a", 1.0, 0.55)
	relato.tween_interval(4.2)
	relato.tween_property(texto, "modulate:a", 0.0, 0.85)
	relato.parallel().tween_method(_ruido, 0.035, 0.0, 0.85)
	await relato.finished
	tubo.set_shader_parameter("estatica", 0.0)
	await Juego.fade.oscurecer(0.18)
	prologo.hide()
	Juego.en_cinematica = false
	await Juego.cambiar_escena(Datos.NIVEL_1)
	iniciando = false
	boton.disabled = false
	boton.texture_normal = preload("res://resources/derivados/boton_reinicio_normal.png")
	boton.texture_pressed = preload("res://resources/derivados/boton_reinicio_pressed.png")
	boton.texture_hover = preload("res://resources/derivados/boton_reinicio_hover.png")
	$tv_button/Reiniciar.show()


func _apertura(valor: float) -> void:
	tubo.set_shader_parameter("encendido", valor)


func _ruido(valor: float) -> void:
	tubo.set_shader_parameter("estatica", valor)


func _cambiar_volumen() -> void:
	Sonido.volumen = (Sonido.volumen + 1) % 4
	Sonido.aplicar_volumen()
	_actualizar_volumen()
	Sonido.tocar("seleccion")


func _actualizar_volumen() -> void:
	$Volumen.text = "VOL %d" % Sonido.volumen


func _pantalla_completa() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
