class_name Porters
extends RefCounted
## Deux porteurs qui font la navette sur la route d'un bâtiment. Ils partent chargés du
## dépôt, l'entrepôt ou le port, et reviennent les mains vides. Ce ne sont pas des colons
## du joueur : personne ne les commande. `RoadSystem` les fait marcher.

enum Step { HOME, OUT, BACK }

const COUNT: int = 2

var id: int
var owner_id: int
var port_id: int
## Bâtiment qu'ils servent, une valeur de `Building`.
var building: int = Building.NONE
var position: Vector2
var step: Step = Step.HOME
## Ce qu'ils doivent apporter, ou ce qui est déjà au bâtiment. Seul le propriétaire le
## connaît.
var cargo: Dictionary[int, int] = {}
var is_delivered: bool = false
## Ressource sur leur dos, une valeur de `Goods`. Visible par tous.
var carried: int = Goods.NONE
## Secondes avant de reprendre le travail après une attaque. Tous voient qu'ils fuient,
## pas pour combien de temps.
var shelter_time: float = 0.0

# Reste chez l'hôte :
## Place du bâtiment.
var place: Vector2
## Route, du dépôt au bâtiment. Vide s'il n'y a pas de chemin.
var road: PackedVector2Array = []
## Distance parcourue depuis le dépôt.
var walked: float = 0.0


## Vrai tant que le bâtiment attend ce chargement.
func is_supplying() -> bool:
	return not cargo.is_empty() and not is_delivered


func is_fleeing() -> bool:
	return shelter_time > 0.0


## Au dépôt, ils sont à l'intérieur.
func is_outside() -> bool:
	return step != Step.HOME


## Le bâtiment a tout utilisé, ou n'en veut plus.
func unload() -> void:
	cargo.clear()
	is_delivered = false
	if step == Step.OUT:
		step = Step.BACK
	carried = Goods.NONE


## Ils rentrent en courant, avec leur chargement.
func flee(time: float) -> void:
	shelter_time = time
	if step == Step.OUT:
		step = Step.BACK


## Un adversaire voit les porteurs et ce qu'ils portent, pas ce que le bâtiment attend.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "port_id": port_id, "building": building,
		"position": position, "step": step, "carried": carried,
		"shelter_time": shelter_time if for_owner else signf(shelter_time),
	}
	if for_owner:
		data["cargo"] = cargo.duplicate()
		data["is_delivered"] = is_delivered
	return data


static func from_dict(data: Dictionary) -> Porters:
	var porters := Porters.new()
	porters.id = data["id"]
	porters.owner_id = data["owner_id"]
	porters.port_id = data["port_id"]
	porters.building = data["building"]
	porters.position = data["position"]
	porters.step = data["step"]
	porters.carried = data["carried"]
	porters.shelter_time = data["shelter_time"]
	porters.cargo.assign(data.get("cargo", {}) as Dictionary)
	porters.is_delivered = data.get("is_delivered", false)
	return porters
