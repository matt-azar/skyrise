shader_type spatial;
// The front of a safe deposit box: a beveled plate, its number, two locks. Drawn by
// the hundred, with the number in the instance's data.

uniform sampler2D digits : filter_linear_mipmap_anisotropic;
uniform vec3 metal : source_color = vec3(0.62, 0.5, 0.33);
uniform vec2 size = vec2(0.27, 0.14);
uniform float polish = 0.34;

varying vec3 at;
varying vec3 facing;
varying flat float number;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	number = floor(INSTANCE_CUSTOM.x + 0.5);
}

float ring(vec2 p, vec2 c, float r, float soft) {
	return 1.0 - smoothstep(r - soft, r + soft, length(p - c));
}

void fragment() {
	ALBEDO = metal;
	METALLIC = 0.82;
	ROUGHNESS = polish;
	if (facing.z > 0.5) {
		vec2 p = at.xy;
		vec2 edge = size * 0.5 - abs(p);
		float soft = max(fwidth(p.x) + fwidth(p.y), 0.0004);
		float inner = min(edge.x, edge.y);
		float jitter = fract(sin(number * 91.7) * 4371.3);
		vec3 color = metal * (0.82 + 0.25 * jitter);
		float brush = fract(sin(floor(p.y * 900.0) * 12.98) * 437.5);
		color *= 0.94 + 0.08 * brush * clamp(0.0008 / soft, 0.0, 1.0);
		float bevel = smoothstep(0.012 + soft, 0.012, inner) * step(0.005, inner);
		vec2 way = edge.x < edge.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y));
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(way * bevel * 0.7, 0.0, 0.0)).xyz);
		color *= mix(0.25, 1.0, smoothstep(0.0012, 0.004 + soft, inner));
		// The number plate.
		vec2 plate = vec2(size.x * 0.23, 0.0);
		vec2 q = p + plate;
		float plaque = step(abs(q.x), 0.047) * step(abs(q.y), 0.02);
		color = mix(color, vec3(0.05, 0.045, 0.04), plaque);
		ROUGHNESS = mix(ROUGHNESS, 0.6, plaque);
		METALLIC = mix(METALLIC, 0.1, plaque);
		float count = number >= 1000.0 ? 4.0 : number >= 100.0 ? 3.0 : number >= 10.0 ? 2.0 : 1.0;
		vec2 cell = vec2((q.x / 0.019) + count * 0.5, q.y / 0.034 + 0.5);
		if (cell.x > 0.0 && cell.x < count && cell.y > 0.0 && cell.y < 1.0) {
			float place = count - 1.0 - floor(cell.x);
			float digit = mod(floor(number / pow(10.0, place)), 10.0);
			float ink = textureGrad(digits, vec2((digit + 0.12 + fract(cell.x) * 0.76) / 10.0, 1.0 - cell.y), vec2(dFdx(p.x) * 4.0, 0.0), vec2(0.0, dFdy(p.y) * 29.0)).r;
			color = mix(color, vec3(0.86, 0.74, 0.5), ink);
		}
		// Two locks: the guard's and the customer's.
		for (int i = 0; i < 2; i++) {
			vec2 c = vec2(size.x * (0.14 + 0.2 * float(i)), 0.0);
			float rim = ring(p, c, 0.0165, soft);
			float face = ring(p, c, 0.0135, soft);
			color = mix(color, metal * 0.35, rim);
			color = mix(color, metal * 1.25, face);
			float slot = max(ring(p, c + vec2(0.0, 0.003), 0.0036, soft), step(abs(p.x - c.x), 0.0014) * step(abs(p.y - c.y + 0.002), 0.0065));
			color = mix(color, vec3(0.01), slot);
		}
		ALBEDO = color;
	}
}
