shader_type spatial;
// Two maps of the city lying over each other in one frame. `blend` goes from the older
// to the newer. A map with a rectangle of its own covers only that part of the frame.

uniform sampler2D older : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D newer : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 older_part = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 newer_part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float blend = 0.0;
// Above 0 the newer one grows from the tower instead of coming up all over.
uniform float grows = 0.0;
uniform vec2 tower = vec2(0.5);
uniform float glow = 0.16;
// The lens: the part of the map in its middle, how much of the map it covers, and how strong it is.
uniform vec2 at = vec2(0.5);
uniform vec2 across = vec2(1.0);
uniform float strength = 0.0;

const vec3 PAPER = vec3(0.77, 0.67, 0.47);

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 n = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(n.x, n.y, f.x), mix(n.z, n.w, f.x), f.y);
}

vec3 seen(sampler2D map, vec4 part, vec2 uv, vec2 dx, vec2 dy) {
	vec2 own = (uv - part.xy) / part.zw;
	vec3 color = textureGrad(map, clamp(own, 0.001, 0.999), dx / part.zw, dy / part.zw).rgb;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.006) / part.zw, own) * smoothstep(vec2(0.0), vec2(0.006) / part.zw, 1.0 - own);
	return mix(PAPER, color, part.z >= 1.0 ? 1.0 : edge.x * edge.y);
}

void fragment() {
	vec2 uv = UV;
	float rim = 0.0;
	if (strength > 0.0) {
		vec2 way = UV * 2.0 - 1.0;
		float r = length(way);
		if (r > 1.0) discard;
		uv = at + way * across / strength * (1.0 + 0.18 * r * r);
		rim = smoothstep(0.9, 1.0, r);
	}
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float k = blend;
	if (grows > 0.0) {
		float far = length((uv - tower) * vec2(1.7778, 1.0)) + (grain(uv * vec2(90.0, 50.0)) - 0.5) * 0.09;
		k = smoothstep(0.0, 0.05, blend * 1.75 - far);
	}
	vec3 paper = mix(seen(older, older_part, uv, dx, dy), seen(newer, newer_part, uv, dx, dy), k);
	paper = mix(paper, vec3(0.02), rim);
	ALBEDO = paper;
	ROUGHNESS = strength > 0.0 ? 0.25 : 0.8;
	SPECULAR = strength > 0.0 ? 0.3 : 0.15;
	EMISSION = paper * glow;
}
