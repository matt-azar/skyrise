shader_type spatial;
// Black carved stone, wet. The points' colors tell how open to the light a place is.
#include "b12_water.gdshaderinc"

uniform vec3 color : source_color = vec3(0.13, 0.122, 0.118);

varying vec3 at;
varying vec3 out_;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_ = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float open_ = clamp(COLOR.r, 0.0, 1.0);
	vec3 n = out_ / max(length(out_), 0.0001);
	vec2 q = abs(n.x) > abs(n.z) ? at.zy : at.xy;
	float soft = wet_cloud(q * 3.1 + at.xz) * 0.6 + wet_cloud(q * 11.0) * 0.4;
	float vein = smoothstep(0.035, 0.0, abs(wet_cloud(q * 1.6 + at.zx * 0.8 + 5.0) - 0.5)) * 0.5;
	float run = wet_cloud(vec2((at.x + at.z) * 15.0, at.y * 1.2 + TIME * 0.8 + soft * 2.0));
	float film = smoothstep(0.42, 0.75, run) * smoothstep(1.0, 0.2, n.y * 0.6);
	film = max(film, smoothstep(0.5, 0.95, n.y) * 0.9);
	ALBEDO = (color * mix(0.55, 1.15, soft) + vec3(0.09, 0.08, 0.07) * vein) * mix(0.22, 1.0, open_);
	ROUGHNESS = mix(mix(0.55, 0.38, soft), 0.12, film);
	SPECULAR = mix(0.25, 0.6, open_);
	AO = mix(0.35, 1.0, open_);
	AO_LIGHT_AFFECT = 0.6;
	vec3 bent = n + vec3(run - 0.5, 0.0, 0.5 - run) * 0.16 * (1.0 - n.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
}
