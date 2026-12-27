class_name FishingNet
extends MeshInstance3D
## Filet d'une barque de pêche : il part du bord, s'ouvre en tombant sur l'eau autour du banc,
## puis se referme et revient à bord. Du décor, réglé sur l'avancement du lancer.

const RADIUS: float = 4.6
const TEXTURE_SIZE: int = 192
## Mailles, en points de l'image, et couleurs du filet et de ses flotteurs.
const MESH_STEP: int = 12
const CORD: Color = Color(0.36, 0.27, 0.16, 0.95)
const FLOAT: Color = Color(0.72, 0.36, 0.2, 1.0)
const FLOATS: int = 28
## Parts du temps où il vole, puis où on le hale.
const FLIGHT: float = 0.18
const HAUL: float = 0.62
const HEIGHT: float = 3.4
const ON_WATER: float = 0.35
const FOLDED: float = 0.12

static var _picture: ImageTexture


func _init() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * RADIUS * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_texture = _net_picture()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	# L'eau, transparente elle aussi, ne doit pas passer devant.
	material.render_priority = 3
	sheet.material = material
	mesh = sheet
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `boat` et `place` dans le repère de la scène, `share` de 0 à 1.
func follow(boat: Vector3, place: Vector3, share: float) -> void:
	var out: float = 1.0
	var open: float = 1.0
	var lift: float = 0.0
	if share < FLIGHT:
		out = share / FLIGHT
		open = lerpf(FOLDED, 1.0, out)
		lift = HEIGHT * 4.0 * out * (1.0 - out)
	elif share > HAUL:
		out = 1.0 - (share - HAUL) / (1.0 - HAUL)
		open = lerpf(FOLDED, 1.0, sqrt(out))
	position = boat.lerp(place, out) + Vector3.UP * (ON_WATER + lift)
	scale = Vector3(open, 1.0, open)


static func _net_picture() -> ImageTexture:
	if _picture != null:
		return _picture
	var image: Image = Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var half: float = TEXTURE_SIZE / 2.0
	for y: int in TEXTURE_SIZE:
		for x: int in TEXTURE_SIZE:
			var away: float = Vector2(x - half, y - half).length() / half
			if away > 0.97:
				continue
			if (x + y) % MESH_STEP < 2 or posmod(x - y, MESH_STEP) < 2 or away > 0.92:
				image.set_pixel(x, y, CORD)
	for index: int in FLOATS:
		var middle: Vector2 = Vector2.from_angle(TAU * index / FLOATS) * half * 0.93 + Vector2.ONE * half
		image.fill_rect(Rect2i(Vector2i(middle) - Vector2i.ONE * 3, Vector2i.ONE * 6), FLOAT)
	image.generate_mipmaps()
	_picture = ImageTexture.create_from_image(image)
	return _picture
