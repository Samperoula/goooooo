class_name AtaqueCombate
extends Resource

enum Forma { ARCO, LINEA, ANILLO }
enum Efecto { VIDA, ALMA, SOSPECHA }

@export var forma: Forma = Forma.ARCO
@export var efecto: Efecto = Efecto.VIDA
@export var cantidad := 15
@export var alcance := 34.0
@export var ancho := 20.0
@export var angulo := 100.0
@export var aviso := 0.55
@export var recuperacion := 0.65
@export var defendible := true
@export var exige_frente := true


func contorno() -> PackedVector2Array:
	if forma == Forma.LINEA:
		var mitad := ancho / 2.0
		return PackedVector2Array([
			Vector2(0, -mitad), Vector2(alcance, -mitad),
			Vector2(alcance, mitad), Vector2(0, mitad)
		])
	var arco := forma == Forma.ARCO
	var amplitud := deg_to_rad(angulo) if arco else TAU
	var puntos := PackedVector2Array()
	if arco:
		puntos.append(Vector2.ZERO)
	var muestras := 12 if arco else 24
	for i in muestras + int(arco):
		var rotacion := -amplitud / 2.0 + amplitud * float(i) / muestras
		puntos.append(Vector2.from_angle(rotacion) * alcance)
	return puntos


func forma_fisica() -> Shape2D:
	if forma == Forma.ANILLO:
		var circulo := CircleShape2D.new()
		circulo.radius = alcance
		return circulo
	var poligono := ConvexPolygonShape2D.new()
	poligono.points = contorno()
	return poligono
