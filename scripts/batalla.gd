extends Control
## Batalla por turnos. El enemigo AVISA lo que va a hacer y tú decides.
## Tipos de enemigo (ver Datos.ENEMIGOS):
##  normal  → bajar su Voluntad a 0 (Orar 10, Farol 20 + aturde, Agua bendita 40 + aturde).
##  capataz → orar casi no sirve: aturdirlo con el farol cuando camina bajo una piedra
##            y luego "Cortar cuerda". Cae con 3 piedras.
##  alma    → no se le hace daño: hay que "Hablar" y responder con compasión.
##  lucifer → no se le gana: aguantar 6 campanadas; "Citar cláusula" le quita el turno.
## Si tu Vida llega a 0, el diablo te revive (−25 Alma).

signal _elegido(indice: int)
signal _tecla

var muestra_hud := true

const DANO_ORAR := 10
const DANO_FAROL := 20
const DANO_AGUA := 40
const VIDA_OFERTA_DIABLO := 30
const COSTO_AYUDA := 25
const SOSPECHA_ORACION := 12
const SOSPECHA_ERROR_CONTRATO := 12
const CIELO_AMANECER := Color(1.0, 0.62, 0.39)

var datos: Dictionary
var tipo := "normal"
var progreso := 0          ## Voluntad que le queda / piedras que quedan / calma / campanadas
var progreso_max := 1
var turno_libre := false   ## tras esquivar: el enemigo no ataca la próxima ronda
var oferta_hecha := false
var ronda := 0

# Capataz
var aturdido_bajo_piedra := false
# Alma
var lamento_actual := {}
var _lamentos_restantes := []
# Diablo
var frase_actual := {}
var _frases_restantes := []

var _defensas := {}

@onready var dibujo: Node2D = $Enemigo
@onready var barra: ProgressBar = $Barra
@onready var etiqueta_barra: Label = $EtiquetaBarra
@onready var nombre_enemigo: Label = $NombreEnemigo
@onready var aviso: Label = $Aviso
@onready var frase: Label = $Frase
@onready var menu: GridContainer = $Caja/Menu
@onready var mensaje: Label = $Caja/Mensaje
@onready var indicador: Label = $Caja/Indicador
@onready var cielo: ColorRect = $Atrio/Cielo
@onready var cielo_inicial: Color = cielo.color

var _opciones: Array = []
var _habilitadas: Array = []
var _seleccion := 0
var _eligiendo := false
var _esperando_tecla := false


func _ready() -> void:
	datos = Datos.ENEMIGOS.get(Juego.enemigo_actual, Datos.ENEMIGOS["cargador"])
	tipo = datos.get("tipo", "normal")
	match tipo:
		"normal":
			progreso_max = datos.voluntad
			progreso = progreso_max
		"capataz":
			progreso_max = datos.piedras
			progreso = progreso_max
		"alma":
			progreso_max = datos.calma
			progreso = 0
			_lamentos_restantes = datos.lamentos.duplicate()
			_lamentos_restantes.shuffle()
		"lucifer":
			progreso_max = datos.campanadas
			progreso = 0
			_frases_restantes = Datos.FRASES_LUCIFER.duplicate()
	_construir_interfaz()
	$Atrio.visible = tipo == "lucifer"
	$Fondo.visible = tipo != "lucifer"
	Sonido.ambiente("lucifer" if tipo == "lucifer" else "batalla")
	_bucle.call_deferred()


# ======================================================================
# Flujo principal
# ======================================================================

func _bucle() -> void:
	await get_tree().create_timer(0.4, false).timeout
	if Juego.revisar_final():
		return
	await _mensaje(datos.intro)
	while true:
		ronda += 1
		var ataque := _preparar_ronda()

		if tipo in ["normal", "capataz"] and Estado.vida < VIDA_OFERTA_DIABLO and not oferta_hecha:
			oferta_hecha = true
			if await _oferta_diablo():
				return

		var accion := await _elegir_accion(ataque)
		var r := await _resolver_accion(accion, ataque)
		if Juego.en_transicion or Juego.revisar_final() or await _revisar_victoria():
			return

		if not ataque.is_empty() and not r.cancela:
			var sigue := await _ataque_enemigo(ataque, r.mult)
			if not sigue:
				return

		if tipo == "lucifer":
			progreso += 1
			_actualizar_barra()
			var luz := cielo_inicial.lerp(CIELO_AMANECER, float(progreso) / progreso_max)
			create_tween().tween_property(cielo, "color", luz, 0.8)
			Sonido.tocar("campana")
			await _mensaje("¡DONG! Suena la campanada %d de %d." % [progreso, progreso_max])
			if await _revisar_victoria():
				return


