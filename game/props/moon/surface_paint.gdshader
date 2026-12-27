shader_type spatial;
// Everything built that stands outside. MoonSurfaceShape and tools/moon/models/outside_kit.py put the
// paint in the corners: COLOR is the color, UV the roughness and metal (or 1 + glow), COLOR.a says which
// texture lies on it and UV2 where. The textures are made by tools/moon/models/outside_skins.py.
// The sunny ground lights what faces it, and shows in what is polished. No other light here does that.

uniform float day = 1.0; // 0 while it is night.
uniform float bounce = 1.0; // 0 for things in the dark.
uniform float dusty = 0.0; // How high dust clings, in meters above `foot`.
uniform float foot = -0.5;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D panel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D quilt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ribbed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn : filter_linear_mipmap_anisotropic, repeat_enable;

const vec3 GROUND = vec3(0.42, 0.405, 0.37); // What the ground sends back.

varying vec3 place;
varying vec3 shape;

void vertex() {
	place = VERTEX;
	shape = NORMAL;
}

void fragment() {
	vec3 color = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	bool glows = COLOR.a < 0.1; // From outside_kit.py. MoonSurfaceShape writes 1 + glow.
	float glow = glows ? UV.y * 4.0 : max(UV.y - 1.0, 0.0);
	float metal = glow > 0.0 ? 0.0 : clamp(UV.y, 0.0, 1.0);
	float rough = clamp(UV.x, 0.05, 1.0);
	// The texture
	vec3 side = abs(shape);
	bool is_plain = COLOR.a > 0.9 || glows;
	vec2 uv = UV2;
	if (is_plain) {
		uv = side.y > max(side.x, side.z) ? place.xz : (side.x > side.z ? place.zy : place.xy);
		uv *= 1.3;
	}
	vec2 along = dFdx(uv);
	vec2 down = dFdy(uv);
	vec3 skin;
	float depth = 1.0;
	if (is_plain) {
		skin = textureGrad(worn, uv, along, down).rgb;
	} else if (COLOR.a > 0.7) {
		skin = textureGrad(ribbed, uv, along, down).rgb;
	} else if (COLOR.a > 0.5) {
		skin = textureGrad(foil, uv, along, down).rgb;
	} else if (COLOR.a > 0.3) {
		skin = textureGrad(quilt, uv, along, down).rgb;
	} else {
		skin = textureGrad(panel, uv, along, down).rgb;
		depth = 1.25;
	}
	// Which way u and v run over the surface, from how they change on the screen.
	vec3 n = normalize(NORMAL);
	vec3 across = dFdx(VERTEX);
	vec3 up = dFdy(VERTEX);
	vec3 b = cross(up, n);
	vec3 a = cross(n, across);
	vec3 u_way = b * along.x + a * down.x;
	vec3 v_way = b * along.y + a * down.y;
	float most = max(dot(u_way, u_way), dot(v_way, v_way));
	if (most > 1e-16) {
		vec2 slope = (skin.rg * 2.0 - 1.0) * depth;
		n = normalize(n + (u_way * slope.x + v_way * slope.y) * inversesqrt(most));
	}
	NORMAL = n;
	vec3 out_of = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	color *= skin.b * 2.0;
	rough = clamp(rough + (0.5 - skin.b) * 0.7, 0.06, 1.0);
	// Dust
	if (dusty > 0.0) {
		vec3 fine = texture(detail, (side.x > side.z ? place.zy : place.xy) * vec2(0.37, 0.21)).rgb;
		float cling = clamp(1.0 - (place.y - foot) / dusty + (fine.b - 0.5) * 0.9, 0.0, 1.0);
		cling = clamp(cling * cling * 0.75 + smoothstep(0.5, 1.0, out_of.y) * (0.10 + 0.35 * fine.b), 0.0, 1.0);
		color = mix(color, vec3(0.25, 0.24, 0.225), cling);
		rough = mix(rough, 1.0, cling);
		metal *= 1.0 - cling;
	}
	color *= mix(0.68, 1.0, metal); // Sunlight here is hard, and white paint would burn out.
	ALBEDO = color;
	ROUGHNESS = rough;
	METALLIC = metal;
	// The ground as a mirror sees it: bright below the horizon, black sky above.
	vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float below = smoothstep(0.03 + rough * 0.9, -0.03 - rough * 0.9, seen.y);
	if (COLOR.a > 0.5 && COLOR.a < 0.7) {
		below = max(below, 0.2 + 0.25 * skin.g); // Crinkled foil always has a fold that catches the ground.
	}
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0);
	vec3 mirror = mix(vec3(0.04), color, metal);
	mirror += (max(vec3(1.0 - rough), mirror) - mirror) * edge;
	float under = 0.5 - 0.5 * out_of.y;
	EMISSION = GROUND * bounce * day * (color * (1.0 - metal) * (0.16 + 0.92 * under) + mirror * below * 0.75) + color * glow;
}
