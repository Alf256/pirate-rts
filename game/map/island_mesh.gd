class_name IslandMesh
extends RefCounted
## Sol d'une île, à partir de son relief.

const STEP: float = Relief.STEP
## Plus bas, le sol est caché par la mer.
const HIDDEN_DEPTH: float = -0.8


static func build(relief: Relief) -> ArrayMesh:
	var heights: PackedFloat32Array = relief.heights()
	var size: Vector2i = relief.grid_size()
	var origin: Vector2 = relief.area().position
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var indices: PackedInt32Array = []
	# Numéro du sommet de chaque point de la grille, ou -1.
	var numbers: PackedInt32Array = []
	numbers.resize(heights.size())
	numbers.fill(-1)
	for row: int in size.y - 1:
		for column: int in size.x - 1:
			var corner: int = row * size.x + column
			var below: int = corner + size.x
			if (
				heights[corner] < HIDDEN_DEPTH and heights[corner + 1] < HIDDEN_DEPTH
				and heights[below] < HIDDEN_DEPTH and heights[below + 1] < HIDDEN_DEPTH
			):
				continue
			for index: int in [corner, corner + 1, below, below + 1]:
				if numbers[index] < 0:
					numbers[index] = vertices.size()
					var place := Vector2i(
						column + (index - corner) % size.x, row + int(index >= below)
					)
					var point: Vector2 = origin + Vector2(place) * STEP
					vertices.append(Vector3(point.x, heights[index], point.y))
					normals.append(_normal_at(heights, size, place.x, place.y))
			indices.append(numbers[corner])
			indices.append(numbers[corner + 1])
			indices.append(numbers[below])
			indices.append(numbers[corner + 1])
			indices.append(numbers[below + 1])
			indices.append(numbers[below])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return built


static func _normal_at(
	heights: PackedFloat32Array, size: Vector2i, column: int, row: int
) -> Vector3:
	return Vector3(
		_height(heights, size, column - 1, row) - _height(heights, size, column + 1, row),
		2.0 * STEP,
		_height(heights, size, column, row - 1) - _height(heights, size, column, row + 1)
	).normalized()


static func _height(heights: PackedFloat32Array, size: Vector2i, column: int, row: int) -> float:
	return heights[
		clampi(row, 0, size.y - 1) * size.x + clampi(column, 0, size.x - 1)
	]
