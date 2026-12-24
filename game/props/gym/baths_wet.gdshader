shader_type spatial;
// Glazed tile under the water of a plunge: bent by the ripples, tinted by the
// depth, with a net of light moving over it. Above the water it is plain tile.

uniform sampler2D tiles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D net : repeat_enable, filter_linear_mipmap;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform vec3 paint : source_color = vec3(0.86, 0.94, 0.9);
uniform vec3 deep : source_color = vec3(0.10, 0.62, 0.52);
uniform float size = 1.66; // Of the tile picture: repeats in a meter.
uniform float surface = 1.03; // Meters above the plunge's own floor.
uniform float glow = 0.5;

varying vec3 place;
varying vec3 face;
varying float under;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize(mat3(MODEL_MATRIX) * NORMAL);
	under = surface - VERTEX.y;
}

void fragment() {
	float wet = smoothstep(-0.004, 0.004, under);
	vec2 sway = texture(waves, place.xz * 0.45 + TIME * vec2(0.021, 0.013)).rg - texture(waves, place.xz * 0.4 - TIME * vec2(0.017, 0.022)).gr;
	vec3 at = place + vec3(sway.x, sway.y * 0.6, sway.y) * 0.05 * wet * clamp(under * 3.0, 0.0, 1.0);
	vec3 way = pow(abs(face), vec3(8.0));
	way /= way.x + way.y + way.z;
	vec3 color = texture(tiles, at.zy * size).rgb * way.x + texture(tiles, at.xz * size).rgb * way.y + texture(tiles, at.xy * size).rgb * way.z;
	color *= paint;
	vec2 on = at.xz + at.y * vec2(0.5, 0.35);
	float light = min(texture(net, on * 0.62 + TIME * vec2(0.022, 0.011)).r, texture(net, on * 0.5 - TIME * vec2(0.014, 0.024) + 0.4).r);
	float depth = clamp(under, 0.0, 2.0) * wet;
	color = mix(color, color * deep, 1.0 - exp(-depth * 1.5));
	ALBEDO = color;
	ROUGHNESS = mix(0.22, 0.6, wet);
	SPECULAR = mix(0.5, 0.1, wet);
	EMISSION = color * glow * wet * (0.35 + light * 1.7 * smoothstep(0.0, 0.25, depth));
}
