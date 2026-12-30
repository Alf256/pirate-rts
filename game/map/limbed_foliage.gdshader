shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
stencil_mode write, compare_always, 4;
// Les branches et le tronc d'un arbre que l'on ébranche.
#define LIMBED
#include "res://game/map/foliage.gdshaderinc"
