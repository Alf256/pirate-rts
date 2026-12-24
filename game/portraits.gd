class_name Portraits
extends RefCounted
## Images de la barre de commande : portraits tirés des planches de `docs/style`, et
## actions photographiées d'après leurs modèles.

const SHIPS: Dictionary[int, Texture2D] = {
	Faction.ENGLISH: preload("res://assets/hud/portraits/ship_english.jpg"),
	Faction.FRENCH: preload("res://assets/hud/portraits/ship_french.jpg"),
	Faction.SPANISH: preload("res://assets/hud/portraits/ship_spanish.jpg"),
	Faction.PIRATE: preload("res://assets/hud/portraits/ship_pirate.jpg"),
}
const PORTS: Dictionary[int, Texture2D] = {
	Faction.ENGLISH: preload("res://assets/hud/portraits/port_english.jpg"),
	Faction.FRENCH: preload("res://assets/hud/portraits/port_french.jpg"),
	Faction.SPANISH: preload("res://assets/hud/portraits/port_spanish.jpg"),
	Faction.PIRATE: preload("res://assets/hud/portraits/port_pirate.jpg"),
}
const CLEARING: Texture2D = preload("res://assets/hud/actions/clearing.png")
const BUILDINGS: Dictionary[int, Dictionary] = {
	Building.WAREHOUSE: {
		Faction.ENGLISH: preload("res://assets/hud/actions/warehouse_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/warehouse_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/warehouse_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/warehouse_pirate.png"),
	},
	Building.SHIPYARD: {
		Faction.ENGLISH: preload("res://assets/hud/actions/shipyard_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/shipyard_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/shipyard_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/shipyard_pirate.png"),
	},
	Building.TOWER: {
		Faction.ENGLISH: preload("res://assets/hud/actions/tower_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/tower_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/tower_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/tower_pirate.png"),
	},
	Building.HOUSE: {
		Faction.ENGLISH: preload("res://assets/hud/actions/house_english.png"),
		Faction.FRENCH: preload("res://assets/hud/actions/house_french.png"),
		Faction.SPANISH: preload("res://assets/hud/actions/house_spanish.png"),
		Faction.PIRATE: preload("res://assets/hud/actions/house_pirate.png"),
	},
}
