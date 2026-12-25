shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Specimen 9's body. The mesh is seven skins, one inside the other, and the outer
// ones are cut into hairs. LabLifeNineBody bends the same way in `bend_point`.

uniform sampler2D marks : hint_default_black, filter_linear_mipmap;
uniform vec3 back : source_color = vec3(0.39, 0.31, 0.47);
uniform vec3 belly : source_color = vec3(0.93, 0.84, 0.7);
uniform vec3 hem : source_color = vec3(0.83, 0.58, 0.47);
uniform vec3 face : source_color = vec3(0.8, 0.7, 0.8);
uniform vec3 light : source_color = vec3(0.76, 0.68, 1.0);
uniform float high = 0.46; // The body's height at rest
uniform float tall = 1.0;
uniform float sag = 0.0;
uniform float breath = 0.0;
uniform float twist = 0.0;
uniform vec2 lean = vec2(0.0);
uniform float ripple = 0.0;
uniform float ruffle = 1.0;
uniform float beat = 0.0;
uniform float glow = 0.3;
uniform float flash = 0.0;
uniform float fur = 0.012;

varying vec3 rest;
varying float shell;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	rest = VERTEX;
	shell = COLOR.a;
	float h = clamp(VERTEX.y / high, 0.0, 1.0);
	float edge = max(1.0 - h / 0.2, 0.0);
	edge *= edge;
	vec2 out_way = normalize(VERTEX.xz + vec2(1e-5));
	float wave = sin(UV.x * TAU * 13.0 + ripple) + 0.35 * sin(UV.x * TAU * 5.0 - ripple * 0.7);
	vec3 at = VERTEX + NORMAL * fur * shell * (1.0 - edge * 0.6) * (0.6 + 0.4 * h);
	at.y -= fur * shell * shell * 0.5; // Hair falls.
	at.xz += out_way * edge * (0.018 + 0.011 * wave) * ruffle;
	at.y += edge * max(wave, 0.0) * 0.014 * ruffle;
	float wide = (1.0 + sag * (1.0 - h) * (1.0 - h)) * (1.0 + breath * sin(h * PI)) / sqrt(tall);
	float turn = twist * smoothstep(0.3, 0.8, h);
	mat2 round_ = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn)));
	at.xz = round_ * (at.xz * wide) + lean * h * h * high;
	at.y *= tall;
	VERTEX = at;
	vec3 way = NORMAL;
	way.xz = round_ * way.xz / wide;
	way.y = way.y / tall - dot(lean, way.xz) * 2.0 * h;
	NORMAL = normalize(way);
}

void fragment() {
	float near = 1.0 - smoothstep(2.6, 4.2, length(VERTEX));
	vec3 mark = texture(marks, UV).rgb;
	float shade = 1.0;
	if (shell > 0.01) {
		vec3 grid = rest * mat3(vec3(0.81, 0.33, -0.48), vec3(-0.12, 0.9, 0.42), vec3(0.57, -0.28, 0.77)) * 330.0;
		grid += 1.3 * sin(grid.yzx * 0.71 + 2.0 * sin(grid.zxy * 0.31)); // Or the hairs would stand in rows.
		vec3 cell = floor(grid);
		float number = hash(cell);
		float thick = 0.62 * (1.0 - shell / (0.35 + 0.75 * number));
		if (length(fract(grid) - 0.5) > thick || near <= 0.0) {
			discard;
		}
		shade = mix(1.0, 0.72 + 0.5 * shell + 0.18 * number, near);
	} else {
		shade = mix(1.0, 0.66, near);
	}
	vec3 paint = back * (0.72 + 0.56 * mark.b);
	paint = mix(paint, face, COLOR.b * 0.75);
	paint = mix(paint, belly, COLOR.r);
	paint = mix(paint, hem, COLOR.g * 0.85);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = paint * shade * (1.0 + 0.55 * rim);
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	float wave = pow(0.5 + 0.5 * cos(TAU * (UV.y * 1.3 + mark.g * 0.35 - beat)), 5.0);
	EMISSION = light * mark.r * (glow * (0.35 + 0.65 * wave) + flash * 2.2);
	ALBEDO = mix(ALBEDO, light, mark.r * 0.55);
}
