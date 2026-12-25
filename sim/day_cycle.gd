class_name DayCycle
extends RefCounted
## Jour, crépuscule, nuit, aube : l'heure se déduit du temps de la partie, le même pour
## tous les joueurs. Aucune règle n'en dépend.


## 0 en plein jour, 1 en pleine nuit.
static func night_share(balance: Balance, time: float) -> float:
	var twilight: float = balance.twilight_duration
	var hour: float = fmod(time, balance.day_duration + balance.night_duration + 2.0 * twilight)
	var since_dusk: float = hour - balance.day_duration
	var since_dawn: float = since_dusk - twilight - balance.night_duration
	return clampf(since_dusk / twilight, 0.0, 1.0) - clampf(since_dawn / twilight, 0.0, 1.0)
