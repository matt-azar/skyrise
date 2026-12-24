shader_type spatial;
render_mode cull_disabled;
// One letter of a split-flap board. UV2.x says which part a vertex belongs to:
// 0 the plate above, 1 the plate below, 2 the flap that falls between them.
// The instance's custom data is: old letter, new letter, when it began to fall, tint.

uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float now = 0.0;
uniform float fall = 0.055;
uniform vec3 ink : source_color = vec3(0.93, 0.92, 0.86);
uniform vec3 other_ink : source_color = vec3(0.96, 0.70, 0.05);

varying flat vec4 cell;
varying flat float part;
varying float reach; // 0 at the hinge, 1 at the far edge.
varying float across;

void vertex() {
	cell = INSTANCE_CUSTOM;
	part = UV2.x;
	reach = UV2.y;
	across = UV.x;
	if (part > 1.5) {
		float t = clamp((now - cell.z) / fall, 0.0, 1.0);
		float turn = PI * t * t * (1.6 - 0.6 * t);
		float y = VERTEX.y;
		VERTEX.y = y * cos(turn);
		VERTEX.z += y * sin(turn) + 0.0012;
		NORMAL = vec3(0.0, sin(turn), cos(turn));
	}
}

float letter(float which, vec2 at) {
	vec2 place = vec2(mod(which, 8.0), floor(which / 8.0));
	return texture(letters, (place + clamp(at, 0.01, 0.99)) / vec2(8.0, 6.0)).r;
}

void fragment() {
	bool upper = part < 0.5 || (part > 1.5 && FRONT_FACING);
	float which = part < 0.5 ? cell.y : part < 1.5 ? cell.x : FRONT_FACING ? cell.x : cell.y;
	float ink_here = letter(which, vec2(across, upper ? 0.5 - reach * 0.5 : 0.5 + reach * 0.5));
	float crease = smoothstep(0.0, 0.05, reach);
	vec3 color = cell.w > 0.5 ? other_ink : ink;
	vec3 plate = vec3(0.021, 0.022, 0.024) * mix(0.25, 1.0, crease) * (upper ? 1.0 : 1.35);
	ALBEDO = mix(plate, color * 0.85, ink_here * mix(0.4, 1.0, crease));
	EMISSION = color * ink_here * crease * 0.22;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
}
