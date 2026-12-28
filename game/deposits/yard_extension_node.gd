class_name YardExtensionNode
extends Node3D
## Ce qui se dresse à côté de la maison d'une exploitation, dans la même clôture : le moulin à
## vent et la boulangerie d'un champ de nourriture, l'indigoterie d'une carrière, le poste
## des coureurs des bois d'un camp de trappeurs. Chaque niveau a son modèle.

## Le guetteur dans la guérite des coureurs des bois, dans le repère du modèle (`runners.js`), et
## de lui à la bouche de son fusil, en unités de carte.
const WATCHMAN := Vector3(2.58, 3.3, -1.26)
const MUZZLE: float = 0.7
## Un seul fusil, et non un rang entier.
const BORE := Vector3(0.08, 0.08, 0.08)

var _extension: int = FarmExtension.NONE
var _faction: int = -1
var _level: int = 0
## Son chantier, tant qu'aucun niveau n'est bâti, ou null.
var _site: Node3D
## Ce qui l'entoure pendant une amélioration, ou null.
var _works: Node3D


## `extension` : une valeur de `FarmExtension`. `yaw` : voir `ExtensionModels.yaw_of`.
func show_extension(extension: int, faction: int, level: int, yaw: float) -> void:
	if faction == _faction and level == _level:
		return
	_extension = extension
	_faction = faction
	_level = level
	_site = null
	_works = null
	rotation.y = yaw
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(FarmhouseModels.yard_scene(extension, faction, level))
	model.scale = Vector3.ONE * ExtensionModels.size_of(_extension)
	add_child(model)
	TownLife.animate(model, faction, ExtensionModels.size_of(_extension))


## Le premier niveau en chantier. `progress` : part du travail déjà faite, de 0 à 1.
func show_site(extension: int, faction: int, yaw: float, progress: float) -> void:
	if _site == null:
		_extension = extension
		rotation.y = yaw
		_site = ExtensionSites.create(extension, faction, Goods.NONE)
		_site.scale = Vector3.ONE * ExtensionModels.size_of(_extension)
		add_child(_site)
	ConstructionStage.show_layers(_site, ConstructionStage.of(progress))


## Les travaux d'une amélioration. `progress` : de 0 à 1, ou -1 sans travaux.
func show_works(progress: float) -> void:
	if progress < 0.0:
		if _works != null:
			_works.queue_free()
			_works = null
		return
	if _works == null:
		_works = UpgradeWorks.of_extension(_extension, _faction, Goods.NONE, _level)
		_works.scale = Vector3.ONE * ExtensionModels.size_of(_extension)
		add_child(_works)
	ConstructionStage.show_layers(_works, ConstructionStage.of(progress))


## La fumée et l'éclair d'un coup de fusil depuis la guérite, vers ce point.
func fire(target: Vector3) -> void:
	var from: Vector3 = global_transform * (WATCHMAN * ExtensionModels.size_of(_extension))
	var direction := Vector3(target.x - from.x, 0.0, target.z - from.z).normalized()
	for scene: PackedScene in [SoldiersNode.MUZZLE_FLASH, SoldiersNode.MUZZLE_SMOKE]:
		var burst: CPUParticles3D = scene.instantiate()
		add_child(burst)
		burst.global_rotation = Vector3(0.0, atan2(-direction.z, direction.x), 0.0)
		burst.global_position = from + direction * MUZZLE
		burst.emission_box_extents = BORE
		burst.finished.connect(burst.queue_free)
		burst.emitting = true


func works() -> Node3D:
	return _works


func site() -> Node3D:
	return _site


func level() -> int:
	return _level
