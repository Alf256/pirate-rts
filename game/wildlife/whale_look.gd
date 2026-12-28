class_name WhaleLook
## Ce qui distingue une race de baleine d'une autre à l'écran : modèle, taille et souffle.

const MODELS: Dictionary[int, PackedScene] = {
	WhaleBreed.HUMPBACK: preload("res://assets/models/whale_humpback.glb"),
	WhaleBreed.BLUE: preload("res://assets/models/whale_blue.glb"),
	WhaleBreed.SPERM: preload("res://assets/models/whale_sperm.glb"),
}
const CARTOON_MODELS: Dictionary[int, PackedScene] = {
	WhaleBreed.HUMPBACK: preload("res://assets/models/cartoon_whale_humpback.glb"),
	WhaleBreed.BLUE: preload("res://assets/models/cartoon_whale_blue.glb"),
	WhaleBreed.SPERM: preload("res://assets/models/cartoon_whale_sperm.glb"),
}
## Par rapport à la baleine à bosse.
const SIZES: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 1.0, WhaleBreed.BLUE: 1.4, WhaleBreed.SPERM: 1.15,
}
## Longueur, hauteur et largeur du corps, par rapport au modèle.
const BUILDS: Dictionary[int, Vector3] = {
	WhaleBreed.HUMPBACK: Vector3(1.11, 0.94, 0.88),
	WhaleBreed.BLUE: Vector3.ONE,
	WhaleBreed.SPERM: Vector3(1.0, 0.9, 0.78),
}
## Longueur des nageoires, par rapport au modèle.
const FIN_LENGTHS: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 0.78, WhaleBreed.BLUE: 1.0, WhaleBreed.SPERM: 1.0,
}
## Combien le dos s'arrondit. La baleine à bosse fait le gros dos pour plonger.
const ARCHES: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 1.6, WhaleBreed.BLUE: 1.0, WhaleBreed.SPERM: 1.0,
}
## Bosse que fait le dos au milieu de la plongée, en degrés par unité de longueur.
const HUMPS: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 4.5, WhaleBreed.BLUE: 0.0, WhaleBreed.SPERM: 0.0,
}
## Largeur et hauteur du souffle : large et touffu, haut et droit, court.
const BLOWS: Dictionary[int, Vector2] = {
	WhaleBreed.HUMPBACK: Vector2(3.1, 5.2),
	WhaleBreed.BLUE: Vector2(1.5, 8.6),
	WhaleBreed.SPERM: Vector2(1.8, 4.6),
}
## L'évent, sur le modèle. Celui du cachalot est au bout de la tête, à gauche, et souffle vers
## l'avant.
const VENTS: Dictionary[int, Vector3] = {
	WhaleBreed.HUMPBACK: Vector3(3.0, 0.95, 0.0),
	WhaleBreed.BLUE: Vector3(3.5, 0.92, 0.0),
	WhaleBreed.SPERM: Vector3(5.0, 0.78, -0.35),
}
const LEANS: Dictionary[int, Vector2] = {
	WhaleBreed.HUMPBACK: Vector2.ZERO,
	WhaleBreed.BLUE: Vector2.ZERO,
	WhaleBreed.SPERM: Vector2(0.9, -0.35),
}
## Les longues nageoires de la baleine à bosse battent lentement, les autres sont plus courtes.
const FINS: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 0.3, WhaleBreed.BLUE: 0.26, WhaleBreed.SPERM: 0.26,
}


static func model(breed: int) -> PackedScene:
	return CARTOON_MODELS[breed] if ArtStyle.is_cartoon else MODELS[breed]
