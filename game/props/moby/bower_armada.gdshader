shader_type spatial;
// The walls around the still pool: a sea with the outer circles of the herd going round and
// round in it, "like multiplied spans of horses in a ring". UV is meters along the wall and up.
render_mode unshaded, cull_disabled;

uniform sampler2D herd : filter_linear_mipmap, repeat_enable;
uniform float around = 52.0; // Meters, all the way round.
uniform float run = 0.0; // How far the herd has gone, in meters.
uniform float hush = 0.0; // They slow and turn pale when the pool is still.

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float pod(vec2 uv, float copies, float speed, float low, float high) {
	float x = fract((uv.x + run * speed) / around) * copies;
	float y = (uv.y - low) / (high - low);
	return y < 0.0 || y > 1.0 ? 0.0 : textureLod(herd, vec2(x, 1.0 - y), 1.0).r;
}

float net(vec2 p, float time) {
	p += vec2(sin(p.y * 1.3 + time * 0.4), cos(p.x * 1.1 - time * 0.3)) * 0.6;
	float n = abs(sin(p.x * 1.4 + time * 0.25) + sin(p.y * 1.9 - time * 0.3) + sin((p.x + p.y) * 1.1 + time * 0.2));
	return pow(clamp(1.0 - n * 0.6, 0.0, 1.0), 3.0);
}

void fragment() {
	float high = UV.y / 5.5;
	vec3 color = mix(vec3(0.004, 0.018, 0.022), vec3(0.020, 0.085, 0.090), smoothstep(0.05, 0.75, high));
	color *= 1.0 - 0.75 * smoothstep(0.72, 1.0, high); // The top is lost in the dark.
	color += vec3(0.012, 0.040, 0.040) * net(vec2((at.x + at.z) * 0.55, UV.y * 0.9), TIME) * (1.0 - high);
	float far = pod(UV, 5.0, 0.55, 1.9, 4.5);
	float mid = pod(UV + vec2(3.0, 0.0), 4.0, 0.8, 1.0, 4.2);
	float near = pod(UV + vec2(11.0, 0.0), 3.0, 1.15, 0.1, 4.0);
	vec3 shade = vec3(0.004, 0.014, 0.017);
	color = mix(color, shade * 2.2, far * 0.45);
	color = mix(color, shade * 1.4, mid * 0.62);
	color = mix(color, shade, near * 0.78);
	ALBEDO = color * (1.15 + 0.25 * hush);
}
