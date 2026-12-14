class_name ItemData

const SLOTS := ["arma", "armadura"]
const SLOT_NAMES := {"arma": "Arma", "armadura": "Armadura"}

const ITEMS := {
	"pocion_vida": {"nombre": "Poción de vida", "heal": 5, "color": Color(1.0, 0.3, 0.4)},
	"espada_oxidada": {"nombre": "Espada oxidada", "slot": "arma", "damage": 1, "color": Color(0.7, 0.6, 0.5)},
	"espada_acero": {"nombre": "Espada de acero", "slot": "arma", "damage": 2, "color": Color(0.8, 0.85, 0.95)},
	"hacha_guardian": {"nombre": "Hacha del Guardián", "slot": "arma", "damage": 4, "color": Color(0.8, 0.4, 1.0)},
	"cota_cuero": {"nombre": "Cota de cuero", "slot": "armadura", "health": 3, "color": Color(0.6, 0.4, 0.25)},
	"botas_viento": {"nombre": "Botas del viento", "slot": "armadura", "speed": 0.15, "color": Color(0.4, 0.9, 0.9)},
}

# Precio de compra en la tienda del Mercader (oro).
const PRICES := {
	"pocion_vida": 12, "espada_acero": 70, "cota_cuero": 55, "botas_viento": 90,
}

# Posibles botines de los enemigos (se prueba en orden; el primero que sale, cae).
const DROPS := [
	{"id": "pocion_vida", "chance": 0.25},
	{"id": "espada_acero", "chance": 0.04},
	{"id": "cota_cuero", "chance": 0.04},
	{"id": "botas_viento", "chance": 0.03},
]

static func describe(id: String) -> String:
	var d: Dictionary = ITEMS[id]
	var parts := PackedStringArray()
	if d.has("heal"):
		parts.append("cura %d" % d["heal"])
	if d.has("damage"):
		parts.append("+%d daño" % d["damage"])
	if d.has("health"):
		parts.append("+%d vida" % d["health"])
	if d.has("speed"):
		parts.append("+%d%% velocidad" % roundi(d["speed"] * 100.0))
	return ", ".join(parts)
