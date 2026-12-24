shader_type spatial;
// Waxed brown linoleum in nine-inch tiles, worn pale where people walked.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 0.46;
uniform vec3 brown : source_color = vec3(0.43, 0.33, 0.235);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = normalize((inverse(MODEL_MATRIX) * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = cross(NORMAL, TANGENT);
}

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = at.xz / tile;
	vec2 cell = floor(uv);
	vec2 edge = min(fract(uv), 1.0 - fract(uv)) * tile;
	float wide = fwidth(at.x) + fwidth(at.z);
	float seam = smoothstep(0.0025 + wide * 0.6, 0.0008, min(edge.x, edge.y)) * clamp(0.02 / max(wide, 0.001), 0.0, 1.0);
	float grain = dot(texture(paint, at.xz * 0.5).rgb, vec3(0.34)) * 1.9;
	float wear = smoothstep(0.35, 0.65, texture(paint, at.xz * 0.043).g);
	// Every other tile is a shade darker, and some were replaced.
	float odd = mod(cell.x + cell.y, 2.0);
	vec3 color = brown * mix(0.9, 1.07, odd) * mix(0.93, 1.06, dice(cell));
	color = mix(color, color * vec3(1.12, 1.16, 1.2), wear);
	color = mix(color, vec3(0.27, 0.27, 0.22), step(0.996, dice(cell + 7.0)));
	color *= grain * mix(1.0, 0.62, seam);
	ALBEDO = color;
	ROUGHNESS = mix(0.24, 0.42, wear) + (1.0 - grain) * 0.2 + seam * 0.3;
	NORMAL_MAP = texture(bumps, at.xz * 0.5).rgb;
	NORMAL_MAP_DEPTH = 0.25;
	SPECULAR = 0.5;
}
