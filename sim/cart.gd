class_name Cart
extends RefCounted
## Charrette d'un port, sur la route qui va de son dépôt, l'entrepôt ou le port, à un
## bâtiment ou à une exploitation. Personne ne la commande.

var id: int
var owner_id: int
var port_id: int
var position: Vector2
## Ressource transportée, une valeur de `Goods`. Visible par tous.
var carried: int = Goods.NONE
## Secondes avant de reprendre le travail après une attaque. Tous voient qu'elle fuit,
## pas pour combien de temps.
var shelter_time: float = 0.0

# Reste chez l'hôte :
## Bout de la route : la place du bâtiment ou du gisement. Le propriétaire connaît celle d'une
## charrette d'exploitation.
var place: Vector2
## Route, du dépôt à cette place. Vide s'il n'y a pas de chemin.
var road: PackedVector2Array = []
## Distance parcourue depuis le dépôt.
var walked: float = 0.0


func is_fleeing() -> bool:
	return shelter_time > 0.0


## Ce qui porte les ressources dans ce camp : ce mot, au pluriel ou non.
static func title(faction: int, is_plural: bool = false) -> String:
	return ("ouistiti" if faction == Faction.ISLANDER else "charrette") + ("s" if is_plural else "")


## Vrai sur la route, où elle peut être attaquée.
func is_outside() -> bool:
	return false


## Elle rentre au plus vite, avec son chargement.
func flee(time: float) -> void:
	shelter_time = time


func _public_data(for_owner: bool) -> Dictionary:
	return {
		"id": id, "owner_id": owner_id, "port_id": port_id, "position": position,
		"carried": carried, "shelter_time": shelter_time if for_owner else signf(shelter_time),
	}


func _read(data: Dictionary) -> void:
	id = data["id"]
	owner_id = data["owner_id"]
	port_id = data["port_id"]
	position = data["position"]
	carried = data["carried"]
	shelter_time = data["shelter_time"]
