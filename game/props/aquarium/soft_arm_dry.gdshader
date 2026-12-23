shader_type spatial;
// One arm, out of the water. Wet.
render_mode cull_disabled;

#include "soft_skin.gdshaderinc"
#include "soft_arm.gdshaderinc"

varying vec3 place;
varying float inner;

void vertex() {
	vec3 at;
	vec3 out_way;
	place = vec3(UV.x * 1.7 + VERTEX.x, VERTEX.y, UV.y * 0.95);
	inner = UV2.y > 1.5 ? 0.0 : (UV2.y > 0.5 ? 1.0 : smoothstep(0.1, 0.8, -NORMAL.y));
	place_arm(VERTEX, NORMAL, UV, UV2, at, out_way);
	VERTEX = at;
	NORMAL = out_way;
}

void fragment() {
	vec3 color = skin(place, place, inner);
	if (UV2.y > 0.5) {
		color = mix(color * 1.12, color * 0.38, smoothstep(0.55, 0.0, UV2.x));
	}
	ALBEDO = color;
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
}
