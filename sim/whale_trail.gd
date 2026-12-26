class_name WhaleTrail
extends RefCounted
## Marque qu'une baleine laisse sur l'eau et qu'on peut remonter : un rond lisse, ou
## l'écume d'un souffle. Elle dit la race, pas quelle baleine l'a laissée ni où elle est.

## Place sur le réseau.
const BYTES: int = 7
const PRECISION: float = 10.0

var position: Vector2
## Sens de la nage.
var heading: float = 0.0
## Un `WhaleBreed`.
var breed: int = WhaleBreed.HUMPBACK
var is_blow: bool = false
## De 1, quand elle apparaît, à 0 quand elle a disparu.
var freshness: float = 1.0


func copy() -> WhaleTrail:
	var trail := WhaleTrail.new()
	trail.position = position
	trail.heading = heading
	trail.breed = breed
	trail.is_blow = is_blow
	trail.freshness = freshness
	return trail


static func pack(trails: Array[WhaleTrail]) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(trails.size() * BYTES)
	for index: int in trails.size():
		var trail: WhaleTrail = trails[index]
		var at: int = index * BYTES
		bytes.encode_s16(at, roundi(trail.position.x * PRECISION))
		bytes.encode_s16(at + 2, roundi(trail.position.y * PRECISION))
		bytes.encode_u8(at + 4, roundi(wrapf(trail.heading, 0.0, TAU) / TAU * 256.0) % 256)
		bytes.encode_u8(at + 5, trail.breed * 2 + int(trail.is_blow))
		bytes.encode_u8(at + 6, roundi(clampf(trail.freshness, 0.0, 1.0) * 255.0))
	return bytes


static func unpack(bytes: PackedByteArray) -> Array[WhaleTrail]:
	var trails: Array[WhaleTrail] = []
	for at: int in range(0, bytes.size() - BYTES + 1, BYTES):
		var trail := WhaleTrail.new()
		trail.position = Vector2(bytes.decode_s16(at), bytes.decode_s16(at + 2)) / PRECISION
		trail.heading = bytes.decode_u8(at + 4) / 256.0 * TAU
		trail.breed = bytes.decode_u8(at + 5) / 2
		trail.is_blow = bytes.decode_u8(at + 5) % 2 == 1
		trail.freshness = bytes.decode_u8(at + 6) / 255.0
		trails.append(trail)
	return trails
