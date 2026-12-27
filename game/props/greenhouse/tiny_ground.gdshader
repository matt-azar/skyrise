shader_type spatial;
render_mode cull_disabled;
// Moss, gravel and bark in the glass case, wetted by rain and covered by snow.

uniform float wet = 0.0;
uniform float cover = 0.0;

varying vec3 at;
varying vec3 up;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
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
	at = VERTEX;
	up = NORMAL;
}

void fragment() {
	// Every tuft of moss leans and shades a little.
	float fine = noise(at * 900.0);
	float tuft = noise(at * 260.0);
	float patch_shade = noise(at * 45.0);
	vec3 color = pow(COLOR.rgb, vec3(2.2)) * (0.45 + 0.65 * tuft + 0.35 * fine) * (0.8 + 0.45 * patch_shade);
	color *= 1.0 - 0.35 * wet;
	float lies = smoothstep(1.02 - cover * 0.75, 1.27 - cover * 0.75, up.y * 0.75 + tuft * 0.3 + patch_shade * 0.12) * smoothstep(0.0, 0.12, cover);
	color = mix(color, vec3(0.8, 0.85, 0.92) * (0.88 + 0.12 * fine), lies);
	ALBEDO = color;
	vec3 lean = vec3(noise(at * 520.0) - 0.5, 0.0, noise(at * 520.0 + 40.0) - 0.5) * 0.9 * (1.0 - lies * 0.7);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(lean, 0.0)).xyz);
	ROUGHNESS = mix(0.95, 0.35, wet * (1.0 - lies));
	SPECULAR = 0.3;
}
