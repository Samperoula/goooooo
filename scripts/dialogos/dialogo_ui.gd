class_name VistaDialogo
extends CanvasLayer

signal terminado

const CARACTERES_POR_SEGUNDO := 38.0

@onready var caja: Control = $Caja
@onready var retrato: TextureRect = $Caja/Retrato
@onready var texto: RichTextLabel = $Caja/Texto
@onready var ayuda: Label = $Caja/Ayuda
@onready var opciones: Array[Label] = [$Caja/OpcionIzquierda, $Caja/OpcionDerecha]

var activo := false
var _fuente: WeakRef
var _nodos: Dictionary = {}
var _linea: Dictionary = {}
var _seleccion := 0
var _caracteres := 0.0
var _segundos := 0.0


func _ready() -> void:
	cerrar()


func abrir(dialogo: Dictionary, fuente: Node = null) -> void:
	_fuente = weakref(fuente) if is_instance_valid(fuente) else null
	_nodos = dialogo.nodos
	activo = true
	caja.show()
	_mostrar(Dialogos.entrada(dialogo))


func cerrar() -> void:
	activo = false
	_fuente = null
	_nodos = {}
	_linea = {}
	caja.hide()


func _mostrar(id: String) -> void:
	_linea = _nodos[id]
	_seleccion = 0
	_caracteres = 0.0
	_segundos = float(_linea.get("segundos", 0.0))
	retrato.texture = Dialogos.RETRATOS.get(_linea.get("hablante", ""))
	texto.text = _linea.texto
	texto.visible_characters = -1 if _segundos > 0.0 else 0
	_dibujar_opciones()


func _process(delta: float) -> void:
	if not activo:
		return
	if texto.visible_characters >= 0:
		_caracteres += delta * CARACTERES_POR_SEGUNDO
		texto.visible_characters = int(_caracteres)
		if texto.visible_characters >= texto.get_total_character_count():
			texto.visible_characters = -1
			_dibujar_opciones()
	if _segundos > 0.0:
		_segundos -= delta
		if _segundos <= 0.0:
			for opcion in _linea.get("opciones", []):
				if opcion.id == _linea.agotado:
					_elegir(opcion)
					return
		else:
			ayuda.text = "E / K   %d" % ceili(_segundos)


func manejar(evento: InputEvent) -> bool:
	if not activo or evento.is_echo():
		return false
	var aceptar := evento.is_action_pressed("interact")
	var rechazar := evento.is_action_pressed("defend")
	var izquierda := evento.is_action_pressed("move_left") or evento.is_action_pressed("ui_left")
	var derecha := evento.is_action_pressed("move_right") or evento.is_action_pressed("ui_right")
	if not (aceptar or rechazar or izquierda or derecha):
		return false
	if texto.visible_characters >= 0:
		if aceptar:
			texto.visible_characters = -1
			_dibujar_opciones()
		return true

	var alternativas: Array = _linea.get("opciones", [])
	if alternativas.is_empty():
		if aceptar:
			_elegir(_linea)
		return true
	if rechazar:
		for opcion in alternativas:
			if opcion.get("rechazar", false):
				_elegir(opcion)
				break
	elif aceptar:
		_elegir(alternativas[_seleccion])
	else:
		_seleccion = clampi(_seleccion + (1 if derecha else -1), 0, alternativas.size() - 1)
		_dibujar_opciones()
	return true


func _dibujar_opciones() -> void:
	var alternativas: Array = _linea.get("opciones", [])
	for i in opciones.size():
		opciones[i].visible = texto.visible_characters == -1 and i < alternativas.size()
		if opciones[i].visible:
			opciones[i].text = ("> " if i == _seleccion else "  ") + alternativas[i].texto
	ayuda.text = "E" if alternativas.is_empty() else "E / K"


func _elegir(enlace: Dictionary) -> void:
	var fuente: Node = _fuente.get_ref() as Node if _fuente != null else null
	Dialogos.ejecutar(StringName(enlace.get("accion", "")), fuente)
	# Una acción puede terminar la partida y cerrar el cuadro durante la señal.
	if not activo:
		return
	if enlace.has("siguiente"):
		_mostrar(enlace.siguiente)
	else:
		cerrar()
		terminado.emit()
