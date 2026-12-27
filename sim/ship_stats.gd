class_name ShipStats
extends RefCounted
## Ce qui distingue un type ou une classe de navire. Sauf mention contraire, chaque nombre multiplie
## la valeur commune de `Balance`.

var hull: float = 1.0
var speed: float = 1.0
var turn_rate: float = 1.0
## Canons au plus, la moitié sur chaque flanc.
var guns: int = 15
var gun_reload: float = 1.0
## Dégâts de chaque boulet.
var shot_damage: float = 1.0
var gun_reach: float = 1.0
## Vient toujours du type, comme la capacité.
var boarding_time: float = 1.0
## Cargaisons en cale.
var holds: int = 1
## Effet de la capacité : elle multiplie la vitesse de virage de la frégate, les
## dégâts reçus par le galion ou la vitesse du brigantin.
var ability_effect: float = 1.0
## Durées en secondes. L'attente commence au déclenchement.
var ability_time: float = 5.0
var ability_reload_time: float = 25.0


static func create(values: Dictionary[StringName, Variant]) -> ShipStats:
	var stats := ShipStats.new()
	for key: StringName in values:
		assert(key in stats)
		stats.set(key, values[key])
	return stats
