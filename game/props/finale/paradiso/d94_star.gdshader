shader_type spatial;
// All the stars, each a small quad that keeps its size on the screen. Their places, sizes and
// colors are read from a picture made of data/finale/p94_stars.bin.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D stars : filter_nearest, repeat_disable; // Two dots for each star.
uniform mat3 sky = mat3(1.0);
uniform float energy = 1.0;

varying vec3 tone;
varying float big; // 1 for a bright star, which has rays.
varying float size;

void vertex() {
	int i = INSTANCE_ID * 2;
	int wide = textureSize(stars, 0).x;
	vec4 one = texelFetch(stars, ivec2(i % wide, i / wide), 0);
	vec4 two = texelFetch(stars, ivec2((i + 1) % wide, (i + 1) / wide), 0);
	float mag = one.w;
	float dice = two.w;
	float light = pow(10.0, -0.4 * mag);
	big = smoothstep(2.6, 0.2, mag);
	size = 1.5 + 2.8 * smoothstep(6.0, 2.5, mag) + 10.0 * big; // Half the quad, in dots at 1080.
	float shine = 0.34 + 1.9 * pow(abs(light), 0.33) * 1.5;
	shine *= mag > 6.4 ? 0.42 - (mag - 6.4) * 0.09 : 1.0;
	shine *= 1.0 + (0.16 + 0.12 * big) * sin(TIME * (1.2 + dice * 3.7) + dice * 80.0);
	tone = pow(abs(two.rgb), vec3(1.8)) * shine * energy;
	vec3 way = sky * normalize(one.xyz);
	vec4 there = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * way, 1.0);
	float dot_ = max(VIEWPORT_SIZE.y / 1080.0, 0.7);
	there.xy += VERTEX.xy * size * dot_ * 2.0 / VIEWPORT_SIZE * there.w;
	there.z = there.w * 0.0000001; // Behind everything.
	POSITION = there;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * size; // In dots.
	float r = length(p);
	float core = exp(-r * r / mix(1.0, 3.6, big));
	float halo = exp(-r * mix(1.6, 0.42, big)) * 0.32 * big;
	vec2 q = abs(p);
	float rays = (exp(-q.x * 2.1) * exp(-q.y * 0.36) + exp(-q.y * 2.1) * exp(-q.x * 0.36)) * 0.55 * big;
	float ends = smoothstep(size, size * 0.6, r);
	ALBEDO = (tone * (halo + rays) + mix(tone, vec3(dot(tone, vec3(0.34))), 0.25) * core * mix(1.0, 2.2, big)) * ends;
}
