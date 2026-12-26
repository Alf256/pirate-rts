class_name Order
extends RefCounted
## Demande d'un joueur. Tous les ordres partagent cette forme, ce qui évite de
## réécrire l'envoi réseau pour chacun : un système définit seulement ses types.

const MAX_SHIPS: int = 64
const MAX_TEXT_LENGTH: int = 100

var type: StringName
var ship_ids: Array[int] = []
## Point visé sur la carte, si l'ordre en demande un.
var target: Vector2 = Vector2.ZERO
## Navire, port ou emplacement visé, si l'ordre en demande un.
var target_id: int = 0
## Une valeur de `Goods`, si l'ordre en demande une. Pour bâtir : les crans dont le
## bâtiment est tourné.
var goods: int = Goods.NONE
## Texte écrit par le joueur, ou nom de ce qu'il choisit dans une liste, si l'ordre en
## demande un.
var text: String = ""


static func create(
	p_type: StringName,
	p_ship_ids: Array[int] = [],
	p_target: Vector2 = Vector2.ZERO,
	p_target_id: int = 0
) -> Order:
	var order := Order.new()
	order.type = p_type
	order.ship_ids = p_ship_ids.duplicate()
	order.target = p_target
	order.target_id = p_target_id
	return order


func to_dict() -> Dictionary:
	return {
		"type": String(type),
		"ship_ids": PackedInt64Array(ship_ids),
		"target": target,
		"target_id": target_id,
		"goods": goods,
		"text": text,
	}


## Renvoie null si les données sont mal formées : elles viennent d'un client,
## l'hôte ne leur fait pas confiance.
static func from_dict(data: Dictionary) -> Order:
	if not (data.get("type") is String and data.get("ship_ids") is PackedInt64Array):
		return null
	if not (data.get("target") is Vector2 and data.get("target_id") is int):
		return null
	if not (data.get("goods") is int and data.get("text") is String):
		return null
	var ids: PackedInt64Array = data["ship_ids"]
	var point: Vector2 = data["target"]
	var written: String = data["text"]
	if ids.size() > MAX_SHIPS or not point.is_finite() or written.length() > MAX_TEXT_LENGTH:
		return null
	var order := Order.new()
	order.type = StringName(data["type"] as String)
	order.ship_ids.assign(Array(ids))
	order.target = point
	order.target_id = data["target_id"]
	order.goods = data["goods"]
	order.text = written
	return order
