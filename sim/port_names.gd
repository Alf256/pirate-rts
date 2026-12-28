class_name PortNames
extends RefCounted
## Noms donnés aux colonies, propres à chaque civilisation : des lieux des Caraïbes d'autrefois
## ou des noms inventés, jamais ceux d'un autre jeu.

const BY_FACTION: Dictionary[int, Array] = {
	Faction.ENGLISH: [
		"Port Amberley", "Fort Hanley", "Bristol Cove", "Heron's Landing", "New Selby",
		"Port Wexcombe", "Turtle Haven", "Kingsmead", "Rosewater", "Palmetto Point",
		"Saint Edmund", "Port Hollis", "Windward", "Copper Bay", "Old Harbour",
	],
	Faction.FRENCH: [
		"Port-Margot", "Petit-Goâve", "Fort-Dauphin", "Basse-Terre", "Léogâne",
		"Sainte-Aurore", "L'Anse-aux-Palmes", "Port-Saint-Louis", "Belle-Rade", "Cap-Tiburon",
		"La Grande-Saline", "Rivière-Salée", "Port-Royal-des-Îles", "Saint-Malo-du-Sud",
		"Les Trois-Mornes",
	],
	Faction.SPANISH: [
		"Santa Marta", "Río Hacha", "Puerto Bello", "Cumaná", "San Lorenzo",
		"Nueva Cádiz", "Santa Inés", "Puerto Real", "La Candelaria", "Villa del Mar",
		"San Telmo", "Puerto de Plata", "Santiago del Sol", "Monte Cristi", "Bahía Honda",
	],
	Faction.PIRATE: [
		"L'Anse-au-Rhum", "Trou-du-Diable", "La Potence", "Crique-du-Pendu", "Le Repaire",
		"Baie-des-Naufragés", "Port-Canaille", "La Caye-aux-Rats", "Le Coupe-Gorge",
		"L'Îlet-du-Borgne", "Mouille-Sabre", "La Fosse-aux-Loups", "Le Perchoir",
		"Cap-Sans-Loi", "Le Dernier-Verre",
	],
	Faction.ISLANDER: [
		"Aldea del Sol", "Pueblo Verde", "Las Tres Chozas", "Pueblo del Mango", "Agua Clara",
		"El Palmar Viejo", "Playa Tranquila", "La Ceiba Grande", "Pueblo del Colibrí",
		"Los Cocoteros", "Laguna Azul", "Pueblo de la Luna", "El Buen Fuego", "Piedra Tibia",
		"Pueblo del Loro",
	],
}


## Nom au hasard, que ne porte aucune colonie de la partie tant qu'il en reste.
static func pick(faction: int, taken: Array[String]) -> String:
	var names: Array = BY_FACTION[faction]
	var free: Array = names.filter(func(name: String) -> bool: return not taken.has(name))
	return free.pick_random() if not free.is_empty() else names.pick_random()
