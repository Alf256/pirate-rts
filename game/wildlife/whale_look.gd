class_name WhaleLook
## Ce qui distingue une race de baleine d'une autre à l'écran : modèle, taille et souffle.

const MODELS: Dictionary[int, PackedScene] = {
	WhaleBreed.HUMPBACK: preload("res://assets/models/whale_humpback.glb"),
	WhaleBreed.BLUE: preload("res://assets/models/whale_blue.glb"),
	WhaleBreed.SPERM: preload("res://assets/models/whale_sperm.glb"),
}
## Par rapport à la baleine à bosse.
const SIZES: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 1.0, WhaleBreed.BLUE: 1.4, WhaleBreed.SPERM: 1.15,
}
## Longueur, hauteur et largeur du corps, par rapport au modèle.
const BUILDS: Dictionary[int, Vector3] = {
	WhaleBreed.HUMPBACK: Vector3.ONE,
	WhaleBreed.BLUE: Vector3.ONE,
	WhaleBreed.SPERM: Vector3(1.0, 0.9, 0.78),
}
## Longueur des nageoires, par rapport au modèle.
const FIN_LENGTHS: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 0.75, WhaleBreed.BLUE: 1.0, WhaleBreed.SPERM: 1.0,
}
## Combien le dos s'arrondit. La baleine à bosse fait le gros dos pour plonger.
const ARCHES: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 1.6, WhaleBreed.BLUE: 1.0, WhaleBreed.SPERM: 1.0,
}
## Rayon et hauteur du souffle : large et touffu, haut et droit, court.
const BLOWS: Dictionary[int, Vector2] = {
	WhaleBreed.HUMPBACK: Vector2(3.4, 9.0),
	WhaleBreed.BLUE: Vector2(1.7, 15.0),
	WhaleBreed.SPERM: Vector2(2.2, 7.5),
}
## Celui du cachalot sort au bout de la tête, penché vers l'avant et la gauche.
const BLOWHOLES: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 2.9, WhaleBreed.BLUE: 2.8, WhaleBreed.SPERM: 5.0,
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
