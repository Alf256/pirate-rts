class_name PortExtension
extends RefCounted
## Bâtiments qui agrandissent le port au lieu de se poser en ville. L'entrepôt et le chantier
## naval sont des ailes de son quai (`PortWing`), le Fort entoure le port de murs. La place
## dépend seulement de la côte : la même chez tous les joueurs, elle reste libre jusqu'aux
## travaux.

const ALL: Array[int] = [Building.WAREHOUSE, Building.SHIPYARD, Building.FORT]


static func is_extension(building: int) -> bool:
	return building in ALL


## Où ce port reçoit cette extension.
static func place_of(map: SeaMap, port: Vector2, building: int) -> Vector2:
	var plan: PortPlan = map.port_plan(port)
	return plan.citadel() if building == Building.FORT else plan.wings[building].heart()


## L'aile bâtie à cette place : celle du port voisin. Null pour les autres bâtiments.
static func wing_at(map: SeaMap, building: int, place: Vector2) -> PortWing:
	return map.port_plan_near(place).wings.get(building)
