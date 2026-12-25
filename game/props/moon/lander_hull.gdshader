shader_type spatial;
// Katydid's outside, and what stands on the pads. Every corner carries its color, how crinkled
// its foil is (alpha), roughness and metal (UV) and whether it glows (UV2). There is nothing to
// reflect up here but gray ground below and a black sky above, so that is drawn in directly.
render_mode ambient_light_disabled, specular_disabled;

uniform sampler2D crinkle : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_at = vec3(-0.9487, 0.1908, -0.2520);
uniform float sunlit = 1.0; // Less in the shadow of a hill, and at night.
uniform float lamps = 1.0;

varying vec3 at;
varying vec3 facing;
varying float metal;
varying float gloss;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
}

void fragment() {
	float foil = COLOR.a;
	vec3 side = abs(facing);
	vec2 sheet = side.y > max(side.x, side.z) ? at.xz : (side.x > side.z ? at.zy : at.xy);
	vec2 fold = texture(crinkle, sheet * 1.05 + side.xz * 0.3).rg * 2.0 - 1.0;
	fold += (texture(crinkle, sheet * 2.9).rg * 2.0 - 1.0) * 0.5;
	vec3 across = side.y > 0.9 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), facing));
	vec3 n = normalize(facing + (across * fold.x + cross(facing, across) * fold.y) * foil * 0.85);
	vec3 seen = normalize((MODEL_NORMAL_MATRIX * n));
	NORMAL = normalize((VIEW_MATRIX * vec4(seen, 0.0)).xyz);
	vec3 look = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	vec3 back = reflect(look, seen);
	metal = UV.y;
	gloss = UV.x;
	float soft = 0.06 + gloss * 0.5;
	float ground = smoothstep(soft, -soft, back.y) * (0.72 + 0.28 * dot(normalize(back.xz + 0.0001), -sun_at.xz));
	vec3 land = vec3(0.50, 0.485, 0.455) * ground * sunlit + vec3(0.045, 0.045, 0.05);
	float below = 0.5 - 0.5 * seen.y;
	vec3 plain = vec3(0.17, 0.165, 0.155) * below * sunlit + vec3(0.022, 0.026, 0.034);
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * mix(plain, land, metal);
	EMISSION += COLOR.rgb * step(0.5, UV2.x) * 2.2 * lamps;
	ROUGHNESS = 1.0;
}

void light() {
	float in_light = max(dot(NORMAL, LIGHT), 0.0);
	vec3 half_way = normalize(LIGHT + VIEW);
	float sharp = mix(90.0, 6.0, clamp(gloss * 1.4, 0.0, 1.0));
	float glint = pow(max(dot(NORMAL, half_way), 0.0), sharp) * (sharp + 8.0) / 25.0 * step(0.0001, in_light);
	vec3 lit = LIGHT_COLOR * ATTENUATION * sunlit;
	DIFFUSE_LIGHT += lit * (in_light * mix(1.0, 0.30, metal) + glint * metal * 0.55) / PI;
	SPECULAR_LIGHT += lit * glint * (1.0 - metal) * 0.03;
}
