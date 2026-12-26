class_name PortExtension
extends RefCounted
## Bâtiments qui agrandissent le port au lieu de se poser en ville : chacun est une aile de
## son quai (`PortWing`). La place dépend seulement de la côte : la même chez tous les joueurs,
## elle reste libre jusqu'aux travaux.

const ALL: Array[int] = [Building.WAREHOUSE, Building.SHIPYARD]


static func is_extension(building: int) -> bool:
	return building in ALL


## Où ce port reçoit cette extension.
static func place_of(map: SeaMap, port: Vector2, building: int) -> Vector2:
	return map.port_plan(port).wings[building].heart()


## L'aile bâtie à cette place : celle du port voisin.
static func wing_at(map: SeaMap, building: int, place: Vector2) -> PortWing:
	return map.port_plan_near(place).wings[building]
