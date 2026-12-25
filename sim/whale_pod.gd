class_name WhalePod
extends RefCounted
## Banc de baleines d'une même race, qui vivent autour d'un même endroit. Reste chez
## l'hôte : un joueur ne connaît que les baleines qu'il voit.

var breed: int
var home: Vector2
## Avant le prochain pas vers une tempête, en secondes.
var drift_wait: float = 0.0
