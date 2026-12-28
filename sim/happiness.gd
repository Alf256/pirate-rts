class_name Happiness
extends RefCounted
## Le bonheur d'un joueur indigène, le même pour tous ses villages : `HappinessSystem` le fait
## monter. Ses ports le partagent, donc un prix en `Goods.HAPPINESS` se paie comme les autres.

## Absorbe les arrondis du compte.
const MARGIN: float = 0.001

var points: int = 0
## Secondes déjà comptées vers le prochain point.
var waited: float = 0.0


## Attente entre deux points, avec ce nombre d'exploitations au travail.
static func wait_time(balance: Balance, workplaces: int) -> float:
	return balance.happiness_time + balance.happiness_exploitation_time * workplaces


## Exploitations de ce joueur au travail à cette heure : ni arrêtées par la nuit ou un stock
## plein, ni à court d'arbres, ni sans ouistitis. Un camp de dressage n'en est pas une.
static func workplaces(
	balance: Balance, time: float, farm_carts: Dictionary[int, FarmCart], player_id: int
) -> int:
	if not DayCycle.is_work_time(balance, time):
		return 0
	return farm_carts.values().filter(func(cart: FarmCart) -> bool:
		return cart.owner_id == player_id and cart.hands > 0 and (
			cart.is_loading or not (cart.is_short or cart.is_waiting())
		)
	).size()


## Un chantier de ce joueur, où qu'il soit, arrête le compte.
static func is_halted(worksites: Dictionary[int, Worksite], player_id: int) -> bool:
	return worksites.values().any(
		func(site: Worksite) -> bool: return site.owner_id == player_id
	)


func wait(delta: float, needed: float) -> void:
	waited += delta
	if waited >= needed - MARGIN:
		waited = 0.0
		points += 1


func to_dict() -> Dictionary:
	return {"points": points, "waited": waited}


static func from_dict(data: Dictionary) -> Happiness:
	var happiness := Happiness.new()
	happiness.points = data["points"]
	happiness.waited = data["waited"]
	return happiness
