class_name NamingSystem
extends GameSystem
## Le propriétaire d'un navire ou d'une colonie peut les renommer quand il veut.

const RENAME: StringName = &"rename_ship"
const RENAME_PORT: StringName = &"rename_port"


static func rename_order(ship_id: int, ship_name: String) -> Order:
	var order: Order = Order.create(RENAME, [ship_id])
	order.text = ship_name
	return order


static func rename_port_order(port_id: int, port_name: String) -> Order:
	var order: Order = Order.create(RENAME_PORT, [], Vector2.ZERO, port_id)
	order.text = port_name
	return order


func order_types() -> Array[StringName]:
	return [RENAME, RENAME_PORT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.type == RENAME_PORT:
		var port: Port = state.ports.get(order.target_id)
		if port == null or port.owner_id != player_id:
			return "Ce port n'est pas à vous"
		return _refusal_of(order.text, "de la colonie", state.balance.port_name_max_length)
	if order.ship_ids.size() != 1:
		return "Choisissez un seul navire à renommer"
	return _refusal_of(order.text, "du navire", state.balance.ship_name_max_length)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	if order.type == RENAME_PORT:
		state.ports[order.target_id].port_name = _clean(order.text)
	else:
		state.ships[order.ship_ids[0]].ship_name = _clean(order.text)


func _refusal_of(text: String, owner: String, max_length: int) -> String:
	var written: String = _clean(text)
	if written.is_empty():
		return "Le nom %s ne peut pas être vide" % owner
	if written.length() > max_length:
		return "Nom trop long : %d caractères au maximum" % max_length
	return ""


## Retire les caractères invisibles, qui casseraient l'affichage chez les autres.
func _clean(text: String) -> String:
	var visible: String = RegEx.create_from_string("\\p{C}+").sub(text, "", true)
	return RegEx.create_from_string("^\\p{Z}+|\\p{Z}+$").sub(visible, "", true)
