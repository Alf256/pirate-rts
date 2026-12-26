class_name NamingSystem
extends GameSystem
## Le propriétaire d'un navire peut le renommer quand il veut.

const RENAME: StringName = &"rename_ship"


static func rename_order(ship_id: int, ship_name: String) -> Order:
	var order: Order = Order.create(RENAME, [ship_id])
	order.text = ship_name
	return order


func order_types() -> Array[StringName]:
	return [RENAME]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Choisissez un seul navire à renommer"
	var ship_name: String = _clean(order.text)
	if ship_name.is_empty():
		return "Le nom du navire ne peut pas être vide"
	if ship_name.length() > state.balance.ship_name_max_length:
		return "Nom trop long : %d caractères au maximum" % state.balance.ship_name_max_length
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.ships[order.ship_ids[0]].ship_name = _clean(order.text)


## Retire les caractères invisibles, qui casseraient l'affichage chez les autres.
func _clean(text: String) -> String:
	var visible: String = RegEx.create_from_string("\\p{C}+").sub(text, "", true)
	return RegEx.create_from_string("^\\p{Z}+|\\p{Z}+$").sub(visible, "", true)
