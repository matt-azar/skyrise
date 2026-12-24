shader_type spatial;
// The same animals out of the water: toys, signs and models, lit by the room.
render_mode cull_disabled;

#include "fish_body.gdshaderinc"

uniform float gloss = 0.45;

varying vec3 place;
varying vec3 still_normal;
varying flat vec2 kind;

void vertex() {
	place = VERTEX / size + vec3(0.0, 0.0, 0.5);
	still_normal = NORMAL;
	kind = UV2;
}

void fragment() {
	float sheen;
	float glowing;
	ALBEDO = skin(place, normalize(still_normal), UV, kind, 0.5, sheen, glowing);
	METALLIC = sheen * 0.8;
	ROUGHNESS = mix(1.0 - gloss, 0.25, sheen);
}
