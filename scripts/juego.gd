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


var enemigo_actual := ""
var mapa_retorno := ""
var clave_retorno := ""
var posicion_retorno: Variant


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
	enemigo_actual = ""
	mapa_retorno = ""
	clave_retorno = ""
	posicion_retorno = null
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


func clave_enemigo(nodo: StringName) -> String:
	return "%s:%s" % [escena_actual, nodo]


func iniciar_batalla(enemigo: String, clave: String, posicion: Vector2, sospecha_deteccion := 0) -> void:
	if not jugador_puede_moverse() or escena_actual == Datos.ESCENA_BATALLA:
		return
	Estado.sospecha += sospecha_deteccion
	if revisar_final():
		return
	enemigo_actual = enemigo
	mapa_retorno = escena_actual
	clave_retorno = clave
	posicion_retorno = posicion
	en_cinematica = true
	Sonido.tocar("descubierto")
	await fade.destello(Color(0.65, 0.08, 0.05), 1)
	await cambiar_escena(Datos.ESCENA_BATALLA)


func terminar_batalla(resultado: String) -> void:
	if resultado == "victoria":
		if not clave_retorno in Estado.enemigos_derrotados:
			Estado.enemigos_derrotados.append(clave_retorno)
	else:
		posicion_retorno = null
	enemigo_actual = ""
	if not revisar_final():
		cambiar_escena(mapa_retorno)


func consumir_posicion_retorno() -> Variant:
	var posicion: Variant = posicion_retorno if escena_actual == mapa_retorno else null
	if escena_actual == mapa_retorno:
		posicion_retorno = null
		mapa_retorno = ""
		clave_retorno = ""
	return posicion


func completar_amanecer() -> void:
	Estado.poner_flag("amanecer")
	ir_a_final(Estado.resultado_amanecer())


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
