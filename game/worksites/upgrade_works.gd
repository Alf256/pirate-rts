class_name UpgradeWorks
extends RefCounted
## Les matériaux puis les échafaudages autour d'un ouvrage que l'on améliore. Il garde son modèle,
## et `ConstructionStage` les fait monter. Un bâtiment reprend ceux de son propre chantier, à la
## même place ; une maison, un moulin, une boulangerie et le port ont les leurs (`upgrade_works.js`).

const PORT: PackedScene = preload("res://assets/models/works_port.glb")
## Ceux du village des Indigènes et de son grenier.
const VILLAGE: PackedScene = preload("res://assets/models/islander_works_pueblo.glb")
const GRANARY: PackedScene = preload("res://assets/models/islander_works_storehouse.glb")
## Par niveau de l'ouvrage que l'on améliore.
const HOUSES: Array[PackedScene] = [
	preload("res://assets/models/works_farmhouse_1.glb"),
	preload("res://assets/models/works_farmhouse_2.glb"),
	preload("res://assets/models/works_farmhouse_3.glb"),
	preload("res://assets/models/works_farmhouse_4.glb"),
]
const MILLS: Array[PackedScene] = [
	preload("res://assets/models/works_farm_mill_1.glb"),
	preload("res://assets/models/works_farm_mill_2.glb"),
	preload("res://assets/models/works_farm_mill_3.glb"),
	preload("res://assets/models/works_farm_mill_4.glb"),
]
const BAKERIES: Array[PackedScene] = [
	preload("res://assets/models/works_bakery_1.glb"),
	preload("res://assets/models/works_bakery_2.glb"),
	preload("res://assets/models/works_bakery_3.glb"),
	preload("res://assets/models/works_bakery_4.glb"),
]
## Couches d'un chantier qui entourent l'ouvrage sans en faire partie : la cour et les matériaux,
## puis les échafaudages.
const AROUND: Array[String] = ["stage_1_3", "stage_1_4", "stage_2_4"]
## Le quai d'une aile du port est déjà là.
const QUAY: String = "quay_*"
## La rampe de la cale aussi.
const RAMP: String = "frame_ways"


static func of_port(faction: int) -> Node3D:
	return FactionModels.create(VILLAGE if faction == Faction.ISLANDER else PORT)


static func of_granary() -> Node3D:
	return FactionModels.create(GRANARY)


static func of_house(level: int) -> Node3D:
	return FactionModels.create(HOUSES[level - 1])


static func of_building(building: int, faction: int) -> Node3D:
	var site: Node3D = FactionModels.create(FactionModels.building_site_scene(
		building, Building.style_of(building, faction)
	))
	_surround(site)
	return _around(site)


## `level` : celui qu'elle a déjà. `building` : la scierie ou la cabane de pêcheur, ou NONE.
static func of_extension(
	extension: int, faction: int, goods: int, level: int, building: int = Building.NONE
) -> Node3D:
	if extension == FarmExtension.MILL:
		return FactionModels.create(MILLS[level - 1])
	if extension == FarmExtension.BAKERY:
		return FactionModels.create(BAKERIES[level - 1])
	return _around(ExtensionSites.create(extension, faction, goods, building, level))


## Le chantier n'a d'échafaudages que sur deux façades, que le joueur ne voit pas toujours : les
## mêmes, d'un demi-tour autour du bâtiment, couvrent les deux autres. Ses piquets donnent son milieu.
static func _surround(site: Node3D) -> void:
	for scaffold: Node3D in site.find_children("stage_2_4*", "Node3D", true, false):
		var part: Node3D = scaffold.get_parent()
		var stakes: Array[Node] = part.find_children("stage_1_1*", "Node3D", false, false)
		if stakes.is_empty() or scaffold.name.contains(RAMP):
			continue
		var box := AABB()
		for mesh: MeshInstance3D in stakes[0].find_children("*", "MeshInstance3D", true, false):
			var bounds: AABB = TownLife.within(part, mesh) * mesh.get_aabb()
			box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
		var middle := Vector3(box.get_center().x, 0.0, box.get_center().z)
		var half_turn := Basis(Vector3.UP, PI)
		var other: Node3D = scaffold.duplicate()
		other.name = "%s_back" % scaffold.name
		part.add_child(other)
		other.transform = Transform3D(half_turn, middle - half_turn * middle) * scaffold.transform


static func _around(site: Node3D) -> Node3D:
	for quay: Node in site.find_children(QUAY, "Node3D", true, false):
		quay.free()
	for layer: Node in site.find_children("stage_*", "Node3D", true, false):
		if layer.name.contains(RAMP) or not AROUND.any(func(kept: String) -> bool: return layer.name.begins_with(kept)):
			layer.free()
	return site
