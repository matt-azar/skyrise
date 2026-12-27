shader_type spatial;
// One sheet of a coal fire: separate tongues that rise, split and break off at the
// tips. A few sheets behind each other make the fire.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform float seed = 0.0;
/// 1 is a quiet fire. More makes it taller.
uniform float strength = 1.0;
uniform float tongues = 5.0;

float hash(vec2 at) {
	at = round(at * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	at = fract(at * vec2(123.34, 456.21));
	at += dot(at, at + 45.32);
	return fract(at.x * at.y);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(hash(floor(cell + vec2(0, 1) + 0.5)), hash(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void fragment() {
	float up = 1.0 - UV.y;
	float along = (UV.x - 0.5) * 2.0;
	// The hot air bends everything sideways, more toward the top.
	float sway = noise(vec2(UV.x * 3.0 + seed, up * 2.2 - TIME * 1.5)) - 0.5;
	float curl = noise(vec2(UV.x * 9.0 - seed, up * 5.5 - TIME * 3.0)) - 0.5;
	float x = UV.x * tongues + (sway * 1.5 + curl * 0.6) * up;
	// Each tongue has its own height, which rises and falls.
	float which = floor(x);
	float across = abs(fract(x) - 0.5) * 2.0;
	float own = 0.45 + 0.55 * noise(vec2(which * 3.7 + seed, TIME * 1.3));
	float tall = own * (1.0 - 0.6 * along * along) * strength;
	tall = 0.9 * (1.0 - exp(-1.7 * tall)); // A roaring one still fits on the sheet.
	float rise = up / max(tall, 0.02);
	// Neighbors differ in height, so each has to be thin before it meets the next.
	float tongue = (1.0 - rise) * 1.25 - pow(across, 1.35) * (1.15 + rise * 0.5);
	// Between the tongues, low fire joins them.
	float bed = (0.2 - up) * 3.0 * (1.0 - along * along);
	float torn = noise(vec2(UV.x * 14.0 + seed, up * 6.0 - TIME * 3.6)) * 0.65 + noise(vec2(UV.x * 30.0, up * 13.0 - TIME * 6.0)) * 0.35;
	float body = max(tongue, bed) + (torn - 0.55) * (0.35 + min(rise, 1.2) * 0.6);
	// Everything burns out before the sheet ends, which would cut it off square.
	body -= smoothstep(0.72, 0.97, up) * 1.5 + smoothstep(0.7, 1.0, abs(along)) * up * 4.0;
	float edge = smoothstep(1.0, 0.86, abs(along)) * smoothstep(0.0, 0.04, up);
	float heat = smoothstep(0.0, 0.75, body) * edge;
	vec3 color = mix(vec3(0.5, 0.035, 0.0), vec3(0.85, 0.13, 0.004), smoothstep(0.05, 0.55, heat));
	color = mix(color, vec3(1.0, 0.27, 0.012), smoothstep(0.55, 1.0, heat));
	ALBEDO = color * heat * 0.52;
}
