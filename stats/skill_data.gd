class_name SkillData

# Definición del árbol de habilidades. "req_level" y "requires" son opcionales.
const ORDER := ["fuerza", "vitalidad", "celeridad", "torbellino"]

const SKILLS := {
	"fuerza": {"nombre": "Fuerza bruta", "desc": "+1 de daño por rango.", "max": 3},
	"vitalidad": {"nombre": "Vitalidad", "desc": "+3 de vida máxima por rango.", "max": 3},
	"celeridad": {"nombre": "Celeridad", "desc": "+10% de velocidad por rango.", "max": 3},
	"torbellino": {"nombre": "Torbellino", "desc": "Especial (clic derecho / Q): golpea a todos los enemigos cercanos.",
		"max": 1, "req_level": 2, "requires": "fuerza"},
}
