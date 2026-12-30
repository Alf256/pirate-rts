class_name AnimalGroup
extends MultiMeshInstance3D
## Animaux d'une même espèce qui vivent ensemble. Leur place ne dépend que de la
## carte et du temps : elle ne dit rien d'un navire caché.

const SHADER: Shader = preload("res://game/wildlife/animal.gdshader")
const CARTOON_SHADER: Shader = preload("res://game/wildlife/cartoon_animal.gdshader")
## Matière des animaux dessinés (`cartoon_animals.py`).
const CARTOON_MATERIAL: String = "toon_animal"
## Reflet du soleil sur leur dos : celui des bâtiments jaunirait les peaux sombres.
const CARTOON_GLEAM: Color = Color(0.94, 0.94, 0.94)
const SURFACE_DETAIL: TextureLayered = preload("res://assets/models/surface_detail.webp")
## Grain de peau des animaux marins, au lieu de la fourrure (surface_detail.gdshaderinc).
const SKIN: float = 8.0
## Une image plus large est peinte pour l'animal : ce n'est pas une palette.
const WIDEST_PALETTE: int = 128

## Le bord du brouillard ondule d'autant.
const FOG_EDGE: float = 6.0

var _time: float = 0.0
var _spray: SeaSpray
## Dit si le joueur voit un point de la carte. Vide : on les montre partout.
var _sight: Callable


## `reach` : distance maximale entre un animal et le milieu du groupe.
func gather(model: PackedScene, count: int, reach: float, motion: Dictionary[StringName, float]) -> void:
	var material := ShaderMaterial.new()
	material_override = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.instance_count = count
	dress(model)
	for parameter: StringName in motion:
		material.set_shader_parameter(parameter, motion[parameter])
	var area := AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	custom_aabb = area
	# Un groupe hors de l'écran ne coûte rien.
	var notifier := VisibleOnScreenNotifier3D.new()
	notifier.aabb = area
	notifier.screen_entered.connect(set_process.bind(true))
	notifier.screen_exited.connect(set_process.bind(false))
	add_child(notifier)
	_show_animals()


## Donne à tous le corps et les couleurs d'un modèle.
func dress(model: PackedScene) -> void:
	var source: Node = model.instantiate()
	var found: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var painted: BaseMaterial3D = found.mesh.surface_get_material(0)
	var material: ShaderMaterial = material_override
	if painted.resource_name == CARTOON_MATERIAL:
		material.shader = CARTOON_SHADER
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		material.set_shader_parameter(&"gleam", CARTOON_GLEAM)
	else:
		material.shader = SHADER
		var image: Texture2D = painted.albedo_texture
		var is_painted: bool = image != null and image.get_width() > WIDEST_PALETTE
		material.set_shader_parameter(&"is_tinted", image == null)
		material.set_shader_parameter(&"surface_detail", SURFACE_DETAIL)
		material.set_shader_parameter(&"is_painted", is_painted)
		material.set_shader_parameter(&"paint" if is_painted else &"palette", image)
	multimesh.mesh = found.mesh
	source.free()


## Le brouillard les dessinerait à l'encre : hors de vue, chacun disparaît avec ses gerbes.
func show_only_in(sight: Callable) -> void:
	_sight = sight


## Pour les animaux marins : `most` gerbes d'eau au plus à la fois.
func splash(most: int) -> void:
	_spray = SeaSpray.new(most)
	_spray.custom_aabb = custom_aabb
	add_child(_spray)


func _process(_delta: float) -> void:
	_time = Time.get_ticks_msec() / 1000.0
	_show_animals()


## Place et direction d'un animal à un instant donné, dans le repère du groupe.
func pose(_index: int, _at: float) -> Transform3D:
	return Transform3D.IDENTITY


## De 0, à l'arrêt, à 1.
func pace(_index: int, _at: float) -> float:
	return 1.0


## Dos rond si c'est positif, queue et tête relevées sinon.
func bend(_index: int, _at: float) -> float:
	return 0.0


## Numéro du dessin à montrer, pour un animal dessiné dans plusieurs attitudes.
func attitude(_index: int, _at: float) -> int:
	return 0


## Gerbes d'eau visibles à un instant donné, dans le repère du groupe.
func bursts(_at: float) -> Array[SeaSpray.Burst]:
	return []


func _show_animals() -> void:
	if _spray != null:
		_spray.show_bursts(bursts(_time).filter(func(burst: SeaSpray.Burst) -> bool:
			return _is_seen(MapSpace.to_scene(burst.place))))
	for index: int in multimesh.instance_count:
		multimesh.set_instance_transform(index, shown_pose(index))
		multimesh.set_instance_custom_data(index, Color(
			pace(index, _time), bend(index, _time), attitude(index, _time)
		))


## Sa place en ce moment, réduite à rien s'il est hors de vue.
func shown_pose(index: int) -> Transform3D:
	var shown: Transform3D = pose(index, _time)
	if not _is_seen(shown.origin):
		shown.basis = Basis.from_scale(Vector3.ZERO)
	return shown


func _is_seen(place: Vector3) -> bool:
	return not _sight.is_valid() or _sight.call(MapSpace.to_map(transform * place), FOG_EDGE)


## Animal en `place`, tourné vers `direction`.
static func facing(place: Vector3, direction: Vector3) -> Transform3D:
	if direction.is_zero_approx():
		return Transform3D(Basis.IDENTITY, place)
	var forward: Vector3 = direction.normalized()
	var side: Vector3 = forward.cross(Vector3.UP).normalized()
	return Transform3D(Basis(forward, side.cross(forward), side), place)