## Decide qué hará el enemigo esta ronda y lo muestra. Devuelve el ataque ({} = no ataca).
func _preparar_ronda() -> Dictionary:
	frase.text = ""
	var ataque := {}
	if tipo == "lucifer":
		frase_actual = _frases_restantes.pop_front()
		frase.text = "«" + frase_actual.frase + "»"
	if turno_libre:
		turno_libre = false
		_mostrar_aviso("Turno libre: no puede atacarte.")
		return {}
	match tipo:
		"capataz":
			if aturdido_bajo_piedra:
				_mostrar_aviso("¡Está aturdido justo debajo de una piedra colgante!")
				return {}
			# Cada 3 rondas (o al azar) camina bajo una piedra
			if ronda % 3 == 2 or randf() < 0.25:
				ataque = Datos.ATAQUES["bajo_piedra"].duplicate()
			else:
				ataque = Datos.ATAQUES[datos.ataques.pick_random()].duplicate()
				if ataque.nombre == "Embestida" and progreso <= 1:
					ataque.dano = 40  # más fuerte después de la 2.ª piedra
		"alma":
			if _lamentos_restantes.is_empty():
				_lamentos_restantes = datos.lamentos.duplicate()
				_lamentos_restantes.shuffle()
			lamento_actual = _lamentos_restantes.pop_back()
			_mostrar_aviso("«" + lamento_actual.texto + "»")
			return {}  # el alma solo ataca si la provocas
		"lucifer":
			ataque = Datos.ATAQUES[datos.ataques[(ronda - 1) % datos.ataques.size()]].duplicate()
		_:
			ataque = Datos.ATAQUES[datos.ataques.pick_random()].duplicate()
	_defensas = ataque.get("defensas", {})
	_mostrar_aviso(ataque.aviso)
	return ataque


func _elegir_accion(ataque: Dictionary) -> Dictionary:
	var h := Estado.tiene_herramientas
	while true:
		var opciones := []
		var habil := []
		var ids := []
		match tipo:
			"alma":
				ids = ["hablar", "orar", "farol", "objetos"]
				opciones = ["Hablar", "Orar", "Farol (aceite %d)" % Estado.aceite, "Objetos"]
				habil = [true, true, h and Estado.aceite > 0, h and Estado.agua_bendita > 0]
			"lucifer":
				ids = ["defender", "citar", "orar", "objetos"]
				opciones = ["Defender", "Citar cláusula", "Orar (+%d Sospecha)" % SOSPECHA_ORACION, "Objetos"]
				habil = [not ataque.is_empty(), not Estado.clausulas.is_empty(), true, h and Estado.agua_bendita > 0]
			_:
				ids = ["orar", "farol", "defender", "objetos"]
				opciones = ["Orar", "Farol (aceite %d)" % Estado.aceite, "Defender", "Objetos"]
				habil = [true, h and Estado.aceite > 0, not ataque.is_empty(), h and Estado.agua_bendita > 0]
				if tipo == "capataz" and aturdido_bajo_piedra:
					ids.insert(0, "cortar")
					opciones.insert(0, "Cortar cuerda")
					habil.insert(0, true)
		var i := await _elegir(opciones, habil)
		match ids[i]:
			"orar", "farol", "cortar":
				return {"tipo": ids[i]}
			"defender":
				var nombres := _defensas.keys()
				nombres.shuffle()  # las 3 defensas salen en distinto orden cada vez
				var d := await _elegir(nombres + ["Volver"], [true, true, true, true])
				if d < nombres.size():
					return {"tipo": "defender", "defensa": nombres[d]}
			"objetos":
				var o := await _elegir(["Agua bendita (%d)" % Estado.agua_bendita, "Volver"], [Estado.agua_bendita > 0, true])
				if o == 0:
					return {"tipo": "agua"}
			"hablar":
				var ops: Array = lamento_actual.opciones
				var d2 := await _elegir(ops + ["Volver"], [true, true, true, true])
				if d2 < ops.size():
					return {"tipo": "hablar", "respuesta": d2}
			"citar":
				var cl: Array = Estado.clausulas.duplicate()
				var hab := []
				for c in cl:
					hab.append(true)
				var d3 := await _elegir(cl + ["Volver"], hab + [true])
				if d3 < cl.size():
					return {"tipo": "citar", "clausula": cl[d3]}
	return {}


