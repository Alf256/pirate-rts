class_name FarmCart
extends Cart
## Charrette d'une exploitation : elle prend les cargaisons que ses ouvriers mettent en
## réserve, les porte une à une au dépôt et revient à vide. `ExploitationSystem` la fait travailler.

## `REST` : à vide, elle rentre passer la nuit au dépôt.
enum Step { LOAD, OUT, BACK, REST }

## Ressource de l'exploitation.
var goods: int = Goods.NONE
## Bâtiment qu'elle sert, comme une scierie, ou `Building.NONE` pour un gisement.
var building: int = Building.NONE
var step: Step = Step.LOAD
## Faux s'il n'y a pas de chemin à pied : la cargaison arrive alors sans charrette.
var has_road: bool = false
## Vrai quand elle passe la nuit à l'intérieur du dépôt.
var is_resting: bool = false
## Vrai pendant que les ouvriers préparent une cargaison, et secondes avant la fin. Seul le
## propriétaire le sait.
var is_loading: bool = false
var time_left: float = 0.0
## Vrai si le gibier ou les arbres manquent. Seul le propriétaire le sait.
var is_short: bool = false
## Cargaisons prêtes qui l'attendent dans la réserve. Seul le propriétaire le sait.
var stored: int = 0
## Ouistitis attribués à cette exploitation, chez les Indigènes. Seul le propriétaire le sait.
var hands: int = 0

## Durée entière de cette cargaison. Seul le propriétaire la sait.
var loading_time: float = 0.0

# Reste chez l'hôte :
## Allure pour laquelle `time_left` a été compté (`Troop.pace`).
var loading_pace: float = 1.0
## Arbres que la scierie abat pour cette cargaison, le prochain d'abord.
var trees: PackedInt32Array = []
## Son propriétaire a déjà appris que les arbres manquent.
var has_warned: bool = false


func is_outside() -> bool:
	return has_road and step != Step.LOAD and not is_resting


## Chargée devant un dépôt plein.
func is_waiting() -> bool:
	return step == Step.OUT and walked == 0.0


## Elle retourne à l'exploitation avec ce qu'elle porte.
func flee(time: float) -> void:
	super(time)
	step = Step.BACK


func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = _public_data(for_owner)
	data["goods"] = goods
	data["building"] = building
	data["step"] = step
	data["has_road"] = has_road
	data["is_resting"] = is_resting
	if for_owner:
		data["is_loading"] = is_loading
		data["stored"] = stored
		data["hands"] = hands
		data["place"] = place
		data["time_left"] = time_left
		data["loading_time"] = loading_time
		data["is_short"] = is_short
		data["walked"] = walked
	return data


static func from_dict(data: Dictionary) -> FarmCart:
	var cart := FarmCart.new()
	cart._read(data)
	cart.goods = data["goods"]
	cart.building = data["building"]
	cart.step = data["step"]
	cart.has_road = data["has_road"]
	cart.is_resting = data["is_resting"]
	cart.is_loading = data.get("is_loading", false)
	cart.stored = data.get("stored", 0)
	cart.hands = data.get("hands", 0)
	cart.place = data.get("place", cart.position)
	cart.time_left = data.get("time_left", 0.0)
	cart.loading_time = data.get("loading_time", 0.0)
	cart.is_short = data.get("is_short", false)
	cart.walked = data.get("walked", 1.0)
	return cart
