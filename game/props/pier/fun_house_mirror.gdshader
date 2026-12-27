shader_type spatial;
// A bent mirror. `seen` is the pier as a flat mirror here would show it. Each dot is
// taken from where its ray would land about `depth` metres away after the bend.
uniform sampler2D seen : source_color, repeat_disable, filter_linear_mipmap;
uniform float live = 0.0; // 0 shows only the room's soft reflection.
uniform vec2 bend = vec2(0.0); // Bulge across and up: above 0 shrinks, below 0 enlarges, then turns over.
uniform vec3 waves = vec3(0.0); // Strength, per metre, and across (0) or up (1).
uniform float middle = 1.35; // Height of the bulge.
uniform float depth = 4.5;
uniform mat4 to_lens;
uniform vec2 window; // Size of the picture on the plane of the glass, in metres.
uniform vec2 offset;
uniform float near;
varying vec3 place;
varying vec3 eye;
varying vec3 world;

void vertex() {
	place = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.55);
}

float soft(vec2 p) {
	vec2 c = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(c), hash(floor(c + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(c + vec2(0, 1) + 0.5)), hash(floor(c + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 at = vec2(place.x, place.y - middle);
	vec2 slope = at * bend;
	slope += waves.x * sin(waves.y * (waves.z > 0.5 ? at.yy : at.yx)) * (waves.z > 0.5 ? vec2(1.0, 0.0) : vec2(0.35, 1.0));
	slope += 0.004 * vec2(sin(at.y * 9.0), sin(at.x * 7.0)); // Old glass.
	vec3 n = normalize(vec3(slope, 1.0));
	vec3 off = reflect(normalize(place - eye), n);
	vec3 land = place + off * depth / max(off.z, 0.25);
	vec3 lens = (to_lens * MODEL_MATRIX * vec4(land, 1.0)).xyz;
	vec2 uv = (lens.xy * near / max(-lens.z, 0.01) - offset) / window;
	vec2 past = smoothstep(vec2(0.5), vec2(0.42), abs(uv)); // Beyond the picture it is dark.
	vec3 shown = texture(seen, vec2(0.5 + uv.x, 0.5 - uv.y)).rgb * past.x * past.y;
	vec2 edges = min(UV, 1.0 - UV);
	float edge = min(edges.x, edges.y * 2.0);
	float grain = soft(world.zy * 8.0) * 0.35 + soft(world.zy * 27.0) * 0.35 + soft(world.zy * 80.0) * 0.3;
	float spots = smoothstep(0.6, 0.95, grain + 0.32 * exp(-edge * 18.0));
	float dust = clamp(spots * 0.8 + 0.4 * exp(-edge * 60.0) + 0.03, 0.0, 0.9);
	ALBEDO = mix(mix(vec3(0.62, 0.66, 0.63), vec3(0.0), live), vec3(0.09, 0.07, 0.05), dust);
	METALLIC = 1.0 - dust;
	ROUGHNESS = mix(0.12, 0.7, dust);
	SPECULAR = 0.5 * (1.0 - live);
	EMISSION = shown * vec3(0.84, 0.9, 0.86) * live * (1.0 - dust);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
}
