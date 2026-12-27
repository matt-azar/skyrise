shader_type spatial;
// The ground of B9: packed earth, stones, mud with water standing in it and bare rock, all in
// one, so that rooms run into each other. The map says what lies where, seen from above, and
// each layer comes through between the bumps of the one below. tools/assets/deep_ground.py
// makes the pictures. In their alpha is how high they are.

const vec2 CORNER = vec2(-42.0, -20.0); // The map's, on the floor plan.
const vec2 SIZE = vec2(64.0, 56.0);

uniform sampler2D map : filter_linear, repeat_disable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stony : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stony_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 rock_tint = vec3(0.8, 0.9, 1.0);

// The lamps of the piles' room: where they hang, how high over the floor and how strong. They are
// baked, so the water has to be told of them. As in tools/floors/basement_deep.py.
const vec4 LAMPS[4] = { vec4(-27.6, 1.95, 15.4, 1.0), vec4(-21.5, 1.95, 11.0, 0.6), vec4(-22.9, 1.8, 21.43, 0.7), vec4(-32.2, 1.95, 17.6, 0.8) };

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How much of a layer shows, from how much there is and how high it stands here.
float over(float amount, float high) {
	return smoothstep(0.0, 0.3, amount * 1.3 - 1.0 + high);
}

void fragment() {
	vec2 at = place.xz;
	vec4 lies = texture(map, (at - CORNER) / SIZE);
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	float broad = textureLod(earth, at * 0.043 + 0.37, 3.0).a;

	vec4 ground = textureGrad(earth, at * 0.42, dx * 0.42, dy * 0.42);
	vec2 bent = textureGrad(earth_normal, at * 0.42, dx * 0.42, dy * 0.42).xy * 2.0 - 1.0;
	float rough = 0.95;
	ground.rgb *= 0.78 + 0.5 * broad;
	if (lies.b > 0.02) {
		vec3 bare = textureGrad(rock, at * 0.5, dx * 0.5, dy * 0.5).rgb * rock_tint;
		float high = clamp(dot(bare, vec3(1.3)), 0.0, 1.0);
		float some = over(lies.b, high);
		ground = mix(ground, vec4(bare, high), some);
		bent = mix(bent, (textureGrad(rock_normal, at * 0.5, dx * 0.5, dy * 0.5).xy * 2.0 - 1.0) * 1.2, some);
	}
	if (lies.g > 0.02) {
		vec4 wet = textureGrad(mud, at * 0.38, dx * 0.38, dy * 0.38);
		float some = over(lies.g, wet.a * 0.6 + 0.4);
		ground = mix(ground, wet, some);
		bent = mix(bent, (textureGrad(mud_normal, at * 0.38, dx * 0.38, dy * 0.38).xy * 2.0 - 1.0) * 1.2, some);
		rough = mix(rough, 0.62, some);
	}
	if (lies.r > 0.02) {
		vec2 there = at.yx * 0.55;
		vec4 stones = textureGrad(stony, there, dx.yx * 0.55, dy.yx * 0.55);
		float some = over(lies.r, stones.a);
		// Among the mud they are as dark as it is.
		stones.rgb *= 1.0 - 0.4 * lies.g;
		ground = mix(ground, stones, some);
		vec2 lean = textureGrad(stony_normal, there, dx.yx * 0.55, dy.yx * 0.55).xy * 2.0 - 1.0;
		bent = mix(bent, vec2(-lean.y, -lean.x), some);
		rough = mix(rough, 0.88, some * (1.0 - lies.g));
	}

	// Water stands in the hollows, and what is just above it is soaked.
	float deep = lies.a - ground.a * 0.8 - 0.1;
	float soaked = smoothstep(-0.35, 0.02, deep) * step(0.004, lies.a);
	float pool = smoothstep(0.0, 0.07, deep);
	ground.rgb *= 1.0 - 0.45 * soaked;
	ground.rgb = mix(ground.rgb, vec3(0.034, 0.029, 0.02), 0.75 * smoothstep(0.0, 0.3, deep));
	rough = mix(rough, 0.45, soaked);
	bent *= 1.0 - pool;

	vec3 glints = vec3(0.0);
	if (pool > 0.02) {
		vec3 look = normalize(place - CAMERA_POSITION_WORLD);
		look.y = -look.y;
		for (int i = 0; i < 4; i++) {
			vec3 lamp = vec3(LAMPS[i].x, place.y + LAMPS[i].y, LAMPS[i].z) - place;
			float near = max(dot(look, normalize(lamp)), 0.0);
			glints += vec3(1.0, 0.62, 0.3) * LAMPS[i].w * (pow(near, 1400.0) * 0.9 + pow(near, 160.0) * 0.1);
		}
		glints *= pool * (0.25 + 0.75 * pow(1.0 - clamp(look.y, 0.0, 1.0), 3.0));
	}

	ALBEDO = ground.rgb;
	EMISSION = glints;
	ROUGHNESS = mix(rough, 0.06, pool);
	SPECULAR = 0.5;
	AO = mix(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.5, ground.a), 1.0 - pool);
	// The pictures' top points north.
	NORMAL = normalize((VIEW_MATRIX * vec4(bent.x, 1.0, -bent.y, 0.0)).xyz);
}
