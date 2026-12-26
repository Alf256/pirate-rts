class_name Porters
extends Cart
## Charrette et ses porteurs, qui font la navette sur la route d'un bâtiment. Ils partent
## chargés du dépôt et reviennent à vide. `RoadSystem` les fait marcher.

enum Step { HOME, OUT, BACK }

## Bâtiment qu'ils servent, une valeur de `Building`.
var building: int = Building.NONE
var step: Step = Step.HOME
## Ce qu'ils doivent apporter, ou ce qui est déjà au bâtiment. Seul le propriétaire le
## connaît.
var cargo: Dictionary[int, int] = {}
var is_delivered: bool = false


## Vrai tant que le bâtiment attend ce chargement.
func is_supplying() -> bool:
	return not cargo.is_empty() and not is_delivered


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


func flee(time: float) -> void:
	super(time)
	if step == Step.OUT:
		step = Step.BACK


## Un adversaire voit la charrette et ce qu'elle porte, pas ce que le bâtiment attend.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = _public_data(for_owner)
	data["building"] = building
	data["step"] = step
	if for_owner:
		data["cargo"] = cargo.duplicate()
		data["is_delivered"] = is_delivered
	return data


static func from_dict(data: Dictionary) -> Porters:
	var porters := Porters.new()
	porters._read(data)
	porters.building = data["building"]
	porters.step = data["step"]
	porters.cargo.assign(data.get("cargo", {}) as Dictionary)
	porters.is_delivered = data.get("is_delivered", false)
	return porters
