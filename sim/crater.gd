class_name Crater
extends RefCounted
## Trou laissé à terre par un ou plusieurs boulets. L'hôte seul connaît ceux que personne n'a
## encore vus.

var id: int
var position: Vector2
## Rayon du creux.
var radius: float
## Secondes de partie au dernier boulet.
var time: float
## Arbres que ses boulets ont brisés.
var trees: PackedInt32Array = []
## Rebouché, mais tous ne l'ont pas encore vu.
var is_filled: bool = false
## Rayon que chaque joueur lui connaît.
var known: Dictionary[int, float] = {}
