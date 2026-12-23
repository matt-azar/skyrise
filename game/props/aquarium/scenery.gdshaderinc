// Rock, sand, coral and plants made by the sculptor. Each corner carries:
// COLOR.rgb the square root of its color, COLOR.a how loose it is in the current,
// UV.x how open it is to the light, UV.y how much it shines under black light
// (what is over 1 is a lamp, which always shines),
// UV2.x which height map (0 rock, 1 polyps, 2 maze, 3 sand, 4 none), UV2.y repeats a meter.

#include "water.gdshaderinc"

uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform float bump = 0.1; // How deep the height map is, as a part of its size.
uniform float cavity = 0.6; // How much darker its low places are.
uniform float gain = 1.0;
uniform float thin = 0.0; // Light that comes through, for leaves and fans.
uniform float sway = 0.0; // Meters the loosest parts move.

varying vec3 rest; // Before swaying, so patterns stay put.
varying vec3 world;
varying vec3 normal_out;

// How far the current moves something that stands at `at`.
vec3 swayed(vec3 at, float loose) {
	float much = loose * sway;
	float phase = at.x * 0.7 + at.z * 0.9;
	return vec3(
			(sin(TIME * 0.62 + phase + at.y * 0.55) + 0.35 * sin(TIME * 1.45 + at.z * 3.1 + at.y * 1.7)) * much, 0.0,
			(cos(TIME * 0.5 + phase * 1.2 + at.y * 0.5) + 0.35 * cos(TIME * 1.25 + at.x * 2.7 + at.y * 1.5)) * much * 0.7);
}

vec3 surface(vec4 paint, vec2 state, vec2 pattern, vec3 camera, bool back) {
	vec3 normal = normalize(normal_out);
	if (back) {
		normal = -normal;
	}
	vec3 weight = pow(abs(normal), vec3(4.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 at = rest * pattern.y;
	vec4 maps = texture(detail, at.zy) * weight.x + texture(detail, at.xz) * weight.y + texture(detail, at.xy) * weight.z;
	if (pattern.x < 0.5) { // Rock has large shapes under the small ones.
		vec3 far = at * 0.23;
		maps.r = maps.r * 0.45 + 0.55 * (texture(detail, far.zy).r * weight.x + texture(detail, far.xz).r * weight.y + texture(detail, far.xy).r * weight.z);
		maps.r = smoothstep(0.15, 0.85, maps.r);
	}
	float height = pattern.x < 0.5 ? maps.r : (pattern.x < 1.5 ? maps.g : (pattern.x < 2.5 ? maps.b : (pattern.x < 3.5 ? maps.a : 0.5)));
	if (bump > 0.0) {
		float deep = bump / max(pattern.y, 0.01);
		vec3 dx = dFdx(world);
		vec3 dy = dFdy(world);
		vec3 a = cross(dy, normal);
		vec3 b = cross(normal, dx);
		float size = dot(dx, a);
		normal = normalize(abs(size) * normal - deep * sign(size) * (dFdx(height) * a + dFdy(height) * b) + normal * 1e-9);
	}
	vec3 color = paint.rgb * paint.rgb;
	vec3 base = color * mix(1.0, 0.3 + 1.4 * height, cavity) * state.x * gain * (1.0 - clamp(state.y - 1.0, 0.0, 0.85));
	vec3 shine = color * max(state.y - 1.0, 0.0);
	if (glow > 0.0 && state.y > 0.0 && state.y <= 1.0) {
		float most = max(max(color.r, color.g), max(color.b, 0.02));
		vec3 pure = pow(color / most, vec3(1.8));
		shine += pure * state.y * glow * (0.25 + 0.75 * height) * (0.35 + 0.65 * state.x) * clamp(light_power * 6.0, 0.15, 1.0) * 0.85;
	}
	vec3 lit = light_under(normal, world);
	if (thin > 0.0) {
		lit += light_under(vec3(0.0, 1.0, 0.0), world) * thin;
	}
	return veil(base * lit + shine, world, camera, water_between(camera, world));
}
