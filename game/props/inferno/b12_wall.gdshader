shader_type spatial;
// The paper of B12, with water running down it.
#include "b12_water.gdshaderinc"

uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paper_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paper_rough : filter_linear_mipmap, repeat_enable;

varying vec3 at;
varying vec3 out_;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_ = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(out_);
	bool wide = abs(n.x) < 0.7;
	float along = wide ? at.x : at.z;
	vec2 uv = vec2(along, -at.y) * 0.25;
	vec3 color = texture(paper, uv).rgb;
	vec3 grain = texture(paper_normal, uv).xyz * 2.0 - 1.0;
	float rough = texture(paper_rough, uv).r;
	float far = distance(CAMERA_POSITION_WORLD, at);
	// Threads of water: one in each strip, which wanders and carries drops down.
	float bend = 0.0;
	float film = 0.0;
	if (far < 18.0) {
		for (int layer = 0; layer < 2; layer++) {
			float size = layer == 0 ? 0.21 : 0.13;
			float x = along + 0.035 * sin(at.y * 2.3 + float(layer) * 2.0) + 0.02 * wet_cloud(vec2(at.y * 3.0, float(layer) * 9.0));
			float strip = floor(x / size);
			float own = wet_hash(vec2(strip, float(layer) * 17.0 + (wide ? 3.0 : 5.0)));
			float off = (fract(x / size) - 0.3 - 0.4 * own) * size;
			float fall = at.y * (0.55 + 0.3 * own) + TIME * (0.35 + 0.5 * own) + own * 31.0;
			float drop = fract(fall);
			float width = mix(0.0035, 0.011, smoothstep(0.86, 0.97, 1.0 - drop) * smoothstep(1.0, 0.985, 1.0 - drop));
			float thread = smoothstep(width * 1.6, 0.0, abs(off)) * step(0.35, own) * mix(0.55, 1.0, step(0.86, 1.0 - drop));
			film = max(film, thread);
			bend += clamp(off / width, -1.0, 1.0) * thread;
		}
		film *= smoothstep(18.0, 9.0, far);
		bend *= smoothstep(18.0, 9.0, far);
	}
	float damp = smoothstep(0.35, 0.7, wet_cloud(vec2(along * 1.1, at.y * 0.35)));
	ALBEDO = color * mix(1.0, 0.62, damp) * mix(1.0, 0.75, film);
	ROUGHNESS = mix(mix(rough, 0.34, damp), 0.06, film);
	vec3 side = wide ? vec3(sign(n.z), 0.0, 0.0) : vec3(0.0, 0.0, -sign(n.x));
	vec3 bent = normalize(n + side * (grain.x * 0.6 * (wide ? sign(n.z) : -sign(n.x)) + bend * 0.7) + vec3(0.0, grain.y * 0.6, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
}
