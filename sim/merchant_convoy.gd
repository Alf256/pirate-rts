class_name MerchantConvoy
extends RefCounted
## Convois : avec cette compétence, deux navires chargés d'un même joueur qui voguent ensemble
## vont plus vite. À ne pas confondre avec les navires sans joueur de `ConvoySystem`.


## Ce qui multiplie la vitesse de ce navire en ce moment.
static func speed_factor(state: Match, ship: Ship) -> float:
	var factor: float = state.balance.skill_factor(ship.owner_id, &"convoy_speed")
	return factor if factor != 1.0 and is_formed(state.balance, state.ships, ship) else 1.0


## Vrai si un autre navire chargé est près de lui. Le client s'en sert aussi.
static func is_formed(balance: Balance, ships: Dictionary[int, Ship], ship: Ship) -> bool:
	return _counts(ship) and ships.values().any(func(other: Ship) -> bool:
		return (
			other.id != ship.id and other.owner_id == ship.owner_id and _counts(other)
			and other.position.distance_to(ship.position) <= balance.convoy_distance
		)
	)


## Un navire marchand que personne ne commande et une barque de pêche ne font pas un convoi.
static func _counts(ship: Ship) -> bool:
	return ship.has_cargo and not ship.is_trader and not ship.is_fishing_boat() and not ship.is_raft