## Aplica tu acción. Devuelve {"cancela": bool (el enemigo pierde su ataque), "mult": float}.
func _resolver_accion(accion: Dictionary, ataque: Dictionary) -> Dictionary:
	var r := {"cancela": false, "mult": 1.0}
	match accion.tipo:
		"orar":
			await _mensaje("Cantuña reza en voz alta.")
			match tipo:
				"normal":
					await _danar_enemigo(DANO_ORAR)
				"capataz":
					await _mensaje("El Capataz se ríe. Orar casi no le hace nada… Mira esas piedras colgantes.")
				"alma":
					await _lamento("La oración la hiere y la enfurece.")
				"lucifer":
					Estado.sospecha += SOSPECHA_ORACION
					await _mensaje("El Diablo estudia tus palabras. (+%d Sospecha)" % SOSPECHA_ORACION)
		"farol":
			Estado.aceite -= 1
			Sonido.tocar("golpe", 1.4)
			await _mensaje("¡Levantas el farol! La luz lo ciega.")
			if tipo == "alma":
				await _lamento("La luz la asusta.")
			else:
				r.cancela = true
				if tipo == "normal":
					await _danar_enemigo(DANO_FAROL)
				elif tipo == "capataz" and ataque.get("especial", "") == "bajo_piedra":
					aturdido_bajo_piedra = true
					dibujo.golpe()
					await _mensaje("¡El Capataz queda aturdido justo debajo de la piedra!")
		"agua":
			Estado.agua_bendita -= 1
			Sonido.tocar("golpe", 0.8)
			await _mensaje("¡Lanzas agua bendita!")
			match tipo:
				"alma":
					await _lamento("El agua la quema.")
				"lucifer":
					r.cancela = true
					await _mensaje("El agua hierve sobre su piel. Retrocede un paso.")
				"capataz":
					r.cancela = true
					dibujo.golpe()
					if ataque.get("especial", "") == "bajo_piedra":
						aturdido_bajo_piedra = true
						await _mensaje("¡El Capataz queda aturdido justo debajo de la piedra!")
					else:
						await _mensaje("El Capataz ruge y se tambalea.")
				_:
					r.cancela = true
					await _danar_enemigo(DANO_AGUA)
		"cortar":
			aturdido_bajo_piedra = false
			Sonido.tocar("piedra")
			_sacudir(6.0)
			progreso -= 1
			_actualizar_barra()
			dibujo.piedras = progreso
			dibujo.golpe()
			if progreso <= 0:
				await _mensaje("¡Cortas la última cuerda! La piedra marcada le cae encima.")
			else:
				await _mensaje("¡Cortas la cuerda! La piedra le cae encima. Quedan %d." % progreso)
		"defender":
			r.mult = ataque.defensas[accion.defensa]
			await _mensaje("Cantuña elige: %s." % accion.defensa)
		"hablar":
			if accion.respuesta == lamento_actual.correcta:
				progreso += 1
				_actualizar_barra()
				dibujo.modulate.a = 1.0 - 0.3 * progreso
				await _mensaje("El alma se queda quieta. Su llanto se vuelve más suave.")
			else:
				await _lamento("Tus palabras la hieren.")
		"citar":
			Sonido.tocar("seleccion")
			await _mensaje("Cantuña: «%s»." % accion.clausula)
			if accion.clausula == frase_actual.get("clausula", ""):
				r.cancela = true
				Estado.sospecha -= 10
				dibujo.golpe()
				await Juego.decir([["Diablo", "…¡Indio astuto!"]])
				await _mensaje("El Diablo pierde su turno. (−10 Sospecha)")
			else:
				Estado.sospecha += SOSPECHA_ERROR_CONTRATO
				await _mensaje("La cláusula no responde a lo que dijo. (+%d Sospecha)" % SOSPECHA_ERROR_CONTRATO)
	return r


