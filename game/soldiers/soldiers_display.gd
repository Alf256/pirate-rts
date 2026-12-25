class_name SoldiersDisplay
extends Node3D
## Affiche les soldats à terre de la vue reçue. À bord, c'est le navire qui les annonce.

const SOLDIERS_SCENE: PackedScene = preload("res://game/soldiers/soldiers_node.tscn")
const LABEL_SCENE: PackedScene = preload("res://game/soldiers/soldiers_label.tscn")

## Le temps que des soldats tombés disparaissent.
const BURIAL_TIME: float = SoldiersNode.SUNK + 0.5
## Vol d'une balle jusqu'à un navire.
const SHOT_TIME: float = 0.15

## Ce que le modèle tient pour chaque arme.
const STANCES: Dictionary[int, SoldiersNode.Weapon] = {
	SoldiersWeapon.MUSKET: SoldiersNode.Weapon.GUN,
	SoldiersWeapon.GRENADES: SoldiersNode.Weapon.GRENADE,
	SoldiersWeapon.ARQUEBUS: SoldiersNode.Weapon.GUN,
	SoldiersWeapon.SWORD: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.LONG_RIFLE: SoldiersNode.Weapon.GUN,
	SoldiersWeapon.SABRE: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.CANNON: SoldiersNode.Weapon.GUN,
	SoldiersWeapon.PIKE: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.POWDER_BARREL: SoldiersNode.Weapon.BLADE,
}
## Vol d'une grenade.
const THROW_TIME: float = 0.5

## Hauteur des personnages, sous leur étiquette.
const HEIGHT: float = 2.0

var _nodes: Dictionary[int, SoldiersNode] = {}
var _labels: Dictionary[int, Label3D] = {}
var _ground: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	for soldiers_id: int in _nodes.keys():
		if not view.soldiers.has(soldiers_id) or view.soldiers[soldiers_id].is_aboard():
			_nodes[soldiers_id].queue_free()
			_nodes.erase(soldiers_id)
			_labels.erase(soldiers_id)
	for soldiers: Soldiers in view.soldiers.values():
		if soldiers.is_aboard():
			continue
		var place: Vector3 = _place_at(soldiers.position)
		var faction: int = view.players[soldiers.owner_id].faction
		if not _nodes.has(soldiers.id):
			_add(soldiers, place, faction)
		_nodes[soldiers.id].show_place(place)
		_nodes[soldiers.id].show_count(soldiers.count)
		_nodes[soldiers.id].show_weapon(STANCES[soldiers.weapon])
		_labels[soldiers.id].text = Soldiers.describe(
			soldiers.count, faction, soldiers.weapon
		)
		if soldiers.level > 1:
			_labels[soldiers.id].text += "  ·  Niv. %d" % soldiers.level


func show_event(event: MatchEvent) -> void:
	if event.type == LandCombatSystem.FIRED:
		_show_shots(event)
	elif event.type == LandCombatSystem.LOST and event.data["kind"] == LandCombatSystem.Kind.SOLDIERS:
		_show_loss(event)


func _show_shots(event: MatchEvent) -> void:
	var from: Vector2 = event.data["from"]
	var to: Vector2 = event.data["to"]
	var node: SoldiersNode = node_for(event.data["soldiers_id"] as int)
	if node != null:
		node.fire(to - from)
	if event.data["weapon"] == SoldiersWeapon.GRENADES:
		add_child(GrenadeEffect.create(_place_at(to), SoldiersNode.SHOT + THROW_TIME))
	if event.data["at_ship"]:
		add_child(ImpactEffect.create(to, true, SoldiersNode.SHOT + SHOT_TIME))


## La vue ne les contient déjà plus : on montre la chute des derniers.
func _show_loss(event: MatchEvent) -> void:
	var node: SoldiersNode = SOLDIERS_SCENE.instantiate()
	add_child(node)
	node.position = _place_at(event.data["position"] as Vector2)
	node.set_faction(event.data["faction"] as int)
	node.show_weapon(STANCES[event.data["weapon"]])
	node.carry(event.data["weapon"] as int)
	node.show_place(node.position)
	node.show_count(event.data["count"] as int, true)
	node.show_count(0)
	get_tree().create_timer(BURIAL_TIME).timeout.connect(node.queue_free)


func _place_at(point: Vector2) -> Vector3:
	return MapSpace.to_scene(point) + Vector3.UP * maxf(_ground.call(point) as float, 0.0)


## Null s'ils sont à bord ou hors de vue.
func node_for(soldiers_id: int) -> SoldiersNode:
	return _nodes.get(soldiers_id)


func _add(soldiers: Soldiers, place: Vector3, faction: int) -> void:
	var node: SoldiersNode = SOLDIERS_SCENE.instantiate()
	add_child(node)
	node.position = place
	node.set_faction(faction)
	node.carry(soldiers.weapon)
	node.show_count(soldiers.count, true)
	var label: Label3D = LABEL_SCENE.instantiate()
	node.add_child(label)
	SignScale.follow(node, [label], HEIGHT)
	_nodes[soldiers.id] = node
	_labels[soldiers.id] = label
