class_name SiteCart
extends Cart
## Charrette de chantier : elle porte une ressource du dépôt à des travaux de son port, puis
## revient à vide. Tous les travaux du port se partagent les mêmes charrettes.
## `WorksiteSystem` les envoie.

enum Step { HOME, OUT, BACK }

var step: Step = Step.HOME
## Travaux qu'elle sert. Seul le propriétaire les connaît.
var site_id: int = 0


## Au dépôt, elle est à l'intérieur.
func is_outside() -> bool:
	return step != Step.HOME


## Elle rapporte son chargement au dépôt : les travaux l'attendent.
func flee(time: float) -> void:
	super(time)
	step = Step.BACK


func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = _public_data(for_owner)
	data["step"] = step
	if for_owner:
		data["site_id"] = site_id
	return data


static func from_dict(data: Dictionary) -> SiteCart:
	var cart := SiteCart.new()
	cart._read(data)
	cart.step = data["step"]
	cart.site_id = data.get("site_id", 0)
	return cart
