shader_type spatial;
// Cheese, crust, cake and roast: a color that wanders, with blots, veins, holes and layers.
// It is cut from the solid, so a slice shows the inside it was cut from.

uniform vec3 base : source_color = vec3(0.9, 0.8, 0.55);
uniform vec3 other : source_color = vec3(0.8, 0.65, 0.4);
uniform vec3 spot : source_color = vec3(0.3, 0.4, 0.45);
uniform float grain = 30.0; // How fine the wandering is, in turns to a meter.
uniform float blots : hint_range(0.0, 1.0) = 0.0;
uniform float blot_grain = 60.0;
uniform float veins : hint_range(0.0, 1.0) = 0.0;
uniform float holes : hint_range(0.0, 1.0) = 0.0;
uniform float hole_grain = 70.0;
uniform float layer_at = -1.0; // The height of one dark layer, in meters, or below 0 for none.
uniform float layer_every = 0.0; // Or stripes this far apart.
uniform float layer_wide = 0.0015;
uniform float shine : hint_range(0.0, 1.0) = 0.2;
uniform float bumps = 0.15;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX + 5.0;
}

void fragment() {
	float wander = noise(at * grain) * 0.6 + noise(at * grain * 2.7) * 0.4;
	vec3 made = mix(base, other, smoothstep(0.25, 0.75, wander));
	float blot = smoothstep(1.02 - blots, 1.12 - blots, noise(at * blot_grain) * 0.7 + noise(at * blot_grain * 2.3) * 0.3);
	made = mix(made, spot, blot * step(0.001, blots));
	float vein = 1.0 - smoothstep(0.0, 0.07, abs(noise(at * 34.0) - 0.5)) ;
	vein *= smoothstep(0.42, 0.62, noise(at * 47.0 + 9.0));
	made = mix(made, spot, vein * veins);
	float hole = smoothstep(1.0 - holes * 0.45, 1.03 - holes * 0.45, noise(at * hole_grain + 3.0)) * step(0.001, holes);
	made *= 1.0 - 0.5 * hole;
	float height = at.y - 5.0 + (noise(at * 40.0) - 0.5) * 0.003;
	if (layer_at > 0.0) {
		made = mix(made, spot, 1.0 - smoothstep(layer_wide * 0.6, layer_wide, abs(height - layer_at)));
	}
	if (layer_every > 0.0) {
		made = mix(made, spot, 1.0 - smoothstep(layer_wide * 0.7, layer_wide, abs(mod(height, layer_every) - layer_every * 0.5)));
	}
	vec3 step_x = dFdx(VERTEX);
	vec3 step_y = dFdy(VERTEX);
	float rough = wander + vein * 0.5 * veins - hole;
	vec3 slope = cross(step_y, NORMAL) * dFdx(rough) + cross(NORMAL, step_x) * dFdy(rough);
	float size = dot(step_x, cross(step_y, NORMAL));
	NORMAL = normalize(max(abs(size), 1e-12) * NORMAL - sign(size) * slope * bumps * 0.01);
	ALBEDO = made;
	ROUGHNESS = mix(0.85, 0.2, shine) + blot * 0.1;
	SPECULAR = 0.35 + shine * 0.2;
}
