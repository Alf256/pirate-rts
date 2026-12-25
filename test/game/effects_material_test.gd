extends GdUnitTestSuite
## Contrat graphique : les scènes utilisent les vraies textures d'effets.

const FOAM: Texture2D = preload("res://assets/world/foam.webp")
const PUFF: Texture2D = preload("res://assets/effects/puff.png")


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
