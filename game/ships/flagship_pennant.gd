class_name FlagshipPennant
extends MeshInstance3D
## Grande flamme aux couleurs du camp, en haut du navire amiral. Elle partage la
## matière des drapeaux, donc leur vent.

const LENGTH: float = 4.6
const HEIGHT: float = 1.7
const STRIPS: int = 10
## Haut du grand mât de chaque type de navire.
const MASTS: Dictionary[int, Vector3] = {
	ShipType.FRIGATE: Vector3(-0.45, 11.6, 0.02),
	ShipType.GALLEON: Vector3(-0.55, 14.8, 0.03),
	ShipType.BRIG: Vector3(-0.4, 13.7, 0.03),
	ShipType.PIROGUE: Vector3(1.15, 10.4, 0.0),
}
## Colonnes et lignes de l'image des toiles ; la troisième ligne porte les drapeaux.
const COLUMNS: float = 4.0
const ROWS: float = 3.0
const FLAG_ROW: float = 2.0
const FACTION_COLUMNS: Dictionary[int, int] = {
	Faction.ENGLISH: 0, Faction.FRENCH: 1, Faction.SPANISH: 2, Faction.PIRATE: 3,
}


## `top` : haut du mât, dans les unités du modèle.
static func create(faction: int, top: Vector3) -> FlagshipPennant:
	var pennant := FlagshipPennant.new()
	pennant.mesh = _ribbon(FACTION_COLUMNS[FactionLook.of(faction)], top)
	pennant.material_override = FactionModels.MATERIALS["cloth"]
	return pennant


## Pointu vers l'arrière, tenu au mât par son grand côté.
static func _ribbon(column: int, top: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strip: int in STRIPS:
		var near: float = float(strip) / STRIPS
		var far: float = float(strip + 1) / STRIPS
		for corner: Vector2 in [
			Vector2(near, 0), Vector2(far, 0), Vector2(far, 1),
			Vector2(near, 0), Vector2(far, 1), Vector2(near, 1),
		]:
			var half: float = HEIGHT / 2.0 * (1.0 - 0.85 * corner.x)
			tool.set_normal(Vector3.BACK)
			# Une marge évite les cases voisines de l'image.
			tool.set_uv(Vector2(
				(column + lerpf(0.03, 0.97, corner.x)) / COLUMNS,
				(FLAG_ROW + lerpf(0.03, 0.97, corner.y)) / ROWS
			))
			tool.set_uv2(Vector2(top.x, top.z))
			tool.add_vertex(top + Vector3(
				-LENGTH * corner.x, lerpf(half, -half, corner.y) - HEIGHT / 2.0, 0.0
			))
	return tool.commit()
