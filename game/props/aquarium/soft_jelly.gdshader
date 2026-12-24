shader_type spatial;
// A jelly: bell, arms and tentacles in one mesh, clear without any sorting.
// UV is around and along, UV2.x says which part: 0 bell, 1 arm, 2 tentacle.
// Each one's INSTANCE_CUSTOM is its beat, its own number, and which way it leans.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform int kind = 0; // 0 moon jelly, 1 sea nettle, 2 comb jelly
uniform vec3 back : source_color = vec3(0.02, 0.1, 0.3);
uniform vec3 song_color : source_color = vec3(1.0);
uniform float sing = 0.0;
uniform float bright = 1.0;
uniform float glow = 0.0;
uniform vec3 middle; // The column's, in the world.
uniform float strike = -9.0; // How high the ripple is.

varying float seed;
varying float squeezed;
varying vec3 world;

float squeeze(float beat) {
	float t = fract(beat);
	return t < 0.32 ? smoothstep(0.0, 0.32, t) : 1.0 - smoothstep(0.32, 0.95, t);
}

void vertex() {
	float beat = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y * 40.0;
	vec2 lean = INSTANCE_CUSTOM.zw * 2.0 - 1.0;
	float along = UV.y;
	float part = UV2.x;
	float strength = kind == 2 ? 0.05 : (kind == 1 ? 0.36 : 0.3);
	if (part < 0.5) {
		float c = squeeze(beat - along * 0.12);
		squeezed = c;
		float edge = smoothstep(0.1, 1.0, along);
		VERTEX.xz *= 1.0 - strength * c * edge + strength * 0.25 * edge * (1.0 - c);
		VERTEX.y += strength * c * (0.4 - 0.9 * edge);
		// The rim is never quite round.
		VERTEX.y += sin(UV.x * TAU * 8.0 + seed) * 0.025 * edge * edge * (kind == 2 ? 0.0 : 1.0);
	} else {
		float late = squeeze(beat - 0.12 - along * 0.9);
		squeezed = late;
		float open = 1.0 - strength * squeeze(beat - 0.12) + strength * 0.25;
		float start = part < 1.5 ? 1.0 : open;
		VERTEX.xz *= mix(start, start * (0.75 + 0.25 * late), min(along * 2.0, 1.0));
		float loose = along * (part < 1.5 ? 0.42 : 0.75) * (kind == 1 ? 1.0 : 0.38);
		float a = seed + UV2.y * 9.0;
		VERTEX.x += loose * (sin(TIME * 0.7 - along * 5.0 + a) * 0.5 + sin(TIME * 0.41 - along * 9.0 + a * 1.7) * 0.22);
		VERTEX.z += loose * (cos(TIME * 0.62 - along * 4.4 + a * 1.3) * 0.5 + cos(TIME * 0.37 - along * 8.0 + a) * 0.22);
		VERTEX.xz -= lean * along * along * (kind == 1 ? 1.7 : 0.5);
		VERTEX.y += late * 0.16 * along - strength * 0.3 * squeeze(beat);
		if (part < 1.5) { // Frills.
			float ruffle = sin(along * (kind == 1 ? 58.0 : 26.0) + UV2.y * 20.0 + UV.x * 2.0 - TIME * 0.6) * (UV.x * 2.0 - 1.0);
			VERTEX += NORMAL * ruffle * 0.085 * (1.0 - along * 0.6);
		}
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Nothing goes through the glass.
	vec2 off = world.xz - middle.xz;
	world.xz = middle.xz + off * min(1.0, 0.525 / max(length(off), 0.001));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

vec3 rainbow(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float rim = pow(1.0 - facing, 2.2);
	float along = UV.y;
	float part = UV2.x;
	vec3 light = vec3(0.0);
	float cover = 0.0;
	if (part < 0.5 && kind == 0) {
		float spokes = pow(abs(sin(UV.x * TAU * 32.0)), 6.0) * smoothstep(0.35, 0.95, along);
		light = vec3(0.42, 0.62, 1.0) * (0.10 + rim * 0.75) + vec3(0.7, 0.8, 1.0) * spokes * 0.09;
		light += vec3(0.75, 0.85, 1.0) * smoothstep(0.93, 1.0, along) * 0.35;
		// Four rings in the middle, as moon jellies have.
		vec2 flat_at = vec2(cos(UV.x * TAU), sin(UV.x * TAU)) * along;
		vec2 petal = abs(flat_at);
		petal = petal.x > petal.y ? petal : petal.yx;
		float ring = length((petal - vec2(0.33, 0.0)) * vec2(1.0, 0.85));
		float loop = smoothstep(0.055, 0.02, abs(ring - 0.135)) * smoothstep(0.17, 0.27, petal.x);
		light += vec3(0.95, 0.5, 0.95) * loop * 0.6;
		cover = 0.12 + rim * 0.3 + loop * 0.35;
	} else if (part < 0.5 && kind == 1) {
		float stripe = pow(abs(cos(UV.x * TAU * 8.0)), 9.0) * smoothstep(0.12, 0.6, along);
		light = mix(vec3(1.0, 0.45, 0.09), vec3(0.75, 0.16, 0.03), stripe) * (0.30 + rim * 0.75);
		light += vec3(1.0, 0.72, 0.35) * smoothstep(0.92, 1.0, along) * 0.4;
		cover = 0.45 + rim * 0.35 + stripe * 0.15;
	} else if (part < 0.5) {
		float row = UV.x * 8.0;
		float near_row = abs(fract(row) - 0.5);
		float on_row = smoothstep(0.16, 0.06, near_row) * smoothstep(0.05, 0.2, along) * smoothstep(0.97, 0.8, along);
		float teeth = 0.45 + 0.55 * pow(abs(sin(along * 95.0)), 0.7);
		float run = along * 2.6 - TIME * 0.55 + floor(row) * 0.13 + seed;
		float flash = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(along * 11.0 - TIME * 3.4 + floor(row)), 2.0);
		light = vec3(0.4, 0.65, 0.9) * (0.035 + rim * 0.7);
		light += (rainbow(run) * 1.5 + 0.12) * on_row * teeth * flash;
		cover = 0.06 + rim * 0.3 + on_row * 0.3;
	} else if (part < 1.5) {
		float side = abs(UV.x * 2.0 - 1.0);
		float lace = 0.55 + 0.45 * sin(along * 120.0 + side * 9.0 + seed);
		vec3 paint = kind == 1 ? vec3(1.0, 0.62, 0.36) : (kind == 2 ? vec3(0.5, 0.75, 1.0) : vec3(0.72, 0.74, 1.0));
		light = paint * mix(0.42, 0.24 + 0.4 * lace, side) * (1.0 - along * 0.75);
		cover = (kind == 1 ? 0.35 : 0.12) * (1.0 - along);
	} else {
		vec3 paint = kind == 1 ? vec3(0.95, 0.3, 0.1) : vec3(0.6, 0.75, 1.0);
		float fade = pow(1.0 - along, 0.8);
		light = paint * fade * (kind == 1 ? 0.62 : 0.34);
		cover = fade * 0.3;
	}
	// Singing lights them from inside, and the ripple passes through them.
	float ripple = exp(-pow((world.y - strike) * 3.2, 2.0));
	float grey = dot(light, vec3(0.4, 0.4, 0.2));
	light *= 0.8 + 0.4 * squeezed;
	light += song_color * grey * (sing * (0.5 + 1.0 * squeezed) + ripple * 1.4) * (kind == 2 ? 0.45 : 1.0);
	light *= mix(max(bright, 0.10), 1.0, max(glow * 0.8, sing * 0.7)) * 1.35;
	// Water between the jelly and the glass.
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - middle);
	float deep = clamp(0.5 - dot((world - middle).xz, normalize(to_camera.xz + 0.0001)) / 1.0, 0.0, 1.0);
	float kept = 1.0 - deep * 0.45;
	ALBEDO = light * kept;
	ALPHA = clamp(cover * kept, 0.0, 1.0);
}
