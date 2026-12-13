extends Node
## Datos fijos del juego: rutas, cláusulas y colores.
## Para balancear el juego, casi todo se ajusta aquí sin tocar la lógica.

# Rutas de escenas (cambiar aquí si se mueven archivos)
const ESCENA_BATALLA := "res://escenas/batalla.tscn"
const ESCENA_FINAL := "res://escenas/final.tscn"
const NIVEL_1 := "res://escenas/niveles/nivel1_taller.tscn"
const NIVEL_2 := "res://escenas/niveles/nivel2_cantera.tscn"
const NIVEL_3 := "res://escenas/niveles/nivel3_criptas.tscn"
const NIVEL_4 := "res://escenas/niveles/nivel4_atrio.tscn"
const SOSPECHA_POR_PATRULLA := 8

# ---------------- Ataques ----------------
# "defensas": multiplicador de cada defensa. 0.0 = esquiva (+ turno libre), 0.5 = mitad, 1.0 = completo.
# Daños posibles: "dano" (Vida), "alma" (Alma que quita), "sospecha" (Sospecha que sube).
const DEF_LATIGO := {"Agacharse": 0.0, "Resistir": 0.5, "Saltar": 1.0}
const DEF_IMPULSO := {"Rodar a un lado": 0.0, "Resistir": 0.5, "Agacharse": 1.0}
const DEF_PEZUNAS := {"Saltar": 0.0, "Resistir": 0.5, "Rodar a un lado": 1.0}

const ATAQUES := {
	"mordida": {"aviso": "Toma impulso…", "nombre": "Mordida", "dano": 18, "defensas": DEF_IMPULSO},
	"coletazo": {"aviso": "Golpea el suelo con sus pezuñas…", "nombre": "Coletazo", "dano": 18, "defensas": DEF_PEZUNAS},
	"latigazo": {"aviso": "Levanta el látigo…", "nombre": "Latigazo", "dano": 20, "defensas": DEF_LATIGO},
	"embestida": {"aviso": "Toma impulso…", "nombre": "Embestida", "dano": 30, "defensas": DEF_IMPULSO},
	"pisoton": {"aviso": "Golpea el suelo con sus pezuñas…", "nombre": "Pisotón", "dano": 25, "defensas": DEF_PEZUNAS},
	"bajo_piedra": {"aviso": "Camina bajo una piedra colgante y levanta el látigo…", "nombre": "Latigazo", "dano": 20,
		"defensas": DEF_LATIGO, "especial": "bajo_piedra"},
	# Diablo
	"fuego": {"aviso": "Sus manos se encienden…", "nombre": "Fuego", "dano": 25, "defensas": DEF_IMPULSO},
	"susurro": {"aviso": "Se inclina hacia tu oído…", "nombre": "Susurro", "alma": 10, "defensas": DEF_PEZUNAS},
	"mirada": {"aviso": "Sus ojos buscan dentro de ti…", "nombre": "Mirada", "sospecha": 15, "defensas": DEF_LATIGO},
}

# ---------------- Cláusulas del contrato ----------------
# Se usan en la pelea final con "Citar cláusula".
const CLAUSULA_TODA_PIEDRA := "TODA piedra debe estar en su lugar"
const CLAUSULA_PRIMER_RAYO := "…al primer rayo del sol"
const CLAUSULA_SI_Y_SOLO_SI := "Si y solo si se cumple todo"
const PISTA_OBRERO := "El de la capa negra le teme a su propia palabra"

# Frases del Diablo y la cláusula que las desarma.
const FRASES_LUCIFER := [
	{"frase": "La obra está completa.", "clausula": CLAUSULA_TODA_PIEDRA},
	{"frase": "El plazo ya terminó. Es hora de pagar.", "clausula": CLAUSULA_PRIMER_RAYO},
	{"frase": "Firmaste. Tu alma ya es mía, falte lo que falte.", "clausula": CLAUSULA_SI_Y_SOLO_SI},
	{"frase": "Puedo cambiar el trato cuando se me antoje.", "clausula": PISTA_OBRERO},
	{"frase": "Una piedra más, una menos… nadie lo notará.", "clausula": CLAUSULA_TODA_PIEDRA},
	{"frase": "Mira el cielo. Ya amanece en mi infierno.", "clausula": CLAUSULA_PRIMER_RAYO},
]

