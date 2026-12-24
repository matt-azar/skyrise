shader_type spatial;
// Old paint on carved wood, in one material for everything tools/pier_carousel makes.
// Each point's color is its paint, and its alpha says what it is: paint 0, leather or
// canvas 0.33, gilt or metal 0.67, glass 1. UV holds how open it is to light, and how much it is rubbed.
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float size = 1.35; // Repeats of the wear in a metre.
instance uniform vec3 tint : source_color = vec3(1.0); // Replaces pure white.
varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 side = pow(abs(normalize(face)), vec3(4.0));
	side /= side.x + side.y + side.z;
	vec3 p = at * size;
	vec3 worn = texture(wear, p.zy).rgb * side.x + texture(wear, p.xz).rgb * side.y + texture(wear, p.xy).rgb * side.z;
	vec3 color = mix(COLOR.rgb, tint, step(0.985, min(COLOR.r, min(COLOR.g, COLOR.b))));
	color = pow(color, vec3(2.2));
	float paint = 1.0 - smoothstep(0.1, 0.25, COLOR.a);
	float metal = smoothstep(0.45, 0.6, COLOR.a) * (1.0 - smoothstep(0.75, 0.9, COLOR.a));
	float glass = smoothstep(0.75, 0.95, COLOR.a);
	float leather = 1.0 - paint - metal - glass;

	float loose = worn.r + UV.y * 0.13;
	float primer = smoothstep(0.745, 0.76, loose) * (paint + metal * 0.7);
	float wood = smoothstep(0.785, 0.81, loose) * (paint + metal * 0.5);
	color = mix(color, vec3(0.50, 0.44, 0.33), primer * paint);
	color = mix(color, vec3(0.22, 0.07, 0.035), primer * metal); // Red clay under the gold
	color = mix(color, vec3(0.16, 0.10, 0.06) * (0.7 + worn.b * 0.6), wood);
	color *= 1.0 + 0.2 * metal * (1.0 - primer);
	color *= 1.0 - 0.6 * worn.g * (paint + leather * 0.5);
	color *= mix(1.0, 0.55, worn.b * worn.b * (1.0 - glass)); // Grime
	float stain = texture(wear, at.xz * 0.23 + at.y * 0.11).b; // Old rain, on canvas and boards
	color = mix(color, color * vec3(0.52, 0.45, 0.36), leather * smoothstep(0.4, 0.75, stain) * 0.85);
	color = mix(color, color * 1.5 + 0.02, leather * UV.y * smoothstep(0.55, 0.8, worn.r));
	float open = UV.x;
	ALBEDO = color * mix(0.42, 1.0, open);
	METALLIC = metal * 0.66 * (1.0 - primer);
	ROUGHNESS = clamp(paint * (0.46 + 0.35 * worn.b + 0.3 * primer) + leather * (0.72 + 0.15 * worn.b) + metal * (0.36 + 0.4 * worn.b) + glass * 0.12, 0.08, 0.95);
	SPECULAR = 0.45;
	AO = mix(0.35, 1.0, open);
	AO_LIGHT_AFFECT = 0.3;
}
