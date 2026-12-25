extends GdUnitTestSuite
## Les modèles conservent leurs UV/atlas ; le matériau de détail est commun.

const DETAIL: TextureLayered = preload("res://assets/models/surface_detail.webp")
const MATERIALS: Array[String] = [
	"atlas", "cloth", "people", "foliage", "goods",
	"fort_english", "fort_french", "fort_spanish",
	"galleon_french", "galleon_spanish", "galleon_pirate", "galleon_rigging",
	"pinnace_english", "pinnace_french", "pinnace_pirate", "pinnace_rigging",
]


func test_model_detail_array_has_ten_material_layers() -> void:
	assert_int(DETAIL.get_width()).is_equal(512)
	assert_int(DETAIL.get_height()).is_equal(512)
	assert_int(DETAIL.get_layers()).is_equal(10)


func test_all_model_materials_bind_the_detail_array() -> void:
	for material_name: String in MATERIALS:
		var material := load("res://assets/models/%s.tres" % material_name) as ShaderMaterial
		assert_object(material).is_not_null()
		assert_object(material.shader).is_not_null()
		assert_bool(material.get_shader_parameter(&"surface_detail") == DETAIL).is_true()


func test_surface_shaders_expose_the_shared_detail_uniform() -> void:
	for path: String in [
		"assets/models/solid.gdshader", "assets/models/ship.gdshader",
		"assets/models/cloth.gdshader", "assets/models/people.gdshader",
		"game/map/foliage.gdshader", "game/wildlife/animal.gdshader",
	]:
		var shader := load("res://" + path) as Shader
		var found := false
		for parameter: Dictionary in shader.get_shader_uniform_list():
			found = found or parameter.get("name") == "surface_detail"
		assert_bool(found).is_true()


func test_architectural_materials_keep_fifteen_matching_layers() -> void:
	var colors: TextureLayered = preload("res://assets/models/architecture_albedo.webp")
	var surfaces: TextureLayered = preload("res://assets/models/architecture_surface.webp")
	var material: ShaderMaterial = preload("res://assets/models/atlas.tres")
	for array: TextureLayered in [colors, surfaces]:
		assert_int(array.get_width()).is_equal(512)
		assert_int(array.get_height()).is_equal(512)
		assert_int(array.get_layers()).is_equal(15)
	assert_bool(material.get_shader_parameter(&"architecture_albedo") == colors).is_true()
	assert_bool(material.get_shader_parameter(&"architecture_surface") == surfaces).is_true()
