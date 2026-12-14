class_name QuestData

# "giver" = quién da la misión; "requires" = misión que debe estar terminada antes.
# "target" se compara con el tipo de enemigo abatido: "enemy" cuenta a todos, "goblin"/"wraith"/"guardian" solo a su tipo.
const QUESTS := {
	"limpiar_bosque": {
		"nombre": "Alimañas del bosque",
		"giver": "Aldeano",
		"target": "enemy",
		"count": 5,
		"reward_xp": 60,
		"reward_points": 1,
		"reward_items": {"pocion_vida": 2, "espada_acero": 1},
		"reward_gold": 25,
		"dialogo": {
			"none": ["¡Viajero! Unas alimañas infestan el Bosque Susurrante, al este.",
				"Derrota a 5 de ellas y te recompensaré."],
			"ready": ["¡Lo lograste! El pueblo te lo agradece.", "Toma tu recompensa."],
			"done": ["Gracias de nuevo. Habla con la Capitana Brisa, junto a la mazmorra: te necesita."],
		},
	},
	"espectros": {
		"nombre": "Espectros de la mazmorra",
		"giver": "Capitana Brisa",
		"requires": "limpiar_bosque",
		"target": "wraith",
		"count": 4,
		"reward_xp": 140,
		"reward_points": 1,
		"reward_items": {"cota_cuero": 1, "pocion_vida": 3},
		"reward_gold": 40,
		"dialogo": {
			"locked": ["Soy la Capitana Brisa. Vigilo esta mazmorra.",
				"Ahora no tengo nada para ti. Ayuda primero al aldeano del pueblo."],
			"none": ["Bien, eres el viajero del que hablan. Soy la Capitana Brisa.",
				"Espectros rondan dentro de la mazmorra. Elimina a 4 y te daré armadura.",
				"Después de eso, solo quedará el Guardián en su cámara."],
			"ready": ["¡Los espectros han caído! Buen trabajo.", "Toma esta armadura. Te hará falta contra el Guardián."],
			"done": ["El Guardián espera tras la última puerta. Que la suerte te acompañe."],
		},
	},
	"cazador_goblins": {
		"nombre": "Plaga de goblins",
		"giver": "Mercader Tomás",
		"requires": "limpiar_bosque",
		"target": "goblin",
		"count": 8,
		"reward_xp": 110,
		"reward_points": 1,
		"reward_items": {"botas_viento": 1, "pocion_vida": 2},
		"reward_gold": 60,
		"dialogo": {
			"locked": ["Soy Tomás, el mercader. Mis caravanas no pasan por el bosque.",
				"Cuando el pueblo esté a salvo de las alimañas, hablaremos. Mientras, mira mis mercancías."],
			"none": ["¡Por fin alguien que sabe manejar la espada! Soy Tomás, el mercader.",
				"Los goblins asaltan mis caravanas en el bosque. Derrota a 8 y te pagaré bien: oro y unas botas especiales.",
				"Y con el oro que consigas, puedes comprarme pociones y equipo."],
			"ready": ["¡Los caminos están libres otra vez! Eres un tesoro.", "Aquí tienes tu paga y las Botas del viento."],
			"done": ["Gracias de nuevo. Mis puertas están abiertas siempre que quieras comprar."],
		},
	},
}
