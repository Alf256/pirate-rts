shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
stencil_mode write, compare_always, 4;
// Les plants d'un champ : des feuillages que l'on coupe et qui repoussent (`CropHarvest`).
#define REAPED
#include "res://game/map/foliage.gdshaderinc"
