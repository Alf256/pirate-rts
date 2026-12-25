extends GdUnitTestSuite
## Contrat graphique : les scènes utilisent les vraies textures d'effets.

const WEATHER: Texture2D = preload("res://assets/world/storm_weather.webp")
const CLOUDS: Texture2D = preload("res://assets/world/storm_clouds.webp")
const RAIN: Texture2D = preload("res://assets/world/storm_rain.webp")
const LIGHTNING: Texture2D = preload("res://assets/world/storm_lightning.webp")
const FOAM: Texture2D = preload("res://assets/world/foam.webp")
const PUFF: Texture2D = preload("res://assets/effects/puff.png")


func test_storm_and_fog_use_dedicated_weather_map() -> void:
	assert_int(WEATHER.get_width()).is_equal(1024)
	assert_int(WEATHER.get_height()).is_equal(1024)
	var storm: MeshInstance3D = auto_free((load("res://game/storms/storm_node.tscn") as PackedScene).instantiate())
	var storm_material: ShaderMaterial = storm.mesh.surface_get_material(0)
	assert_bool(storm_material.get_shader_parameter(&"weather") == WEATHER).is_true()
	var fog: MeshInstance3D = auto_free((load("res://game/fog/fog_display.tscn") as PackedScene).instantiate())
	var fog_material: ShaderMaterial = fog.material_override
	assert_bool(fog_material.get_shader_parameter(&"fog_detail") == WEATHER).is_true()


func test_storm_has_independent_cloud_rain_and_lightning_textures() -> void:
	assert_int(CLOUDS.get_width()).is_equal(768)
	assert_int(CLOUDS.get_height()).is_equal(768)
	assert_int(RAIN.get_width()).is_equal(512)
	assert_int(RAIN.get_height()).is_equal(512)
	assert_int(LIGHTNING.get_width()).is_equal(512)
	assert_int(LIGHTNING.get_height()).is_equal(512)
	var storm: MeshInstance3D = auto_free((load("res://game/storms/storm_node.tscn") as PackedScene).instantiate())
	var material: ShaderMaterial = storm.mesh.surface_get_material(0)
	assert_bool(material.get_shader_parameter(&"cloud_banks") == CLOUDS).is_true()
	assert_bool(material.get_shader_parameter(&"rain_streaks") == RAIN).is_true()
	assert_bool(material.get_shader_parameter(&"lightning_bolts") == LIGHTNING).is_true()
	var pixels: Image = CLOUDS.get_image()
	# R/B are optical coverage; neither can paint an opaque perimeter.
	for edge: Vector2i in [Vector2i(0, 0), Vector2i(767, 0), Vector2i(0, 767), Vector2i(767, 767)]:
		var color: Color = pixels.get_pixelv(edge)
		assert_bool(color.r < 0.02 and color.b < 0.02).is_true()


func test_wake_shares_the_sea_foam_map() -> void:
	var wake: MeshInstance3D = auto_free((load("res://game/ships/wake.tscn") as PackedScene).instantiate())
	var material: ShaderMaterial = wake.mesh.surface_get_material(0)
	assert_bool(material.get_shader_parameter(&"foam_map") == FOAM).is_true()


func test_smoke_sprite_is_shared_and_detailed() -> void:
	assert_int(PUFF.get_width()).is_equal(512)
	assert_int(PUFF.get_height()).is_equal(512)
	for path: String in ["res://game/ports/chimney_smoke.tscn", "res://game/combat/smoke_burst.tscn"]:
		var particles: CPUParticles3D = auto_free((load(path) as PackedScene).instantiate())
		var material: StandardMaterial3D = particles.mesh.surface_get_material(0)
		assert_bool(material.albedo_texture == PUFF).is_true()

