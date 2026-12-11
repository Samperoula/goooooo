class_name CajaDialogo
extends Control

signal abierto
signal cerrado(evento: StringName)

const TAMANO := Vector2(208, 64)
const MARGEN_INFERIOR := 8.0

@onready var panel: Control = $Panel
@onready var nombre: Label = $Panel/Nombre
@onready var cuerpo: Label = $Panel/Cuerpo
@onready var retrato: TextureRect = $Panel/Retrato
@onready var pie: Label = $Panel/Pie

var habilitado := false
var paginas: Array[Dictionary] = []
var indice := 0
var evento_final: StringName = &""


func _ready() -> void:
	panel.size = TAMANO
	resized.connect(_colocar_panel)
	_colocar_panel()
	hide()


func _colocar_panel() -> void:
	panel.position = Vector2(
		floorf((size.x - TAMANO.x) / 2.0),
		floorf(size.y - TAMANO.y - MARGEN_INFERIOR)
	)


func activo() -> bool:
	return not paginas.is_empty()


func abrir(ruta: String) -> bool:
	if not habilitado or activo() or ruta.is_empty():
		return false

	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		push_warning("No se pudo abrir el diálogo " + ruta)
		return false

	var lector := JSON.new()
	if lector.parse(archivo.get_as_text()) != OK:
		push_warning("%s:%d — %s" % [
			ruta, lector.get_error_line(), lector.get_error_message()
		])
		return false

	var ficha: Variant = lector.data
	if not ficha is Dictionary:
		push_warning("Se esperaba un objeto JSON en " + ruta)
		return false

	var variantes: Variant = ficha.get("variantes", [])
	if not variantes is Array:
		push_warning("Se esperaba un arreglo de variantes en " + ruta)
		return false

	for candidata in variantes:
		if not candidata is Dictionary:
			continue

		var cuando: Variant = candidata.get("cuando", {})
		if not cuando is Dictionary or not _cumple(cuando):
			continue

		var seleccion := _paginas_validas(candidata.get("lineas", []))
		if seleccion.is_empty():
			push_warning("Hay una variante sin líneas válidas en " + ruta)
			continue

		paginas = seleccion
		indice = 0
		evento_final = StringName(str(candidata.get("al_cerrar", "")))
		_mostrar_pagina()
		show()
		abierto.emit()
		return true

	return false


func _cumple(condiciones: Dictionary) -> bool:
	var estado_actual := {
		"hito": EstadoJugador.Hito.find_key(EstadoJugador.hito),
		"piedra": EstadoJugador.Piedra.find_key(EstadoJugador.piedra),
		"nivel": String(EstadoJugador.nivel_actual),
	}

	for clave in condiciones:
		var valor: Variant = condiciones[clave]
		match clave:
			"sospecha_min":
				if not (valor is float or valor is int):
					return false
				if EstadoJugador.sospecha < valor:
					return false
			"decisiones":
				if not valor is Dictionary:
					return false
				for id in valor:
					var actual := EstadoJugador.decision_tomada(StringName(str(id)))
					if String(actual) != valor[id]:
						return false
			_:
				if not estado_actual.has(clave) or estado_actual[clave] != valor:
					return false

	return true


func _paginas_validas(lineas: Variant) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	if not lineas is Array:
		return resultado

	for linea in lineas:
		if not linea is Dictionary:
			return []
		var texto: Variant = linea.get("texto")
		if not texto is String or texto.strip_edges().is_empty():
			return []
		resultado.append(linea)

	return resultado


func _mostrar_pagina() -> void:
	var pagina := paginas[indice]
	nombre.text = str(pagina.get("hablante", ""))
	cuerpo.text = pagina["texto"]
	pie.text = "%d/%d · Enter" % [indice + 1, paginas.size()]

	retrato.texture = null
	var ruta := str(pagina.get("retrato", ""))
	if not ruta.is_empty() and ResourceLoader.exists(ruta, "Texture2D"):
		retrato.texture = load(ruta) as Texture2D


func avanzar() -> void:
	if not activo():
		return

	if indice + 1 < paginas.size():
		indice += 1
		_mostrar_pagina()
	else:
		_cerrar(evento_final)


func cancelar() -> void:
	if activo():
		_cerrar(&"")


func _cerrar(evento: StringName) -> void:
	paginas.clear()
	evento_final = &""
	hide()
	cerrado.emit(evento)
