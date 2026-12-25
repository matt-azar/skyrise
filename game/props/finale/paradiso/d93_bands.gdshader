shader_type spatial;
// Rings within rings: the floor of the garth, the crown above and the great rings outside.
// Each is laid out in bands by its distance from the middle, and each band is one of the friezes
// in art/textures/finale_d93/strips.png (tools/finale/d93_strips.py).
render_mode ambient_light_disabled, cull_disabled;
#include "d93_light.gdshaderinc"

uniform sampler2DArray strips : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int count = 1;
uniform vec4 band[12]; // From and to, in meters from the middle, which frieze, and how often it goes round. Below 0 it is turned to face the middle.
uniform vec4 ground[12] : source_color; // The color under the relief. Alpha is how much of the leaf is left.
uniform float relief = 1.0;
uniform float grooves = 0.0; // Fine engraved lines, so many a meter.
uniform float spin = 0.0; // Radians a second.
uniform float glow = 0.0; // Light that comes through, as through thin shell.
uniform float worn = 0.35;
uniform float leaf_size = 0.13;
uniform float inner_shade = 0.0; // Meters of shade along the outer edge, under the arcade.

varying vec3 at;
varying vec3 facing;
varying float gilt;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	float r = length(at.xz);
	vec2 out_ = at.xz / max(r, 0.001);
	vec3 around = vec3(out_.y, 0.0, -out_.x);
	vec3 across = normalize(cross(around, facing) + vec3(1e-12));
	if (dot(across.xz, out_) < 0.0) {
		across = -across;
	}
	float turn = atan(at.x, at.z) / 6.2831853 + spin * TIME / 6.2831853;
	vec2 dt = vec2(dFdx(turn), dFdy(turn));
	dt -= round(dt);
	vec2 dr = vec2(dFdx(r), dFdy(r));
	vec4 own = vec4(0.5, 0.5, 0.85, 1.0);
	vec4 below = vec4(1.0);
	float wide = 1.0;
	float edge = 1.0;
	for (int i = 0; i < count; i++) {
		vec4 b = band[i];
		if (r >= b.x && r < b.y) {
			wide = b.y - b.x;
			vec2 uv = vec2(turn * b.w, (r - b.x) / wide);
			float way = sign(b.w);
			uv.y = way < 0.0 ? 1.0 - uv.y : uv.y;
			own = textureGrad(strips, vec3(uv, b.z), vec2(dt.x * b.w, way * dr.x / wide), vec2(dt.y * b.w, way * dr.y / wide));
			own.rg = way < 0.0 ? 1.0 - own.rg : own.rg;
			below = ground[i];
			edge = min(r - b.x, b.y - r);
			break;
		}
	}
	vec2 slope = (own.rg - 0.5) / 0.30 * relief;
	float fine = 0.0;
	if (grooves > 0.0) {
		float line = r * grooves;
		float clear = clamp(1.0 - fwidth(line) * 1.2, 0.0, 1.0);
		fine = sin(line * 6.2831853) * clear;
		slope.y += fine * 0.10;
	}
	float open = own.b * mix(0.82, 1.0, smoothstep(0.0, 0.10, edge));
	if (inner_shade > 0.0) {
		open *= mix(0.45, 1.0, smoothstep(0.0, inner_shade, band[count - 1].y - r));
	}
	vec3 stone = d93_ivory(texture(stone_color, at.xz * 0.31).rgb);
	float cloud = d93_cloud(at * vec3(0.9, 0.9, 0.9)) * 0.6 + d93_cloud(at * 5.3) * 0.4;
	vec2 tilt;
	vec3 leaf = d93_leaf(vec2(turn * 6.2831853 * (floor(r) + 0.5), r), leaf_size, worn, cloud * 0.75 + (own.b - 0.7) * 0.9 + (stone.r - 0.8) * 0.8, tilt);
	float gold = own.a * below.a * smoothstep(0.93, 0.80, cloud * (1.0 + worn * 0.25));
	vec3 paint = below.rgb * mix(0.70, 1.12, cloud) * mix(vec3(1.0), stone * 1.1, 0.6);
	vec3 color = mix(paint, leaf, gold);
	slope += tilt * 0.10 * gold;
	vec3 bent = normalize(n + around * slope.x + across * slope.y);
	vec3 view = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(at, 1.0)).xyz);
	vec3 world = normalize(mat3(MODEL_MATRIX) * bent);
	float rim = pow(1.0 - clamp(dot(world, view), 0.0, 1.0), 4.0);
	vec3 seen = d93_mirror(reflect(-view, world), 0.25);
	ALBEDO = color * mix(1.0, 0.55, gold);
	NORMAL = normalize((VIEW_MATRIX * vec4(world, 0.0)).xyz);
	gilt = gold;
	EMISSION = color * d93_around(world, open) * mix(1.0, 0.45, gold)
			+ seen * mix(vec3(0.012 + 0.07 * rim), leaf * 0.62, gold) * open * open
			+ glow * color * mix(vec3(1.0, 0.9, 0.7), vec3(1.0), gold) * open;
	ROUGHNESS = 0.5;
}

#include "d93_sun.gdshaderinc"
