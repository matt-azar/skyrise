shader_type spatial;
// The brightness where the beams meet: rays as fine as an engraver's, and a pale ring or two.
// It is a ball of light, not a disc: rock hides as much of it as lies behind the rock. Low has its own, d91_halo_low.gdshader.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D seen_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float energy = 1.0;
uniform float size = 60.0;

varying float near;
varying float middle; // How far away it is, straight ahead.

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	near = smoothstep(6.0, 22.0, distance(at, CAMERA_POSITION_WORLD));
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	middle = -(VIEW_MATRIX * vec4(at, 1.0)).z;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z = POSITION.w * 0.999; // In front of everything.
	if (near <= 0.0) {
		POSITION = vec4(0.0, 0.0, 0.0, 1.0); // From this near there is nothing of it, so it isn't drawn all over the screen.
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fine = pow(0.5 + 0.5 * cos(a * 48.0 + 0.6 * sin(TIME * 0.2)), 8.0) * (0.55 + 0.45 * cos(a * 12.0));
	float ray = fine * exp(-r * 15.0) * smoothstep(0.006, 0.05, r) * 0.4;
	float hoop = exp(-pow(abs((r - 0.12) * 500.0), 2.0)) * 0.12 + exp(-pow(abs((r - 0.127) * 900.0), 2.0)) * 0.1;
	vec3 color = mix(vec3(1.0, 0.42, 0.34), vec3(1.0, 0.93, 0.87), exp(-r * 9.0));
	float wide = exp(-r * 34.0) * 0.9 + exp(-r * 9.0) * 0.2 + exp(-r * r * 7.0) * 0.1; // Close, and far out over the sky.
	ALBEDO = (color * (wide + ray) + vec3(1.0, 0.7, 0.35) * hoop) * smoothstep(1.0, 0.55, r) * energy * near;
	vec4 rock = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(seen_depth, SCREEN_UV, 0.0).r, 1.0);
	float deep = clamp(r * size * 0.7, 1.0, 20.0);
	ALBEDO *= smoothstep(-deep, deep, -rock.z / (abs(rock.w) < 0.000001 ? 0.000001 : rock.w) - middle);
	ALPHA = 1.0;
}
