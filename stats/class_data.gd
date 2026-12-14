class_name ClassData

# Clases al estilo D&D: atributos iniciales, dado de golpe, atributo con el que se ataca
# y atributos que suben cada 2 niveles.
const CLASSES := {
	"guerrero": {
		"attrs": {"str": 15, "dex": 12, "con": 14, "int": 8, "wis": 10, "cha": 10},
		"hit_die": 10, "attack_attr": "str", "growth": ["str", "con"],
	},
	"mago": {
		"attrs": {"str": 8, "dex": 12, "con": 12, "int": 15, "wis": 13, "cha": 10},
		"hit_die": 6, "attack_attr": "int", "growth": ["int", "wis"],
	},
	"picaro": {
		"attrs": {"str": 10, "dex": 15, "con": 12, "int": 12, "wis": 10, "cha": 13},
		"hit_die": 8, "attack_attr": "dex", "growth": ["dex", "cha"],
	},
}
