class_name ShipNames
extends RefCounted
## Noms donnés aux navires neufs, propres à chaque civilisation.

const BY_FACTION: Dictionary[int, Array] = {
	Faction.ENGLISH: [
		"Bold Heron", "Copper Rose", "Silver Lark", "Lady Winifred", "Northern Oak",
		"Merry Thistle", "Swift Otter", "Morning Tide", "Old Barnaby", "Clever Fox",
		"Amber Crown", "Gentle Gale", "Brave Marigold", "White Cliff", "Lucky Penny",
	],
	Faction.FRENCH: [
		"La Belle Aurore", "Le Goéland", "La Marjolaine", "Le Vaillant", "L'Alizé",
		"La Demoiselle", "Le Grand Cerf", "La Fleur de Sel", "Le Malouin", "L'Obstinée",
		"La Bonne Étoile", "Le Mistral", "La Tourterelle", "Le Roi Renard", "L'Hirondelle",
	],
	Faction.SPANISH: [
		"La Paloma", "El Halcón", "Santa Lucía", "La Gitana", "El Valiente",
		"Estrella del Sur", "San Telmo", "La Golondrina", "El Toro Bravo", "Rosa de Cádiz",
		"La Sirena", "Viento Dorado", "El Jaguar", "Luna de Plata", "La Castellana",
	],
	Faction.PIRATE: [
		"La Gueuse", "Le Rat Doré", "La Veuve Joyeuse", "Le Requin Borgne", "La Teigne",
		"Le Dernier Rire", "La Murène", "Le Sans-Pitié", "La Vipère", "Le Pendu Bavard",
		"La Mauvaise Foi", "Le Corbeau Ivre", "La Tempête", "Le Diable Boiteux", "La Griffe",
	],
	Faction.ISLANDER: [
		"Pluma Roja", "Hija del Sol", "Pez Volador", "La Tortuga Sabia", "Viento Tibio",
		"Ala de Loro", "La Raya", "Espuma Blanca", "El Colibrí", "Ola Mansa",
		"La Garza", "Cola de Delfín", "Hoja de Palma", "El Cangrejo", "Luna Nueva",
	],
}


## Nom au hasard, encore libre dans la partie si possible : une liste suivie dans
## l'ordre dirait combien de navires un adversaire a déjà construits.
static func pick(faction: int, taken: Array[String]) -> String:
	var names: Array = BY_FACTION[faction]
	var free: Array = names.filter(func(name: String) -> bool: return not taken.has(name))
	return free.pick_random() if not free.is_empty() else names.pick_random()
