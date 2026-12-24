class_name ShipCard
extends PanelContainer
## Petite fiche d'un navire, quand plusieurs sont sélectionnés.

var _max_hull: float = Balance.new().max_hull

@onready var _name: Label = %Name
@onready var _hull: ProgressBar = %Hull
@onready var _cargo: TextureRect = %Cargo


func show_ship(ship: Ship) -> void:
	_name.text = ship.ship_name
	tooltip_text = "%s, niveau %d" % [ship.ship_name, ship.level]
	_hull.value = ship.hull / _max_hull
	_cargo.texture = GoodsIcon.TEXTURES[ship.cargo] if ship.has_cargo else null
