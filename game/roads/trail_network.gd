class_name TrailNetwork
extends RoadNetwork
## Des chemins de terre étroits, sans place ni seuil : la terre battue des Pirates, chez tous.


func _init(trails: Array[PackedVector2Array], half_width: float) -> void:
	super([], Faction.PIRATE)
	for trail: PackedVector2Array in trails:
		branches.append(trail)
		var near: Dictionary[Vector2i, float] = {}
		var points: PackedVector2Array = spread(trail, SAMPLE)
		for index: int in range(1, points.size()):
			_measure(points[index - 1], points[index], half_width, near)
		_join(near)
