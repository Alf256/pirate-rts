#include "res://game/storms/storm_outline.gdshaderinc"

instance uniform vec4 lobes = vec4(0.0);

vec2 unbent(vec2 at) {
	return unbent_by(at, lobes);
}
