shader_type spatial;
// A brick shaft under a flat sheet. The view ray is followed down inside a box
// as wide as the sheet, so it has real depth without a hole in the floor.
render_mode unshaded;

uniform float deep = 5.0;
uniform float half_wide = 0.48;
uniform float opened = 0.0; // The eyes at the bottom.
varying vec3 place;
varying vec3 eye;

float random(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 ray = normalize(place - eye);
	vec3 far = vec3(1e5);
	far.x = ((ray.x > 0.0 ? half_wide : -half_wide) - place.x) / ray.x;
	far.z = ((ray.z > 0.0 ? half_wide : -half_wide) - place.z) / ray.z;
	far.y = -deep / min(ray.y, -0.001);
	float reach = min(far.x, min(far.y, far.z));
	vec3 at = place + ray * reach;
	float dark = exp(at.y * 1.1);
	vec3 color;
	if (reach == far.y) {
		vec2 spot = at.xz * 3.0;
		float look = 0.0;
		for (int i = -1; i <= 1; i += 2) {
			vec2 off = spot - vec2(float(i) * 0.32, 0.2);
			float blink = step(0.06, fract(TIME * 0.21));
			look += smoothstep(0.17, 0.12, length(off * vec2(1.0, 1.7 / max(blink, 0.05)))) * smoothstep(0.02, 0.05, abs(off.x));
		}
		color = vec3(0.004) + vec3(0.75, 0.62, 0.2) * look * opened;
	} else {
		bool side = reach == far.x;
		vec2 wall = vec2(side ? at.z : at.x, at.y) * vec2(4.5, 13.0);
		wall.x += 0.5 * mod(floor(wall.y), 2.0);
		vec2 part = fract(wall);
		float mortar = smoothstep(0.0, 0.06, part.x) * smoothstep(0.0, 0.14, part.y);
		color = mix(vec3(0.05, 0.045, 0.04), vec3(0.26, 0.13, 0.09) * (0.6 + 0.6 * random(floor(wall))), mortar) * dark * 0.8;
		if (!side && ray.z < 0.0) { // A ladder on the north side.
			float rung = step(abs(fract(at.y * 3.3) - 0.5), 0.07) * step(abs(at.x), 0.2);
			float rail = step(abs(abs(at.x) - 0.2), 0.022);
			color = mix(color, vec3(0.2, 0.15, 0.1) * dark, max(rung, rail));
		}
	}
	ALBEDO = color;
}