## El enemigo ejecuta su ataque. Devuelve false si la batalla terminó (revive / final).
func _ataque_enemigo(ataque: Dictionary, mult: float) -> bool:
	if mult == 0.0:
		if tipo == "capataz" and ataque.get("especial", "") == "bajo_piedra":
			# Plan B si no queda aceite: al esquivar, el látigo se enreda en la cuerda
			aturdido_bajo_piedra = true
			await _mensaje("¡Esquivas! El látigo se enreda en la cuerda y el Capataz queda atrapado bajo la piedra.")
			return true
		await _mensaje("¡Esquivaste el %s! Tienes un turno libre." % ataque.nombre.to_lower())
		turno_libre = true
		return true
	var extra := " (mitad)" if mult == 0.5 else ""
	_sacudir(4.0 if mult >= 1.0 else 2.0)
	Sonido.tocar("dano")
	await Juego.fade.destello(Color(0.8, 0, 0), 1)
	var partes := []
	var resultado := "ok"
	if ataque.has("dano"):
		var fuerza := 1.25 if Estado.nivel_alma() == 2 else 1.0
		var d := roundi(ataque.dano * mult * fuerza)
		resultado = Estado.danar(d)
		partes.append("pierdes %d de Vida" % d)
	if ataque.has("alma"):
		var a := int(round(ataque.alma * mult))
		Estado.alma -= a
		partes.append("pierdes %d de Alma" % a)
	if ataque.has("sospecha"):
		var s := int(round(ataque.sospecha * mult))
		Estado.sospecha += s
		partes.append("la Sospecha sube %d" % s)
	var grito := "¡Arrarray! (¡quema!) " if ataque.nombre == "Fuego" else "¡Ayayay! "
	await _mensaje("%s%s: %s. Resultado: %s%s." % [grito, datos.nombre, ataque.nombre, ", ".join(partes), extra])
	if Juego.revisar_final():
		return false
	if resultado == "rosario":
		await _mensaje("¡El rosario se rompe y te salva del golpe mortal!")
	elif resultado == "revive":
		return await _revivir()
	return true


func _lamento(motivo: String) -> void:
	Sonido.tocar("susurro", 0.7)
	_sacudir(3.0)
	await Juego.fade.destello(Color(0.4, 0.6, 1.0), 1)
	var d: int = datos.get("dano_lamento", 25)
	var resultado := Estado.danar(d)
	await _mensaje("%s ¡Lamento! Pierdes %d de Vida." % [motivo, d])
	if resultado == "rosario":
		await _mensaje("¡El rosario se rompe y te salva!")
	elif resultado == "revive":
		await _revivir()


func _danar_enemigo(cantidad: int) -> void:
	progreso = maxi(progreso - cantidad, 0)
	_actualizar_barra()
	dibujo.golpe()
	Sonido.tocar("golpe")
	await _mensaje("%s pierde %d de Voluntad." % [datos.nombre, cantidad])


func _revisar_victoria() -> bool:
	if Juego.en_transicion:
		return true
	var gano := false
	match tipo:
		"normal", "capataz":
			gano = progreso <= 0
		"alma", "lucifer":
			gano = progreso >= progreso_max
	if gano:
		await _victoria()
	return gano


func _victoria() -> void:
	aviso.text = ""
	frase.text = ""
	match tipo:
		"alma":
			await Juego.decir([
				["Alma en pena", "¿Tú también firmaste…?"],
				["Alma en pena", "Nadie nos dijo que había letra pequeña… Gracias."],
			])
		"lucifer":
			await _amanecer()
			return
	Sonido.tocar("victoria")
	var t := create_tween()
	t.tween_property(dibujo, "modulate:a", 0.0, 0.8)
	await t.finished
	match tipo:
		"capataz":
			await _mensaje("¡El Capataz cae aplastado y se deshace en humo!")
			await _mensaje("Entre los escombros brilla la piedra marcada. Cantuña la recoge.")
			Estado.sospecha += 10
			Estado.poner_flag("piedra_marcada")
			await Juego.decir([["Capataz", "El amo… lo sabrá… (+10 Sospecha)"]])
			if Juego.revisar_final():
				return
		"alma":
			await _mensaje("El alma se desvanece en paz.")
		_:
			await _mensaje("¡%s se desvanece en humo!" % datos.nombre)
	Juego.terminar_batalla("victoria")


