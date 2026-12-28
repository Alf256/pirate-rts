class_name BarAction
extends RefCounted
## Une action proposée dans le menu du port : ce que montre son bouton et
## l'ordre qu'il donne. Ajouter une action ne demande que d'en créer une de plus.

var key: StringName
var title: String
## Niveau visé, écrit dans un coin de l'image, ou 0.
var level: int = 0
var icon: Texture2D
var effect: String
var price: Dictionary[int, int] = {}
## Ce que l'or remplace dans ce prix, grâce à un hôtel des monnaies.
var replaced: Dictionary[int, int] = {}
## Ce qui manque pour payer.
var lacking: Dictionary[int, int] = {}
## Remplace le prix, par exemple « construit ».
var note: String = ""
## Raison pour laquelle l'action n'est pas possible, ou vide.
var refusal: String = ""
## Vrai si ces travaux se lancent sans tout payer : voir `Credit`.
var is_on_credit: bool = false
var order: Order


static func create(
	p_key: StringName, p_title: String, p_icon: Texture2D, p_effect: String, p_order: Order
) -> BarAction:
	var action := BarAction.new()
	action.key = p_key
	action.title = p_title
	action.icon = p_icon
	action.effect = p_effect
	action.order = p_order
	return action


## Fixe le prix, et refuse l'action si ce port ne peut pas payer. Sans port, ou null, le prix
## est seulement montré : à l'appelant de dire pourquoi l'action est refusée.
## `is_sawmill` : voir `Cost.refusal`.
func ask_price(
	cost: Dictionary[int, int], view: PlayerView, port: Port, is_sawmill: bool = false
) -> void:
	var full_price: Dictionary[int, int] = Cost.for_faction(
		cost, view.players[view.player_id].faction
	)
	price = full_price
	if port == null:
		return
	price = Cost.settled(view.balance(), port, full_price)
	replaced = Cost.missing(port, full_price) if price != full_price else (
		{} as Dictionary[int, int]
	)
	lacking = Cost.missing(port, price)
	refusal = Cost.refusal(view.balance(), port, full_price, is_sawmill)


## Comme `ask_price`, pour des travaux : ils peuvent se lancer à crédit.
func ask_works_price(
	cost: Dictionary[int, int], view: PlayerView, port: Port, is_sawmill: bool = false
) -> void:
	ask_price(cost, view, port, is_sawmill)
	if port == null or refusal.is_empty():
		return
	refusal = Credit.refusal(view.balance(), port, Cost.for_faction(
		cost, view.players[view.player_id].faction
	), is_sawmill)
	is_on_credit = refusal.is_empty()


func description() -> String:
	var full_title: String = title if level == 0 else "%s niv. %d" % [title, level]
	var lines: PackedStringArray = [full_title, effect]
	if not price.is_empty():
		lines.append("Prix : %s" % Cost.text(price))
	if not replaced.is_empty():
		lines.append("L'or remplace %s" % Cost.text(replaced))
	if is_on_credit:
		lines.append("À crédit : %s à payer pendant les travaux" % Cost.text(lacking))
	if not refusal.is_empty():
		lines.append(refusal)
	return "\n".join(lines)
