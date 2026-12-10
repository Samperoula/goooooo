extends Node

signal solicitado(id: StringName, fuente: Node)
signal cinematica_solicitada(id: StringName)

const CARPETA := "res://data/dialogos/"
const ACCIONES := ["leer_carta", "firmar_pacto", "confesar_fraile", "cuestionar_fraile",
	"aceptar_oferta_combate"]
const RETRATOS := {
	"cantuna": preload("res://resources/dialogocantuña.png"),
}

var catalogo: Dictionary = {}


func _ready() -> void:
	recargar()


func recargar() -> void:
	catalogo.clear()
	for archivo in DirAccess.get_files_at(CARPETA):
		if archivo.ends_with(".json"):
			_cargar_archivo(CARPETA + archivo)


func _cargar_archivo(ruta: String) -> void:
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		push_error("No se puede leer %s" % ruta)
		return

	var json := JSON.new()
	if json.parse(archivo.get_as_text()) != OK:
		push_error("%s:%d — %s" % [ruta, json.get_error_line(), json.get_error_message()])
		return
	if json.data is not Dictionary:
		push_error("Se esperaba un objeto JSON en %s" % ruta)
		return

	for id in json.data:
		var dialogo: Variant = json.data[id]
		if catalogo.has(id) or dialogo is not Dictionary or not _es_valido(dialogo):
			push_error("Diálogo duplicado o inválido: %s en %s" % [id, ruta])
			continue
		catalogo[id] = dialogo


func _es_valido(dialogo: Dictionary) -> bool:
	if dialogo.get("pausa_mundo", false) is not bool:
		return false
	var nodos: Variant = dialogo.get("nodos")
	var variantes: Variant = dialogo.get("entradas_condicionales", [])
	if nodos is not Dictionary or variantes is not Array or not nodos.has(dialogo.get("entrada")):
		return false
	for variante in variantes:
		if variante is not Dictionary or not nodos.has(variante.get("ir_a")):
			return false
		var condicion: Variant = variante.get("si")
		if condicion is not Dictionary or condicion.is_empty():
			return false
		for clave in condicion:
			if clave == "hito" and EstadoJugador.Hito.has(condicion[clave]):
				continue
			if clave == "decision" and condicion[clave] is Dictionary:
				if condicion[clave].get("id") is String and condicion[clave].get("es") is String:
					continue
			return false

	for nodo in nodos.values():
		if nodo is not Dictionary or nodo.get("texto") is not String:
			return false
		if not _enlace_valido(nodo, nodos):
			return false
		var opciones: Variant = nodo.get("opciones", [])
		if opciones is not Array or opciones.size() > 2:
			return false
		var etiquetas: Array[String] = []
		for opcion in opciones:
			if opcion is not Dictionary or opcion.get("texto") is not String:
				return false
			if opcion.get("id") is not String or etiquetas.has(opcion.id):
				return false
			etiquetas.append(opcion.id)
			if not _enlace_valido(opcion, nodos):
				return false
		if (nodo.has("agotado") or nodo.has("segundos")) and (
			not etiquetas.has(nodo.get("agotado", ""))
			or not (nodo.get("segundos") is float or nodo.get("segundos") is int)
			or float(nodo.segundos) <= 0.0
		):
			return false
	return true


func _enlace_valido(enlace: Dictionary, nodos: Dictionary) -> bool:
	if enlace.has("siguiente") and not nodos.has(enlace.siguiente):
		return false
	return not enlace.has("accion") or ACCIONES.has(enlace.accion)


func obtener(id: StringName) -> Dictionary:
	return catalogo.get(String(id), {})


func entrada(dialogo: Dictionary) -> String:
	for variante in dialogo.get("entradas_condicionales", []):
		if _cumple(variante.si):
			return variante.ir_a
	return dialogo.entrada


func _cumple(condicion: Dictionary) -> bool:
	if condicion.has("hito") and EstadoJugador.Hito[condicion.hito] != EstadoJugador.hito:
		return false
	if condicion.has("decision"):
		var decision: Dictionary = condicion.decision
		return EstadoJugador.decision_tomada(StringName(decision.id)) == StringName(decision.es)
	return true


func solicitar(id: StringName, fuente: Node = null) -> void:
	if not obtener(id).is_empty():
		solicitado.emit(id, fuente)
	else:
		push_warning("Diálogo desconocido: %s" % id)


func ejecutar(accion: StringName, fuente: Node) -> void:
	match accion:
		&"leer_carta":
			EstadoJugador.avanzar_hito(EstadoJugador.Hito.LEER_CARTA, EstadoJugador.Hito.RECONSTRUIR_PLANOS)
		&"firmar_pacto":
			EstadoJugador.avanzar_hito(EstadoJugador.Hito.FIRMAR_PACTO, EstadoJugador.Hito.RECOGER_HERRAMIENTAS)
		&"confesar_fraile":
			if EstadoJugador.registrar_decision(&"fraile", &"confesion"):
				EstadoJugador.aumentar_sospecha(30)
		&"cuestionar_fraile":
			EstadoJugador.registrar_decision(&"fraile", &"desenmascarado")
		&"aceptar_oferta_combate":
			if is_instance_valid(fuente) and fuente.has_method("aceptar_ayuda"):
				fuente.aceptar_ayuda()