# ---------------- Enemigos ----------------
# tipo: "normal" (bajar Voluntad), "capataz" (tirarle 3 piedras), "alma" (calmarla hablando),
#       "lucifer" (aguantar 6 campanadas).
const ENEMIGOS := {
	"cargador": {
		"tipo": "normal", "nombre": "Demonio cargador", "voluntad": 40,
		"ataques": ["mordida", "coletazo"], "color": Color(0.55, 0.12, 0.1),
		"intro": "¡Un demonio cargador suelta su piedra y te mira!",
	},
	"latigo": {
		"tipo": "normal", "nombre": "Vigía con látigo", "voluntad": 40,
		"ataques": ["latigazo", "coletazo"], "color": Color(0.55, 0.12, 0.1),
		"intro": "¡Un vigía con látigo te cierra el paso!",
	},
	"capataz": {
		"tipo": "capataz", "nombre": "El Capataz", "piedras": 3,
		"ataques": ["latigazo", "embestida", "pisoton"], "color": Color(0.5, 0.06, 0.05),
		"intro": "El Capataz hace sonar sus cadenas. La piedra marcada cuelga sobre la arena.",
	},
	"alma": {
		"tipo": "alma", "nombre": "Alma en pena", "calma": 2, "dano_lamento": 25,
		"color": Color(0.55, 0.7, 0.9),
		"intro": "Un alma en pena te rodea. El frío te muerde los huesos.",
		"lamentos": [
			{"texto": "¿Por qué… por qué firmé…?",
				"opciones": ["Porque estabas desesperado, como yo.", "Porque fuiste un tonto.", "No me importa."], "correcta": 0},
			{"texto": "Me prometió riquezas… y me dejó aquí, en la oscuridad.",
				"opciones": ["Te lo merecías.", "Te engañó. No fue tu culpa.", "Déjame pasar."], "correcta": 1},
			{"texto": "¿Tú también vienes a cargar piedras para él?",
				"opciones": ["Sí, soy su sirviente.", "Vete, espíritu.", "No. Voy a romper el pacto. Por ti también."], "correcta": 2},
			{"texto": "¿Pitak kanki?… ¿Quién eres, que vienes con vida?",
				"opciones": ["Un hermano. No vengo a hacerte daño.", "Tu peor pesadilla.", "Nadie que te importe."], "correcta": 0},
			{"texto": "Nadie reza por nosotros…",
				"opciones": ["Yo rezaré por ti.", "Los muertos no necesitan rezos.", "Cállate."], "correcta": 0},
		],
	},
	"lucifer": {
		"tipo": "lucifer", "nombre": "Diablo", "campanadas": 6,
		"ataques": ["fuego", "susurro", "mirada", "fuego", "mirada", "fuego"], "color": Color(0.3, 0.04, 0.07),
		"intro": "«Basta de juegos. Te llevaré antes de que salga el sol.»",
	},
}

# Paleta de retratos.
const PERSONAJES := {
	"Cantuña": Color(0.75, 0.55, 0.3),
	"Fraile": Color(0.45, 0.35, 0.25),
	"Hombre elegante": Color(0.15, 0.1, 0.12),
	"Diablo": Color(0.6, 0.05, 0.05),
	"Obrero": Color(0.5, 0.45, 0.4),
	"Alma en pena": Color(0.55, 0.7, 0.9),
	"Escribano": Color(0.3, 0.25, 0.35),
	"Capataz": Color(0.5, 0.06, 0.05),
	"": Color(0.2, 0.2, 0.25),
}
