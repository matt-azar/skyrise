shader_type spatial;
render_mode shadows_disabled;
// A well under a grating, half full of bilge water. The depth is only drawn: the surface is
// flat, and each dot follows the eye's line down to the water or the planks.
uniform vec2 size = vec2(1.8, 0.9);
uniform float depth = 0.55;
uniform float white = 0.0; // How much of him is there.
uniform vec2 where = vec2(0.0);
varying vec3 at;
varying vec3 eye;

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 ray = normalize(at - eye);
	float down = depth / max(-ray.y, 0.02);
	vec3 side = (sign(ray) * vec3(size.x, 1.0, size.y) * 0.5 - at) / ray;
	float wall = min(ray.x == 0.0 ? 99.0 : side.x, ray.z == 0.0 ? 99.0 : side.z);
	vec3 color;
	float rough = 1.0;
	if (wall < down) {
		vec3 q = at + ray * wall;
		float plank = smoothstep(0.02, 0.08, abs(fract(q.y * 5.5) - 0.5));
		float wet = smoothstep(-depth * 0.35, -depth, q.y);
		color = vec3(0.06, 0.042, 0.028) * (0.6 + 0.6 * noise(vec2((q.x + q.z) * 3.0, q.y * 40.0))) * plank;
		color = mix(color, vec3(0.008, 0.012, 0.008), wet) * (1.0 + q.y * 1.1);
	} else {
		vec3 q = at + ray * down;
		vec2 swell = vec2(noise(q.xz * 7.0 + TIME * 0.25), noise(q.zx * 7.0 - TIME * 0.21)) - 0.5;
		color = vec3(0.006, 0.013, 0.010);
		// Something pale and very large, only a little of which fits.
		vec2 p = q.xz + swell * 0.05 + ray.xz / max(-ray.y, 0.1) * 0.12 - where;
		float body = 1.0 - smoothstep(0.13, 0.27, abs(p.y + 0.05 * sin(p.x * 3.0)));
		float wrinkle = 0.82 + 0.18 * noise(vec2(p.x * 5.0, p.y * 34.0));
		float lid = length((p - vec2(0.12, 0.05)) * vec2(1.0, 1.9));
		vec3 hide = vec3(0.105, 0.12, 0.112) * wrinkle * body;
		hide *= mix(1.0, 0.35, (1.0 - smoothstep(0.075, 0.105, lid)));
		hide = mix(hide, vec3(0.004), 1.0 - smoothstep(0.042, 0.05, lid));
		hide += vec3(0.25) * (1.0 - smoothstep(0.004, 0.008, length(p - vec2(0.125, 0.042))));
		color = mix(color, hide, white * step(0.001, body));
		// The lamps, broken up on top, and a skin of oil.
		float glint = smoothstep(0.93, 1.0, noise(q.xz * vec2(9.0, 26.0) + swell * 3.0 + vec2(TIME * 0.12, 0)));
		color += vec3(1.0, 0.62, 0.28) * glint * 0.12;
		float film = noise(q.xz * 3.0 + swell);
		color += (0.5 + 0.5 * cos(6.283 * (film * 2.0 + vec3(0.0, 0.33, 0.67)))) * 0.012;
	}
	ALBEDO = color;
	EMISSION = color * 0.35;
	ROUGHNESS = rough;
	SPECULAR = 0.0;
}
