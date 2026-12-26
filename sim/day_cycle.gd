class_name DayCycle
extends RefCounted
## Jour, crépuscule, nuit, aurore : l'heure se déduit du temps de la partie, le même pour
## tous les joueurs. La nuit réduit la vue de tous.


## 0 en plein jour, 1 en pleine nuit.
static func night_share(balance: Balance, time: float) -> float:
	var twilight: float = balance.twilight_duration
	var hour: float = fmod(time, balance.day_duration + balance.night_duration + 2.0 * twilight)
	var since_dusk: float = hour - balance.day_duration
	var since_dawn: float = since_dusk - twilight - balance.night_duration
	return clampf(since_dusk / twilight, 0.0, 1.0) - clampf(since_dawn / twilight, 0.0, 1.0)


## Vrai du milieu de la nuit au plein jour : la lumière qui revient est celle de l'aurore.
static func is_morning(balance: Balance, time: float) -> bool:
	return time_to_day(balance, time) < balance.night_duration / 2.0 + balance.twilight_duration


## Part de la portée de vue à cette heure : 1 de jour, `night_vision` en pleine nuit.
static func vision_share(balance: Balance, time: float) -> float:
	return lerpf(1.0, balance.night_vision, night_share(balance, time))


## Secondes avant le retour du plein jour.
static func time_to_day(balance: Balance, time: float) -> float:
	var length: float = (
		balance.day_duration + balance.night_duration + 2.0 * balance.twilight_duration
	)
	return length - fmod(time, length)


## Vrai du début de l'aurore au début du crépuscule : exploitations et ateliers produisent.
static func is_work_time(balance: Balance, time: float) -> bool:
	var to_day: float = time_to_day(balance, time)
	return (
		to_day <= balance.twilight_duration
		or to_day > balance.night_duration + 2.0 * balance.twilight_duration
	)


## Secondes avant que le travail reprenne, ou 0 s'il n'est pas arrêté.
static func time_to_work(balance: Balance, time: float) -> float:
	if is_work_time(balance, time):
		return 0.0
	return time_to_day(balance, time) - balance.twilight_duration
