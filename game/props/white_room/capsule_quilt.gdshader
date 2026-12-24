shader_type spatial;
// Padding, for the suit and the inside of the capsule. Sewn in level rolls, or in
// diamonds around the upright axis.

#include "res://game/props/white_room/capsule_bump.gdshaderinc"

uniform vec3 cloth : source_color = vec3(0.83, 0.85, 0.79);
uniform bool diamonds = false;
uniform float rolls = 17.0; // In each meter.
uniform float puff = 0.006;

uniform vec3 origin = vec3(0.0); // For a part whose origin is elsewhere.

varying vec3 place;

void vertex() {
	place = VERTEX + origin;
}

void fragment() {
	float height;
	if (diamonds) {
		float turn = atan(place.x, place.z) / TAU * 22.0;
		float a = abs(sin(PI * (turn + place.y * 4.2)));
		float b = abs(sin(PI * (turn - place.y * 4.2)));
		height = sqrt(min(a, b));
	} else {
		height = sqrt(abs(sin(PI * place.y * rolls)));
	}
	float weave = cloud(place * 420.0);
	float shown = 1.0 - smoothstep(0.004, 0.02, fwidth(place.y));
	ALBEDO = cloth * mix(0.62, 1.0, smoothstep(0.0, 0.55, height)) * (0.94 + 0.06 * weave) * (0.93 + 0.1 * cloud(place * 6.0));
	ROUGHNESS = 0.9;
	NORMAL = bump(NORMAL, VERTEX, height * puff * shown);
}
