shader_type spatial;
// The lawns, street and paths of Evening Acres, drawn by place. The road's middle is
// the same line as in tools/suburb/sky.py, so the painted road carries on from it.

uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
/** Where the mower has been: red is how short, green which way it went. */
uniform sampler2D mown : filter_linear, repeat_disable, hint_default_black;

varying vec3 at;

float box(vec2 p, vec4 rect) { // Distance to a rectangle given as west, north, east, south.
	vec2 away = abs(p - (rect.xy + rect.zw) / 2.0) - (rect.zw - rect.xy) / 2.0;
	return length(max(away, 0.0)) + min(max(away.x, away.y), 0.0);
}

float road(vec2 p) {
	float z = p.y - 9.0;
	float middle = 3.0 * (1.0 + 0.05 * z) * sin(z * 0.15);
	float slope = 3.0 * (0.05 * sin(z * 0.15) + (1.0 + 0.05 * z) * 0.15 * cos(z * 0.15));
	float lane = abs(p.x - middle) / sqrt(1.0 + slope * slope) - 2.1;
	lane = max(lane, 8.0 - p.y);
	float bulb = length(p - vec2(-0.4, 7.9)) - 3.5;
	float h = clamp(0.5 + 0.5 * (bulb - lane) / 1.2, 0.0, 1.0);
	return mix(bulb, lane, h) - 1.2 * h * (1.0 - h);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float soft = fwidth(p.x) + fwidth(p.y) + 0.004;
	float street = road(p);
	float slabs = abs(street - 0.75) - 0.5; // The sidewalk.
	slabs = max(slabs, -street);
	float walks = box(p, vec4(-11.0, 7.4, -4.4, 8.6));
	walks = min(walks, box(p, vec4(4.0, 8.4, 11.0, 9.6)));
	walks = min(walks, box(p, vec4(-0.8, 2.8, 0.8, 4.0)));
	walks = min(walks, box(p, vec4(-9.6, -8.6, -8.6, 7.6)));
	walks = min(walks, box(p, vec4(8.6, -8.6, 9.6, 8.6)));
	walks = min(walks, box(p, vec4(-20.0, -8.6, 20.0, -7.6)));
	walks = min(walks, box(p, vec4(-18.1, 2.4, -8.6, 3.4)));
	float drive = box(p, vec4(-6.1, 1.2, -3.1, 5.6));
	drive = max(drive, -street - 0.05);
	slabs = min(slabs, walks);
	float on_drive = 1.0 - smoothstep(-soft, soft, drive);
	float on_slab = max(1.0 - smoothstep(-soft, soft, slabs), on_drive);
	float on_curb = (1.0 - smoothstep(-soft, soft, abs(street - 0.1) - 0.1));
	float on_street = 1.0 - smoothstep(-soft, soft, street);
	on_slab *= 1.0 - on_street;

	// Turf comes in rolls two meters wide, and no two rolls match.
	vec2 across = p * mat2(vec2(1.0, 0.0), vec2(0.0, 1.0));
	float roll = floor(across.x / 2.0);
	float joint = 1.0 - smoothstep(0.004, 0.012 + soft, abs(fract(across.x / 2.0 + 0.5) - 0.5) * 2.0);
	vec3 grass = texture(turf, p * 0.9).rgb;
	float wear = noise(p * 0.7) * 0.5 + noise(p * 2.9 + 7.0) * 0.5;
	grass = mix(vec3(dot(grass, vec3(0.3, 0.6, 0.1))), grass, 1.35) * vec3(0.86, 1.62, 0.7);
	grass *= 0.86 + 0.2 * hash(vec2(roll, 4.0)) + 0.16 * wear;
	vec2 cut = texture(mown, (p + vec2(20.0, 15.0)) / vec2(40.0, 30.0)).rg;
	grass *= mix(1.0, mix(0.78, 1.28, step(0.5, cut.g)), smoothstep(0.3, 0.6, cut.r));
	grass *= 1.0 - 0.45 * joint;

	vec3 tar = texture(asphalt, p * 0.55).rgb * vec3(0.92, 1.02, 1.2) + 0.022;
	tar *= 0.85 + 0.3 * noise(p * 0.5 + 3.0);
	vec3 paving = texture(concrete, p * 0.4).rgb * vec3(0.78, 0.75, 0.69);
	vec2 block = abs(fract(p / 1.2) - 0.5) * 1.2;
	float score = 1.0 - smoothstep(0.006, 0.014 + soft, 0.6 - max(block.x, block.y));
	paving *= 1.0 - 0.35 * score * (1.0 - on_drive * 0.7);
	paving *= 0.86 + 0.2 * noise(p * 1.3);
	vec3 curb = texture(concrete, p * 0.7).rgb * 0.86;

	vec3 color = mix(grass, paving, on_slab);
	color = mix(color, tar, on_street);
	color = mix(color, curb, on_curb);
	// Dirt where one thing meets another.
	color *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.05 + soft, abs(street)));
	color *= 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.06 + soft, abs(min(slabs, drive)))) * (1.0 - on_street);
	ALBEDO = color;
	float hard = max(max(on_slab, on_street), on_curb);
	ROUGHNESS = mix(0.94, 0.82, hard);
	SPECULAR = mix(0.12, 0.35, hard);
	NORMAL_MAP = mix(texture(turf_normal, p * 0.9), texture(asphalt_normal, p * 0.55), hard).rgb;
	NORMAL_MAP_DEPTH = mix(1.3, 0.35, hard);
	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}
