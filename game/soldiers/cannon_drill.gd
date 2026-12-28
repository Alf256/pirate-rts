class_name CannonDrill
extends RefCounted
## Ce que font les canonniers après un coup : écouvillonner, charger, tasser, puis remettre leur
## canon en place. Le temps se compte depuis le coup ; places dans les unités de leur modèle.

## Rangs dans `gunners.glb`.
const SPONGER: int = 1
const LOADER: int = 3
const PUSHERS: Array[int] = [0, 2]

## Quand le canon revient en place, et la fin de la manœuvre.
const RUN_OUT := Vector2(5.6, 6.6)
const DONE: float = 6.7
## Le boulet est dans le canon : le pourvoyeur reprend son outil.
const LOADED: float = 4.1


## Ce qu'un canonnier doit faire à un instant.
class Post:
	extends RefCounted
	var place := Vector2.ZERO
	## Là où il regarde, une fois arrivé.
	var yaw: float = 0.0
	## Tient son outil ou son boulet prêt, et jusqu'où il l'enfonce : de 0 à 1.
	var ready: float = 0.0
	var push: float = 0.0


# Étapes : instant, x, z, orientation, prêt, enfoncé.
# L'écouvillon entre deux fois, sort pour laisser passer le boulet, puis le tasse.
const SPONGING: Array[Array] = [
	[1.9, 3.75, 0.22, PI, 1.0, 0.0], [2.25, 2.7, 0.22, PI, 1.0, 1.0], [2.6, 3.5, 0.22, PI, 1.0, 0.0],
	[2.9, 2.7, 0.22, PI, 1.0, 1.0], [3.3, 4.1, 0.22, PI, 1.0, 0.0], [3.9, 4.1, 0.22, PI, 1.0, 0.0],
	[4.3, 2.7, 0.22, PI, 1.0, 1.0], [4.55, 3.1, 0.22, PI, 1.0, 0.2], [4.8, 2.7, 0.22, PI, 1.0, 1.0],
	[5.2, 3.8, 0.22, PI, 1.0, 0.0],
]
const LOADING: Array[Array] = [
	[2.2, 1.5, 1.75, PI / 2.0, 1.0, 0.0], [3.1, 1.5, 1.75, PI / 2.0, 1.0, 0.0],
	[3.45, 1.15, 0.95, PI / 2.0, 1.0, 0.0], [3.75, 1.15, 0.95, PI / 2.0, 1.0, 1.0],
	[4.1, 1.5, 1.85, PI / 2.0, 0.0, 1.0],
]
## Le temps de se mettre en route après le coup, puis de regagner sa place.
const START: float = 0.6
const RETURN: float = 1.3


## Part du recul que garde le canon : il attend d'être chargé.
static func held_back(time: float) -> float:
	return 1.0 - smoothstep(RUN_OUT.x, RUN_OUT.y, time)


## `rank` : son rang ; `home` : sa place habituelle ; `recoil` : le recul du canon.
static func post_of(rank: int, home: Vector2, time: float, recoil: float) -> Post:
	var post := Post.new()
	post.place = home
	if time < 0.0 or time > DONE:
		return post
	if rank in PUSHERS:
		# Ils s'écartent avec le canon, puis le repoussent.
		post.place.x -= recoil * smoothstep(0.1, 0.8, time) * held_back(time)
		return post
	var steps: Array[Array] = SPONGING if rank == SPONGER else LOADING
	var first: Array = steps[0]
	var last: Array = steps[-1]
	if time < first[0]:
		var share: float = smoothstep(START, first[0], time)
		post.place = home.lerp(Vector2(first[1], first[2]), share)
		post.yaw = first[3] if share > 0.0 else 0.0
		post.ready = 1.0 if share > 0.8 else 0.0
		return post
	if time >= last[0]:
		post.place = Vector2(last[1], last[2]).lerp(home, smoothstep(last[0], last[0] + RETURN, time))
		return post
	for index: int in range(1, steps.size()):
		var after: Array = steps[index]
		if time < after[0]:
			var before: Array = steps[index - 1]
			var share: float = smoothstep(before[0], after[0], time)
			post.place = Vector2(before[1], before[2]).lerp(Vector2(after[1], after[2]), share)
			post.yaw = after[3]
			post.ready = lerpf(before[4], after[4], share)
			post.push = lerpf(before[5], after[5], share)
			break
	return post
