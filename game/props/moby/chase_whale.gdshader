shader_type spatial;
// The white whale. MobyChaseWhale sets these. Lengths are in metres from the middle
// of his body, where his head is toward -Z.
render_mode cull_disabled;

uniform sampler2D skin : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float beat = 0.0; // Where his flukes are in their stroke, in radians
uniform float beat_size = 0.6; // How far they move, in metres
uniform float arch = 0.0; // How much each metre of him bends, in radians: + is flukes and head down
uniform float bend = 0.0; // The same sideways: + is head to his right
uniform float jaw = 0.0; // How far his mouth is open, in radians
uniform float wet = 1.0;
uniform vec3 white : source_color = vec3(0.90, 0.885, 0.83);
uniform vec3 shade_color : source_color = vec3(0.40, 0.44, 0.45);

varying vec4 part;
varying float along;

const float NECK = -2.6; // Ahead of this he is one stiff head
const vec3 HINGE = vec3(0.0, -1.75, -3.35);

// Bends him along a circle in the plane of `q` = (away from the axis, along it).
void curl(inout vec2 q, inout vec2 n, float k) {
	if (abs(k) < 0.0001) {
		return;
	}
	float a = k * q.y;
	float c = cos(a), s = sin(a);
	float r = 1.0 / k;
	q = vec2((q.x + r) * c - r, (q.x + r) * s);
	n = vec2(n.x * c - n.y * s, n.x * s + n.y * c);
}

void vertex() {
	part = COLOR;
	along = VERTEX.z;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	vec3 t = TANGENT;
	// The lower jaw drops from its hinge.
	float open = jaw * part.r;
	if (open != 0.0) {
		float c = cos(open), s = sin(open);
		vec3 q = p - HINGE;
		p = HINGE + vec3(q.x, q.y * c + q.z * s, -q.y * s + q.z * c);
		n = vec3(n.x, n.y * c + n.z * s, -n.y * s + n.z * c);
	}
	// Flippers row a little.
	p.y += part.g * part.g * 0.28 * sin(beat * 0.5) * sign(beat_size);
	// The stroke of the flukes grows from his middle to his tail.
	float d = max(p.z - NECK, 0.0) / 16.6;
	float swing = beat - d * 1.9;
	float rise = beat_size * d * d * sin(swing);
	float slope = beat_size * (2.0 * d * sin(swing) - 1.9 * d * d * cos(swing)) / 16.6;
	float f = smoothstep(19.6, 21.4, p.z + 10.0) * 0.55 * beat_size * cos(swing + 0.5); // The flukes feather
	p.y += (p.z - 11.0) * f * 0.35;
	slope += f * 0.35;
	p.y += rise;
	p.z -= slope * p.y * 0.8;
	n = normalize(vec3(n.x, n.y + slope * n.z, n.z - slope * n.y));
	vec2 q = p.yz, m = n.yz;
	curl(q, m, arch);
	p.yz = q;
	n.yz = m;
	q = p.xz;
	m = n.xz;
	curl(q, m, bend);
	p.xz = q;
	n.xz = m;
	VERTEX = p;
	NORMAL = n;
	TANGENT = normalize(t - n * dot(n, t));
	BINORMAL = normalize(cross(n, TANGENT));
}

void fragment() {
	float stuff = part.b;
	float fold = part.a;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	if (stuff < 0.1) {
		vec3 near = texture(skin, UV).xyz;
		vec3 fine = texture(skin, UV * vec2(7.0, 9.0) + 0.37).xyz;
		vec2 slope = (near.xy - 0.5) * 2.0 + (fine.xy - 0.5) * 0.5;
		slope *= mix(0.22, 1.0, smoothstep(-9.95, -8.8, along)); // "The dead, blind wall" of his forehead
		// Across him the texture is laid by angle, so its slope is given in metres already.
		NORMAL = normalize(NORMAL + TANGENT * slope.x * 0.85 + cross(NORMAL, TANGENT) * slope.y * -0.85);
		float s = clamp(near.z * (0.82 + 0.22 * fine.z), 0.0, 1.0) * fold;
		ALBEDO = mix(shade_color, white, smoothstep(0.18, 0.86, s));
		// Algae and old rust under him, toward the tail.
		ROUGHNESS = mix(0.72, 0.33, wet) + 0.12 * (1.0 - s);
	} else if (stuff < 0.3) {
		ALBEDO = mix(vec3(0.24, 0.23, 0.25), vec3(0.72, 0.70, 0.70), fold); // "Bluish pearl-white"
		ROUGHNESS = 0.22;
	} else if (stuff < 0.5) {
		ALBEDO = vec3(0.86, 0.80, 0.66);
		ROUGHNESS = 0.2;
	} else if (stuff < 0.7) {
		ALBEDO = vec3(0.13, 0.065, 0.04);
		ROUGHNESS = 0.85;
	} else if (stuff < 0.9) {
		ALBEDO = vec3(0.20, 0.17, 0.12) * fold;
		ROUGHNESS = 0.95;
	} else {
		// His eye: dark, wet, with a paler ring and a pupil like a level slot.
		vec2 e = UV;
		float r = length(e);
		float pupil = smoothstep(0.02, -0.02, length(e * vec2(0.62, 1.25)) - 0.24);
		vec3 iris = mix(vec3(0.16, 0.10, 0.05), vec3(0.05, 0.035, 0.03), smoothstep(0.3, 0.75, r));
		ALBEDO = mix(iris, vec3(0.004), pupil);
		ROUGHNESS = 0.06;
		SPECULAR = 0.8;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL = normalize(NORMAL);
	// Light comes from above, in the air and in the sea.
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	AO = fold * mix(0.38, 1.0, smoothstep(-0.9, 0.7, up));
	AO_LIGHT_AFFECT = 0.4;
}
