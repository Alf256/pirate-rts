class_name Gunner
extends Node3D
## Canonnier d'un port, à la culasse de son canon. Chez les Français, un servant de l'unité de
## canonniers ; ailleurs, un soldat du camp sans son arme. Il abaisse son boutefeu quand le coup part.

## Sa place à côté du canon, dans l'unité du modèle qui le porte.
const PLACE := Vector3(-0.5, 0.0, 0.42)
## Rang du boutefeu dans `gunners.glb`, et numéro du membre qui le tient dans `soldiers.gdshader`.
const CHIEF: int = 0
const TOOL_LIMB: int = 7
## Positions dans `soldiers.gdshader` : mains vides, puis outil en main.
const BARE: int = 4
const HOLDING: int = 1
## Rang de simples soldats dans une troupe, et des servants dans `gunners.glb`.
const PRIVATES: Array[int] = [0, 2, 4]
const SERVANTS: Array[int] = [1, 2, 3]
const RHYTHM_GAP: float = 1.7
const STEPS_PER_SECOND: float = 1.8

# Le geste, en secondes après le coup.
const LOWERED: float = 0.08
const RAISING: float = 0.7
const AT_EASE: float = 1.3

static var _linstock: ArrayMesh

var _time: float = 0.0
var _shot: float = INF
var _parts: Array[MeshInstance3D] = []


## `rank` : son rang dans la batterie, pour que deux voisins diffèrent. `size` : l'échelle du modèle.
static func create(faction: int, rank: int, size: float) -> Gunner:
	var gunner := Gunner.new()
	gunner.position = PLACE
	gunner.scale = Vector3.ONE * ModelScale.SOLDIER / size
	var is_french: bool = faction == Faction.FRENCH
	var squad: Node3D = FactionModels.create(
		FactionModels.SPECIALISTS[SoldiersWeapon.CANNON] if is_french else FactionModels.SOLDIERS[FactionLook.of(faction)]
	)
	var men: Array[Node] = squad.find_children("*", "MeshInstance3D", true, false)
	var ranks: Array[int] = SERVANTS if is_french else PRIVATES
	gunner._take(men[ranks[rank % ranks.size()]] as MeshInstance3D, BARE, rank)
	squad.free()
	var crew: Node3D = FactionModels.create(FactionModels.SPECIALISTS[SoldiersWeapon.CANNON])
	var chief: MeshInstance3D = crew.find_children("*", "MeshInstance3D", true, false)[CHIEF]
	var material: Material = chief.get_active_material(0)
	if _linstock == null:
		_linstock = _tool_of(chief.mesh)
	chief.mesh = _linstock
	chief.set_surface_override_material(0, material)
	gunner._take(chief, HOLDING, rank)
	crew.free()
	return gunner


func fire() -> void:
	_shot = 0.0


func _process(delta: float) -> void:
	_time += delta
	_shot += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	visible = camera == null or camera.size < TownLife.FARTHEST_ZOOM
	if not visible:
		return
	var aim: float = 1.0 - smoothstep(RAISING, AT_EASE, _shot)
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter(&"phase", _time * STEPS_PER_SECOND * PI)
		part.set_instance_shader_parameter(&"aim", aim)
		part.set_instance_shader_parameter(&"strike", smoothstep(0.0, LOWERED, _shot) * aim)


func _take(part: MeshInstance3D, stance: int, rank: int) -> void:
	part.owner = null
	part.get_parent().remove_child(part)
	part.transform = Transform3D.IDENTITY
	part.set_instance_shader_parameter(&"stance", stance)
	part.set_instance_shader_parameter(&"rhythm", rank * RHYTHM_GAP)
	add_child(part)
	_parts.append(part)


## Les seules faces de l'outil que ce personnage tient.
static func _tool_of(mesh: Mesh) -> ArrayMesh:
	var data := MeshDataTool.new()
	var whole := ArrayMesh.new()
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
	data.create_from_surface(whole, 0)
	var arrays: Array = whole.surface_get_arrays(0)
	var kept: PackedInt32Array = []
	for face: int in data.get_face_count():
		if floori(data.get_vertex_uv2(data.get_face_vertex(face, 0)).y + 0.001) == TOOL_LIMB:
			for corner: int in 3:
				kept.append(data.get_face_vertex(face, corner))
	arrays[Mesh.ARRAY_INDEX] = kept
	var tool_mesh := ArrayMesh.new()
	tool_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return tool_mesh