func _amanecer() -> void:
	var luz := ColorRect.new()
	luz.size = get_viewport_rect().size
	luz.color = Color(1, 0.85, 0.5, 0)
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(luz)
	var t := create_tween()
	t.tween_property(luz, "color:a", 0.6, 2.0)
	t.parallel().tween_property(dibujo, "position:y", dibujo.position.y + 200, 2.5)
	await Juego.decir([["Diablo", "No… NO… ¡Me engañaste!"]])
	await Juego.decir([["Cantuña", "¡Inti llukshin! (¡Sale el sol!)"]])
	await _mensaje("El primer rayo de sol toca el atrio. El Diablo se hunde en la tierra.")
	await _mensaje("El hueco de la piedra que falta queda vacío… para siempre.")
	Juego.completar_amanecer()


func _revivir() -> bool:
	await Juego.fade.oscurecer(0.6)
	if tipo == "lucifer":
		await Juego.decir([
			["Diablo", "Caíste antes del amanecer. Te quiero entero para cobrar."],
			["", "Vuelves al último punto de control con 50 de Vida. (−25 Alma)"],
		])
	else:
		await Juego.decir([
			["Diablo", "Todavía no, Cantuña. Si mueres, tu alma se me escapa."],
			["Diablo", "Te levanto… pero esto se paga."],
			["", "El diablo te revive. (−25 Alma)"],
		])
	Estado.revivir()
	await Juego.fade.aclarar(0.2)
	if Juego.revisar_final():
		return false
	Juego.terminar_batalla("revive")
	return false


func _oferta_diablo() -> bool:
	var r := await Juego.preguntar("Diablo",
		"Te ves cansado, Cantuña. Puedo terminar esta pelea ahora mismo…",
		["Rechazar", "Aceptar (−%d Alma, +%d Sospecha)" % [COSTO_AYUDA, COSTO_AYUDA]])
	if r == 1:
		Estado.alma -= COSTO_AYUDA
		Estado.sospecha += COSTO_AYUDA
		await Juego.decir([["Diablo", "Así me gusta. Recuerda quién te ayudó."]])
		if Juego.revisar_final():
			return true
		progreso = 0
		await _victoria()
		return true
	await Juego.decir([["Cantuña", "No necesito tu ayuda."]])
	return false


# ======================================================================
# Menú y mensajes
# ======================================================================

func _mensaje(texto: String) -> void:
	_mostrar_menu(false)
	mensaje.text = texto
	mensaje.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(mensaje, "visible_ratio", 1.0, maxf(texto.length() / 60.0, 0.1))
	await get_tree().process_frame
	_esperando_tecla = true
	await _tecla
	t.kill()
	mensaje.visible_ratio = 1.0


func _elegir(opciones: Array, habilitadas: Array) -> int:
	_opciones = opciones
	_habilitadas = habilitadas
	_seleccion = habilitadas.find(true)
	mensaje.text = ""
	_mostrar_menu(true)
	await get_tree().process_frame
	_eligiendo = true
	var i: int = await _elegido
	_eligiendo = false
	return i


func _mostrar_menu(si: bool) -> void:
	menu.visible = si
	indicador.visible = not si
	for hijo in menu.get_children():
		menu.remove_child(hijo)
		hijo.queue_free()
	if not si:
		return
	var tam := _tamano_letra_opciones()
	for i in _opciones.size():
		var l := Label.new()
		l.add_theme_font_size_override("font_size", tam)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_FILL
		menu.add_child(l)
	_estilizar_opciones()


func _tamano_letra_opciones() -> int:
	var separacion := menu.get_theme_constant("h_separation")
	var ancho := floorf((menu.size.x - separacion * (menu.columns - 1)) / menu.columns)
	var alto_fila := 0.0
	var alto_total := 0.0
	var fuente := menu.get_theme_default_font()
	var interlineado := menu.get_theme_constant("line_spacing", "Label")
	for i in _opciones.size():
		var parrafo := TextParagraph.new()
		parrafo.width = ancho
		parrafo.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		parrafo.add_string("> " + str(_opciones[i]), fuente, 18)
		var lineas := parrafo.get_line_count()
		alto_fila = maxf(alto_fila, lineas * fuente.get_height(18) + maxi(0, lineas - 1) * interlineado)
		if i % menu.columns == menu.columns - 1 or i == _opciones.size() - 1:
			alto_total += alto_fila + (0 if i < menu.columns else menu.get_theme_constant("v_separation"))
			alto_fila = 0.0
	return 18 if alto_total <= menu.size.y else 9


