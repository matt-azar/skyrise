shader_type spatial;
// A silver mirror that shows the one lamp of the experiment. A lamp farther off looks smaller in it,
// and just as bright. There is no picture of the hall: only its colors, by where the eye looks.
render_mode unshaded;

uniform vec3 lamp = vec3(0.0); // In the world.
uniform float lit : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 view = normalize(at - CAMERA_POSITION_WORLD);
	vec3 way = reflect(view, normalize(facing));
	vec3 color = mix(vec3(0.05, 0.09, 0.3), vec3(0.42, 0.46, 0.6), smoothstep(-0.5, 0.25, way.y));
	color = mix(color, vec3(0.8, 0.83, 0.9), smoothstep(0.2, 0.9, way.y));
	color *= 0.9 + 0.1 * sin(way.y * 34.0 + sin(way.x * 5.0) * 2.0);
	vec3 to = lamp - at;
	float along = dot(to, way);
	float miss = length(to - way * along);
	float core = smoothstep(0.075, 0.055, miss) * step(0.0, along);
	float halo = exp(-miss * 5.5) * step(0.0, along);
	float rays = pow(abs(cos(atan(dot(to - way * along, vec3(0.0, 1.0, 0.0)), dot(to - way * along, normalize(cross(way, vec3(0.0, 1.0, 0.0)) + vec3(1e-12)))) * 4.0)), 18.0) * exp(-miss * 3.5);
	color = mix(color * 0.62, color, 1.0 - lit * 0.4) + (vec3(1.0, 0.83, 0.52) * (halo * 0.9 + rays * 0.35 * step(0.0, along)) + vec3(1.6, 1.5, 1.25) * core) * lit;
	float r = length(UV * 2.0 - 1.0);
	color *= mix(1.0, 0.55, smoothstep(0.9, 1.0, r));
	ALBEDO = color;
}
