shader_type spatial;
render_mode unshaded; // Its light is its own, whatever the hangar or the sky is doing.
// The craft's room: floor, wall and ceiling in one skin. It takes a breath when somebody
// comes in, brightens where they look, and turns clear when asked.

uniform float open = 1.0;
uniform float grow = 0.0;
uniform float clear = 0.0;
uniform float window = 0.0; // A round place in the east wall that turns clear by itself.
uniform float stars = 0.0;
uniform float glow = 0.4;
uniform float dim = 1.0;
uniform vec3 gaze = vec3(0.0, 0.0, -1.0); // The way the visitor looks, a moment ago.
uniform float gazing = 0.0;
uniform vec4 ripple = vec4(0.0, 0.0, 0.0, -1.0); // Where something was touched, and how far it has spread.
uniform vec3 violet : source_color = vec3(0.62, 0.50, 1.0);

varying vec3 place;
varying vec3 world;
varying vec3 facing;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

float way_in(vec3 p) {
	vec3 q = vec3(abs(p.x) - 0.72, 2.9 - p.z, p.y - 2.62);
	const float R = 0.24;
	vec3 e = max(q + R, 0.0);
	return max(length(e) - R, max(q.x, max(q.y, q.z))) + (1.0 - open) * 0.95;
}

void vertex() {
	place = VERTEX;
	facing = NORMAL;
	// Larger than the outside, but never at the hatch, where both can be seen.
	float hatch = smoothstep(0.3, 0.75, VERTEX.z / max(length(VERTEX.xz), 0.01)) * smoothstep(1.0, 2.5, length(VERTEX.xz));
	float high = smoothstep(1.5, 4.2, VERTEX.y);
	VERTEX.y += grow * high * 0.8 * (1.0 - hatch);
	VERTEX.xz *= 1.0 + grow * 0.13 * smoothstep(1.45, 2.4, VERTEX.y) * (1.0 - hatch);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = length(place.xz);
	float turn = atan(place.x, place.z) / TAU;
	bool ground = place.y < 1.405;
	float lip = 0.0;
	if (place.z > 1.8 && open > 0.02) {
		float edge = way_in(place);
		if (edge < 0.0) {
			discard;
		}
		lip = exp(-edge / 0.018) * smoothstep(0.02, 0.2, open);
	}
	// Folds that climb the wall and wind into the crown.
	float climb = ground ? r * 0.10 : 0.37 + (place.y - 1.4) * 0.16;
	float f = fract(9.0 * turn + climb * 1.6 + 0.09);
	float d = min(f, 1.0 - f) / 9.0 * TAU * max(r, 0.02);
	float w = max(fwidth(place.y) + fwidth(r), 0.0008);
	float thin = mix(0.006, 0.0035, clear);
	float rib = 1.0 - smoothstep(thin, thin + w * 1.5, d);
	float cloud = noise(place * 2.3 + vec3(0.0, TIME * 0.05, 0.0));

	float edge_light = 0.0;
	if (clear > 0.001) {
		// The clearing spreads from eye level. The crown and an island under the seat stay.
		float keep = ground ? smoothstep(0.95, 0.35, length(place.xz - vec2(0.0, -1.12))) : smoothstep(3.95, 4.3, place.y);
		float order = keep * 2.0 + 0.16 * cloud + 0.35 * abs(place.y - 2.6) + (ground ? 0.2 : 0.0);
		float gone = clear * 1.45 - order;
		if (gone > 0.0 && (ground || rib < 0.5) && abs(place.y - 1.55) > 0.005) {
			discard;
		}
		edge_light = exp(-abs(gone) / 0.02) * clear + 0.0;
	}
	if (window > 0.001 && place.x > 2.0) {
		float away = length((place - vec3(3.98, 2.75, 0.0)) * vec3(0.5, 1.0, 0.72)) + 0.06 * cloud - window * 0.74;
		if (away < 0.0 && rib < 0.5) {
			discard;
		}
		edge_light += exp(-abs(away) / 0.012);
	}

	// Each fold is lit from one side and falls away on the other.
	vec3 round = normalize(vec3(place.z, 0.0, -place.x) + vec3(1e-5));
	float swell = smoothstep(0.1, 0.8, r) * (ground ? 0.12 : 0.85);
	vec3 n = normalize(normalize(facing) + round * swell * (sin(f * TAU) * 0.55 + (f < 0.5 ? 1.0 : -1.0) * exp(-d / 0.03) * 0.6));
	vec3 skin = mix(vec3(0.60, 0.565, 0.63), vec3(0.72, 0.655, 0.66), cloud);
	skin = mix(skin, vec3(0.31, 0.29, 0.37), ground ? 0.72 : 0.0);
	vec3 lamp = normalize(vec3(0.9, 3.6, -0.6) - place);
	float lit = clamp(dot(n, lamp) * 0.6 + 0.4, 0.0, 1.0);
	float crown = smoothstep(2.6, 4.35, place.y);
	vec3 light = mix(vec3(0.50, 0.44, 0.58), vec3(0.20, 0.165, 0.36), ground ? 0.0 : crown) * lit;
	light *= 1.0 - 0.42 * pow(abs(f * 2.0 - 1.0), 5.0) * smoothstep(0.1, 0.8, r) * (ground ? 0.5 : 1.0); // Deeper toward the seams
	vec3 color = skin * light;
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	vec3 bounce = reflect(look, normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz));
	color += vec3(0.20, 0.18, 0.24) * pow(clamp(bounce.y, 0.0, 1.0), 6.0) * (ground ? 0.55 : 0.25);

	float looked = smoothstep(0.90, 1.0, dot(look, gaze)) * gazing;
	float spread = ripple.w < 0.0 ? 0.0 : exp(-pow((distance(place, ripple.xyz) - ripple.w) * 5.0, 2.0)) * smoothstep(6.5, 0.5, ripple.w);
	// Its own light, coming through the skin: stronger low on the wall, where the floor begins.
	float through = 0.02 + 0.05 * cloud + (ground ? 0.16 * smoothstep(2.4, 3.6, r) : 0.50 * exp(-(place.y - 1.4) / 0.42) + 0.10 * exp(-r * r / 1.2));
	float dark = 1.0 - stars * 0.92;
	color *= dark;
	color += mix(vec3(0.80, 0.72, 0.95), violet, 0.35) * through * (0.55 + glow) * dark;
	color *= dim;
	color += violet * (rib * (0.55 + glow * 1.5) * (0.35 + 0.65 * cloud) * dark * mix(1.0, 0.42, clear) + lip * 0.9 + edge_light * 0.9);
	color += mix(violet, vec3(1.0, 0.92, 0.85), 0.55) * (looked * looked * 0.22 + spread * 0.55) * dark;
	if (stars > 0.01 && !ground) {
		// Not our sky.
		vec3 way = normalize(place - vec3(0.0, 2.0, 0.0));
		way.xz = mat2(vec2(cos(TIME * 0.01), sin(TIME * 0.01)), vec2(-sin(TIME * 0.01), cos(TIME * 0.01))) * way.xz;
		vec3 cell = floor(way * 38.0);
		vec3 inside = fract(way * 38.0) - 0.5;
		float bright = hash(cell);
		float star = step(0.86, bright) * smoothstep(0.24, 0.0, length(inside)) * (0.6 + 0.4 * sin(TIME * (1.0 + bright * 3.0) + bright * 40.0));
		float milk = pow(noise(way * 4.0 + 3.0), 3.0) * smoothstep(0.45, 0.0, abs(dot(way, normalize(vec3(0.5, 0.3, -0.7)))));
		color += stars * smoothstep(1.8, 3.0, place.y) * (mix(vec3(0.75, 0.8, 1.0), vec3(1.0, 0.85, 0.7), fract(bright * 57.0)) * star * 2.2 + violet * milk * 0.5);
	}
	ALBEDO = color;
}