func _estilizar_opciones() -> void:
	for i in _opciones.size():
		var etiqueta := menu.get_child(i) as Label
		var color := Color(1, 0.85, 0.4) if i == _seleccion else Color(0.93, 0.88, 0.80)
		if not _habilitadas[i]:
			color = Color(0.52, 0.49, 0.46)
		etiqueta.text = ("> " if i == _seleccion else "  ") + str(_opciones[i])
		etiqueta.add_theme_color_override("font_color", color)


func _mover_seleccion(direccion: Vector2i) -> void:
	if _seleccion < 0:
		return
	var paso := direccion.x
	var celdas := _opciones.size()
	if direccion.y != 0:
		paso = direccion.y * menu.columns
		# Completa la última fila para que arriba y abajo conserven la columna.
		celdas = ceili(float(celdas) / menu.columns) * menu.columns
	var siguiente := wrapi(_seleccion + paso, 0, celdas)
	while siguiente != _seleccion:
		if siguiente < _opciones.size() and _habilitadas[siguiente]:
			_seleccion = siguiente
			Sonido.tocar("texto")
			_estilizar_opciones()
			return
		siguiente = wrapi(siguiente + paso, 0, celdas)


func _process(_delta: float) -> void:
	if Juego.dialogo.visible:
		return
	if _esperando_tecla and Input.is_action_just_pressed("aceptar"):
		if mensaje.visible_ratio < 1.0:
			mensaje.visible_ratio = 1.0
		else:
			_esperando_tecla = false
			_tecla.emit()
		return
	if not _eligiendo or not menu.visible:
		return
	if Input.is_action_just_pressed("move_left"):
		_mover_seleccion(Vector2i.LEFT)
	elif Input.is_action_just_pressed("move_right"):
		_mover_seleccion(Vector2i.RIGHT)
	elif Input.is_action_just_pressed("move_up"):
		_mover_seleccion(Vector2i.UP)
	elif Input.is_action_just_pressed("move_down"):
		_mover_seleccion(Vector2i.DOWN)
	elif Input.is_action_just_pressed("aceptar") and _seleccion >= 0 and _habilitadas[_seleccion]:
		Sonido.tocar("seleccion")
		_elegido.emit(_seleccion)
	elif Input.is_action_just_pressed("cancelar") and _opciones.size() > 0 and str(_opciones[-1]) == "Volver":
		_elegido.emit(_opciones.size() - 1)


func _mostrar_aviso(texto: String) -> void:
	aviso.text = texto
	aviso.modulate.a = 0.0
	create_tween().tween_property(aviso, "modulate:a", 1.0, 0.3)


func _actualizar_barra() -> void:
	create_tween().tween_property(barra, "value", float(progreso), 0.3)


# ======================================================================
# Interfaz (provisional, hasta tener arte)
# ======================================================================

func _construir_interfaz() -> void:
	dibujo.preparar(tipo, Juego.enemigo_actual)
	dibujo.piedras = progreso if tipo == "capataz" else 0
	nombre_enemigo.text = datos.nombre
	barra.max_value = progreso_max
	barra.value = progreso
	var relleno := barra.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	relleno.bg_color = {"alma": Color(0.6, 0.8, 1.0), "lucifer": Color(1, 0.8, 0.3)}.get(tipo, Color(0.85, 0.75, 0.6))
	barra.add_theme_stylebox_override("fill", relleno)
	etiqueta_barra.text = {"normal": "VOLUNTAD", "capataz": "PIEDRAS COLGANTES", "alma": "CALMA", "lucifer": "CAMPANADAS"}[tipo]
	menu.hide()
	indicador.hide()


func _sacudir(fuerza: float) -> void:
	var t := create_tween()
	for i in 5:
		t.tween_property(self, "position", Vector2(randf_range(-fuerza, fuerza), randf_range(-fuerza, fuerza)), 0.03)
	t.tween_property(self, "position", Vector2.ZERO, 0.03)
