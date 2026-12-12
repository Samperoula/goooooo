@tool
extends Area2D
## Se puede configurar desde el Inspector o conectar la señal a la lógica del nivel.

signal interactuado(id: String)

const DialogoDatos := preload("res://scripts/objetos/dialogo_datos.gd")

@export var id := ""
@export var radio := 14.0:
	set(valor):
		radio = valor
		queue_redraw()
@export var pista := "Interactuar"
@export_file("*.json") var dialogo_archivo := ""
@export_multiline var lineas: PackedStringArray = []
@export var activo := true

var _marca: Label


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	add_to_group("interactuable")
	var forma := CircleShape2D.new()
	forma.radius = radio
	var col := CollisionShape2D.new()
	col.shape = forma
	add_child(col)

	_marca = Label.new()
	_marca.text = "E  " + pista
	_marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marca.add_theme_font_size_override("font_size", 8)
	_marca.add_theme_color_override("font_color", Color(1, 0.87, 0.48))
	_marca.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03))
	_marca.add_theme_constant_override("outline_size", 3)
	_marca.position = Vector2(-_marca.get_minimum_size().x * 0.5, -radio - 9)
	_marca.hide()
	_marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marca)


func mostrar_indicador(mostrar: bool) -> void:
	if is_instance_valid(_marca):
		_marca.visible = mostrar and activo


func interactuar() -> void:
	if not activo:
		return
	if not dialogo_archivo.is_empty():
		var entrada := DialogoDatos.variante(dialogo_archivo)
		await Juego.decir(entrada.get("lineas", []))
		var flag := str(entrada.get("al_cerrar", ""))
		if not flag.is_empty():
			Estado.poner_flag(flag)
	elif not lineas.is_empty():
		var lista := []
		for linea in lineas:
			var partes := linea.split(":", true, 1)
			if partes.size() == 2:
				lista.append([partes[0].strip_edges(), partes[1].strip_edges()])
			else:
				lista.append(["", linea])
		await Juego.decir(lista)
	interactuado.emit(id)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_circle(Vector2.ZERO, radio, Color(1, 0.85, 0.2, 0.2))
