extends Node
## Flujo de niveles, diálogos y finales dentro del SubViewport de la TV.

signal reinicio_solicitado

var contenedor: Node
var hud: CanvasLayer
var dialogo: CanvasLayer
var fade: CanvasLayer
var escena_actual := ""
var final_tipo := ""
var bloqueado := false
var en_transicion := false
var en_cinematica := false


func jugador_puede_moverse() -> bool:
	return not (bloqueado or en_cinematica or en_transicion)


func registrar(p_contenedor: Node, p_hud: CanvasLayer, p_dialogo: CanvasLayer, p_fade: CanvasLayer) -> void:
	contenedor = p_contenedor
	hud = p_hud
	dialogo = p_dialogo
	fade = p_fade


func nueva_partida() -> void:
	reinicio_solicitado.emit()


func limpiar_partida() -> void:
	for hijo in contenedor.get_children():
		hijo.queue_free()
	hud.hide()
	dialogo.cerrar()
	Sonido.ambiente("")
	escena_actual = ""
	final_tipo = ""
	bloqueado = false
	Estado.reiniciar()


func cambiar_escena(ruta: String) -> void:
	if en_transicion:
		return
	en_transicion = true
	await fade.oscurecer()
	for hijo in contenedor.get_children():
		hijo.queue_free()
	await get_tree().process_frame

	var escena: Node = load(ruta).instantiate()
	escena_actual = ruta
	hud.visible = escena.get("muestra_hud") == true
	en_cinematica = false
	contenedor.add_child(escena)
	await fade.aclarar()
	en_transicion = false


func revisar_final() -> bool:
	var tipo := Estado.final_pendiente()
	if tipo == "":
		return false
	ir_a_final(tipo)
	return true


func ir_a_final(tipo: String) -> void:
	final_tipo = tipo
	cambiar_escena(Datos.ESCENA_FINAL)


## Una conversación es una lista de pares [hablante, texto] o entradas de diálogo JSON.
func decir(lineas: Array) -> void:
	if lineas.is_empty():
		return
	bloqueado = true
	await dialogo.mostrar(lineas)
	await _soltar()


func preguntar(quien: String, texto: String, opciones: Array) -> int:
	bloqueado = true
	var eleccion: int = await dialogo.preguntar(quien, texto, opciones)
	await _soltar()
	return eleccion


func _soltar() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	bloqueado = false
