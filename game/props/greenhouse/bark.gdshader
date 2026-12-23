shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Bark made by Bark. The vertex color tints it and its alpha is how much moss grows.

uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.62, 0.52, 0.42);
// How much of the photograph's own color stays.
uniform float own_color = 0.35;
uniform float depth = 1.4;
// The carved heart: angle around the trunk, height, and size. Size 0 leaves it out.
uniform vec3 carving = vec3(0.0);

varying vec3 at;

float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	return length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0));
}

// How far a point is from the nearest cut. The heart is about 1.1 high, from y = 0.
float cuts(vec2 p) {
	vec2 h = vec2(abs(p.x), p.y);
	float heart = h.x + h.y > 1.0 ? length(h - vec2(0.25, 0.75)) - 0.3535
			: min(length(h - vec2(0.0, 1.0)), length(h - 0.5 * max(h.x + h.y, 0.0)));
	float d = abs(heart);
	vec2 q = p - vec2(0.0, 0.52);
	d = min(d, stroke(q, vec2(-0.32, -0.02), vec2(-0.31, 0.21)));
	d = min(d, stroke(q, vec2(-0.1, 0.21), vec2(0.0, 0.0)));
	d = min(d, stroke(q, vec2(0.0, 0.0), vec2(0.085, 0.2)));
	d = min(d, stroke(q, vec2(0.21, 0.21), vec2(0.285, 0.1)));
	d = min(d, stroke(q, vec2(0.37, 0.215), vec2(0.25, -0.03)));
	d = min(d, length(q - vec2(-0.2, -0.02)) - 0.004);
	d = min(d, length(q - vec2(0.125, -0.02)) - 0.004);
	d = min(d, length(q - vec2(0.37, -0.03)) - 0.004);
	return d;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 photo = texture(bark, UV).rgb;
	vec3 broad = texture(bark, UV * 0.17 + 0.31).rgb;
	vec3 arm = texture(bark_arm, UV).rgb;
	float light = dot(photo, vec3(0.35, 0.5, 0.15));
	vec3 color = mix(vec3(light) * 1.9, photo, own_color) * tint * COLOR.rgb;
	color *= 0.62 + 0.9 * smoothstep(0.1, 0.5, broad.g);
	vec3 bump = texture(bark_normal, UV).rgb;
	// Moss sits on the ridges' shoulders first, then spreads.
	float moss = smoothstep(0.55, 0.95, COLOR.a + (broad.g - 0.3) * 0.7 + (light - 0.25) * 0.5);
	color = mix(color, vec3(0.055, 0.085, 0.022) * (0.55 + light * 2.2), moss * 0.85);
	float rough = mix(0.72 + arm.g * 0.25, 1.0, moss);
	float relief = depth * (1.0 - moss * 0.45);
	if (carving.z > 0.0) {
		vec2 from = vec2((atan(at.x, at.z) - carving.x) * length(at.xz), at.y - carving.y) / carving.z;
		if (abs(from.x) < 0.9 && from.y > -0.2 && from.y < 1.35) {
			from += (bump.rg - 0.5) * 0.045 + 0.012 * sin(from.yx * vec2(23.0, 19.0));
			float d = cuts(from);
			// A dark cut between pale, healed lips.
			color = mix(color, vec3(0.30, 0.215, 0.13) * (0.7 + light), smoothstep(0.1, 0.045, d) * 0.8);
			color = mix(color, vec3(0.018, 0.012, 0.008), smoothstep(0.034, 0.018, d));
			relief *= mix(0.35, 1.0, smoothstep(0.03, 0.12, d));
		}
	}
	ALBEDO = color;
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	AO = mix(1.0, arm.r, 0.8);
	AO_LIGHT_AFFECT = 0.35;
}
