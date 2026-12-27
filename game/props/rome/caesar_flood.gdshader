shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// Water over the bedroom floor in the dream. The color spreads out from the basin.
uniform float clock = 0.0;
uniform float level = 0.0;
uniform float red = 0.0; // Meters from the basin.
uniform float hands = 0.0; // Rings where nobody dips their hands.
uniform vec2 heart = vec2(0.0);
uniform vec4 places[8];
varying vec2 at;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float high(vec2 p) {
	float away = length(p - heart);
	float waves = 0.3 * sin(away * 15.0 - clock * 4.0) * exp(-away * 0.45);
	waves += 0.35 * value(p * 3.0 + clock * 0.25) + 0.2 * value(p * 7.0 - clock * 0.4);
	for (int i = 0; i < 8; i++) {
		float near = length(p - places[i].xy);
		waves += hands * 0.4 * sin(near * 42.0 - clock * 6.0 + float(i)) * exp(-near * 5.5);
	}
	return waves;
}

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float e = 0.02;
	float here = high(at);
	vec2 slope = vec2(high(at + vec2(e, 0.0)) - here, high(at + vec2(0.0, e)) - here) / e;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.045, 1.0, -slope.y * 0.045)), 0.0)).xyz);
	float away = length(at - heart) + (value(at * 1.7 + clock * 0.06) - 0.5) * 1.6 + (value(at * 5.0 - clock * 0.09) - 0.5) * 0.5;
	float is_red = red <= 0.0 ? 0.0 : smoothstep(red, red - 0.55, away);
	float edge = red <= 0.0 ? 0.0 : smoothstep(0.5, 0.0, abs(red - 0.3 - away));
	vec3 color = mix(vec3(0.02, 0.05, 0.075), vec3(0.3, 0.0, 0.01), is_red);
	ALBEDO = color;
	EMISSION = mix(vec3(0.012, 0.03, 0.045), vec3(0.16, 0.0, 0.004), is_red) * (0.4 + here) + vec3(0.25, 0.01, 0.01) * edge * 0.5;
	ROUGHNESS = 0.05;
	METALLIC = 0.2;
	SPECULAR = 0.9;
	ALPHA = level * mix(0.72, 0.93, is_red);
}
