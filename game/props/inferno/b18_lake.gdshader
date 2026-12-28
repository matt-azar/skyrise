shader_type spatial;
// The floor of B18: clear dark ice. Cracks go down into it as white walls, bubbles hang at several depths, and
// what is under the ice of the giant is seen through it.
#include "b18_frost.gdshaderinc"

uniform sampler2D giant_under : repeat_disable, filter_linear_mipmap; // How deep he lies, of 5 m.
const vec2 GIANT = vec2(0.0, 15.0);
const float REACH = 5.2;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 turned(vec2 p) {
	return vec2(p.x * 0.81 - p.y * 0.59, p.x * 0.59 + p.y * 0.81);
}

void fragment() {
	vec2 p = at.xz;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 uv = p / 9.0;
	vec3 bump = texture(bumps, uv).xyz * 2.0 - 1.0 + (texture(bumps, turned(uv) * 2.7).xyz * 2.0 - 1.0) * 0.4;
	vec3 normal = normalize(vec3(bump.x * 0.35, 2.2, bump.y * 0.35));
	vec3 inside = refract(-view, normal, 1.0 / 1.31);
	vec2 slide = inside.xz / max(-inside.y, 0.25); // Meters sideways for each meter down.
	float wall = 0.0;
	for (int i = 0; i < 5; i++) {
		float down = float(i) * 0.16;
		vec3 c = texture(cracks, (p + slide * down) / 9.0, float(i) * 1.1).rgb;
		wall += (c.r * (i == 0 ? 0.8 : 0.5) + c.b * 0.14) * exp(-down * 2.6);
	}
	vec3 second = texture(cracks, turned(p + slide * 1.0) / 15.0 + 0.4).rgb;
	vec3 third = texture(cracks, turned(turned(p + slide * 2.6)) / 24.0 + 0.7).rgb;
	float below = second.r * 0.30 + second.b * 0.12 + third.r * 0.16 + third.b * 0.08;
	float air = texture(frost, (p + slide * 0.2) / 9.0).g * 0.7 + texture(frost, turned(p + slide * 0.7) / 9.0).g * 0.4;
	float wide = texture(frost, turned(uv) * 0.17).b;
	vec4 rime = texture(frost, uv * 1.6);
	// Snow lies along the walls and round what stands, and thins toward the clear middle of the hall.
	float edge = max(smoothstep(13.0, 18.0, abs(p.x)), smoothstep(24.0, 29.0, p.y));
	float hoar = smoothstep(0.62, 1.15, wide * 0.75 + rime.b * 0.35 + edge * 0.55) * (0.35 + 0.65 * rime.r);
	// The giant's body, followed down.
	float body = 0.0;
	vec2 off = p - GIANT;
	if (max(abs(off.x), abs(off.y)) < REACH + 1.5) {
		for (int i = 0; i < 10; i++) {
			float down = 0.1 + float(i) * 0.36;
			vec2 q = (off + slide * down) / (2.0 * REACH) + 0.5;
			float lies = textureLod(giant_under, q, 1.0).r * 5.0;
			float inner = smoothstep(0.0, 0.22, min(min(q.x, q.y), min(1.0 - q.x, 1.0 - q.y)));
			body = max(body, smoothstep(0.5, -0.15, lies - down) * exp(-down * 0.95) * inner);
		}
	}
	float white = clamp(wall * 0.42 + air * 0.35, 0.0, 1.0);
	vec3 color = vec3(0.010, 0.022, 0.032);
	color += vec3(0.09, 0.19, 0.25) * below;
	color += vec3(0.13, 0.25, 0.31) * body;
	color = mix(color, vec3(0.44, 0.58, 0.66), white * 0.75);
	color = mix(color, vec3(0.62, 0.72, 0.80), clamp(hoar, 0.0, 0.94));
	ALBEDO = color;
	EMISSION = (vec3(0.04, 0.09, 0.12) * below + vec3(0.04, 0.10, 0.13) * body) * (1.0 - hoar) * 0.35;
	ROUGHNESS = mix(0.10 + 0.25 * white, 0.85, clamp(hoar * 1.3, 0.0, 1.0));
	SPECULAR = mix(0.55, 0.25, hoar);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(normal, bent_by(bumps, at / 1.3, vec3(0.0, 1.0, 0.0), vec3(0.0, 1.0, 0.0), 0.5), hoar), 0.0)).xyz);
}
