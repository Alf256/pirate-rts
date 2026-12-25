class_name ShipCard
extends PanelContainer
## Petite fiche d'un navire, quand plusieurs sont sélectionnés.

@onready var _name: Label = %Name
@onready var _hull: ProgressBar = %Hull
@onready var _cargo: TextureRect = %Cargo


func show_ship(ship: Ship, balance: Balance) -> void:
	_name.text = ship.ship_name
	tooltip_text = "%s, %s de niveau %d" % [
		ship.ship_name, ShipType.NAMES[ship.type].to_lower(), ship.level
	]
	_hull.value = ship.hull / balance.max_hull_of(ship.type)
	_cargo.texture = GoodsIcon.TEXTURES[ship.cargo] if ship.has_cargo else null
