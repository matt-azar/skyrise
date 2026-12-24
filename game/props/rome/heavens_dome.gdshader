shader_type spatial;
render_mode unshaded, cull_disabled;
// The inside of the dome: painted night, the Milky Way, and as much cloud as is wound on.
#include "heavens_dome.gdshaderinc"

const vec3 GALAXY = vec3(-0.8677, -0.1981, 0.4560); // Its pole, and its middle.
const vec3 MIDDLE = vec3(-0.0549, -0.8734, -0.4838);

varying vec3 at;

float puff(vec3 p) {
	return value(p.xy + p.z * 1.7) * 0.5 + value(p.yz * 2.1 + p.x * 2.3 + 5.0) * 0.3 + value(p.zx * 4.3 + p.y * 3.1) * 0.2;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 way = normalize(at - LAMP);
	vec3 among = way * turn;
	vec3 night = mix(vec3(0.007, 0.012, 0.036), vec3(0.03, 0.05, 0.105), pow(1.0 - clamp(way.y, 0.0, 1.0), 3.0));
	float off = dot(among, GALAXY) + (puff(among * 3.0) - 0.5) * 0.12;
	float milk = exp(-off * off * 34.0) * (0.25 + 1.1 * pow(puff(among * 7.0), 1.6)) * (0.75 + 0.6 * dot(among, MIDDLE));
	milk *= 1.0 - 0.65 * exp(-off * off * 900.0) * smoothstep(0.35, 0.65, puff(among * 5.0 + 3.0));
	night += vec3(0.21, 0.215, 0.27) * max(milk, 0.0) * lit;
	// The gores of canvas it is sewn from, and the painter's brush.
	float gore = abs(fract(atan(at.x, at.z) / 6.28318 * 24.0) - 0.5) * 2.0;
	night *= 1.0 - 0.4 * smoothstep(0.985, 1.0, gore);
	night *= 0.86 + 0.28 * value(at.xz * 7.0 + at.y) * value(at.zx * vec2(23.0, 9.0));
	float over = cover(way);
	vec3 cloud = mix(vec3(0.028, 0.033, 0.05), vec3(0.115, 0.12, 0.145), clouds(way.xz / (way.y + 0.4) * 3.1 - TIME * 0.01));
	cloud += vec3(0.6, 0.68, 0.9) * flash * 0.6;
	ALBEDO = mix(night, cloud, over * 0.94);
}
