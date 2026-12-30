class_name CropCycle
extends RefCounted
## La vie d'un champ de nourriture, d'une cargaison à la suivante : terre nue, pousse, épis,
## récolte. Celui du joueur suit le compte à rebours de ses ouvriers (`FarmCart`) : vide quand la
## nourriture est prête. Celui d'un autre suit sa propre horloge, qui ne révèle rien. C'est un
## décor.

## Parts du cycle où la récolte commence, puis où les récolteurs chargent leur gerbe.
const RIPE: float = 0.69
## Le maïs se cueille plant par plant : il faut commencer plus tôt.
const CORN_RIPE: float = 0.5
const REAPED: float = 0.93
## Le blé a toute sa taille, puis commence à dorer ; le maïs grandit presque jusqu'au bout.
const WHEAT_GROWN: float = 0.36
const GILDING: float = 0.2
const CORN_GROWN: float = 0.46
## Au début du cycle suivant, les gerbes laissées au champ sont rentrées.
const CLEARED: float = 0.05

## De 0 à 1.
var share: float = 0.0
var is_wheat: bool = true

var _lap: float = Balance.new().harvest_time


## Où en est la cargaison que préparent ces ouvriers, ou 0 s'ils n'en préparent pas.
static func share_of(cart: FarmCart) -> float:
	if cart == null or not cart.is_loading or cart.loading_time <= 0.0:
		return 0.0
	return clampf(1.0 - cart.time_left / cart.loading_time, 0.0, 1.0)


## Sans compte à rebours à suivre.
func advance(delta: float) -> void:
	share = fposmod(share + delta / _lap, 1.0)


func is_ripe() -> bool:
	return share >= ripe()


## La part du cycle où commence la récolte.
func ripe() -> float:
	return RIPE if is_wheat else CORN_RIPE


## Part du champ récoltée.
func reaped() -> float:
	return clampf((share - ripe()) / (REAPED - ripe()), 0.0, 1.0)


func growth() -> float:
	return clampf(share / (WHEAT_GROWN if is_wheat else CORN_GROWN), 0.0, 1.0)


## Du vert à l'or.
func gold() -> float:
	return clampf((share - GILDING) / (RIPE - 0.02 - GILDING), 0.0, 1.0)


## Ce qui reste des gerbes au champ.
func sheaves() -> float:
	return 1.0 if is_ripe() else 1.0 - clampf(share / CLEARED, 0.0, 1.0)
