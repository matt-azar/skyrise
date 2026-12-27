shader_type spatial;
// The walls of Dis: plates of iron, riveted, dull red where the fire inside has been longest. Alpha in the points'
// colors is an opening with fire behind it, or what stands beside one.
render_mode fog_disabled;
#include "b14_air.gdshaderinc"

uniform float likeness = 0.0; // The copy in the water needs no rivets.

varying vec3 at;
varying vec3 facing;

void vertex() {
	float over = sign(determinant(mat3(MODEL_MATRIX)));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (over < 0.0) {
		at.y = 2.0 * base - at.y;
		facing.y = -facing.y;
	}
}

void fragment() {
	float high = at.y - base;
	if (high < -0.01) {
		discard;
	}
	vec3 n = normalize(facing);
	float far = distance(CAMERA_POSITION_WORLD, at);
	vec3 view = (CAMERA_POSITION_WORLD - at) / far;
	float flicker = 0.88 + 0.12 * sin(TIME * 2.3 + floor(at.x * 0.31) * 7.0) * sin(TIME * 3.7 + floor(at.x * 0.31) * 3.0);
	if (COLOR.a > 0.5) { // Fire, seen through an opening: it climbs, and is whitest low down.
		vec2 p = vec2((at.x + at.z) * 1.3, high * 0.7 - TIME * 0.8);
		float tongue = b14_cloud(p) * 0.6 + b14_cloud(p * 2.7 + vec2(0.0, -TIME * 0.6)) * 0.4;
		vec3 fire = mix(vec3(0.70, 0.022, 0.002), vec3(2.6, 0.36, 0.03), smoothstep(0.25, 0.85, tongue)) * COLOR.a * flicker * (0.85 + 0.5 * kindled);
		ALBEDO = vec3(0.0);
		EMISSION = b14_veil(fire, CAMERA_POSITION_WORLD, at);
	} else {
		float along = abs(n.y) > 0.7 ? at.x : dot(at.xz, normalize(vec2(-n.z, n.x) + vec2(0.0001)));
		float row = floor(high / 1.5);
		float across = along / 1.9 + 0.5 * mod(row, 2.0);
		vec2 cell = vec2(fract(across) * 1.9, fract(high / 1.5) * 1.5);
		vec2 rim = min(cell, vec2(1.9, 1.5) - cell);
		float near = exp(-far * 0.028) * (1.0 - likeness);
		float seam = smoothstep(0.035, 0.0, min(rim.x, rim.y)) * near;
		vec2 stud = vec2(fract(cell.x / 0.38) * 0.38 - 0.19, fract(cell.y / 0.375) * 0.375 - 0.1875);
		bool beside = rim.x < 0.24 || rim.y < 0.24;
		vec2 off = vec2(rim.x < 0.24 ? rim.x - 0.12 : stud.x, rim.y < 0.24 ? rim.y - 0.12 : stud.y);
		float rivet = beside ? smoothstep(0.06, 0.03, length(off)) * near : 0.0;
		float plate = b14_grain(vec2(floor(across), row));
		float rust = b14_cloud3(at * vec3(0.9, 0.35, 0.9)) * 0.55 + b14_cloud3(at * vec3(4.0, 1.3, 4.0)) * 0.3 + (finale_detail > 0.0 ? b14_cloud3(at * 13.0) : 0.5) * 0.15;
		vec3 iron = mix(vec3(0.030, 0.029, 0.031), vec3(0.060, 0.026, 0.016), smoothstep(0.42, 0.7, rust)) * (0.85 + 0.25 * plate) * (1.0 + rivet * 1.6) * (1.0 - seam * 0.7);
		vec3 uneven = vec3(0.0); // On Low it is flat, and only the rivets stand out.
		if (finale_detail > 0.0) {
			uneven = (vec3(b14_cloud3(at * 5.0), b14_cloud3(at * 5.0 + 9.0), b14_cloud3(at * 5.0 + 17.0)) - 0.5) * 0.35 * near;
		}
		vec3 bent = normalize(n + uneven + vec3(-n.z * off.x + 0.0, off.y, n.x * off.x) * rivet * 9.0);
		// Heat stands in it from below and round the openings.
		float hot = smoothstep(0.52, 1.0, b14_cloud3(at * vec3(0.16, 0.10, 0.16) + 3.0) * 0.55 + rust * 0.4 + 0.34 * exp(-high * 0.16) - 0.12 * plate);
		hot = max(hot * 0.7 * smoothstep(-0.4, 0.5, 1.0 - n.y), COLOR.a * 2.6) * flicker;
		vec3 glow = mix(vec3(0.10, 0.0028, 0.0004), vec3(0.75, 0.05, 0.006), hot * hot) * hot * (0.5 + 0.7 * kindled) + vec3(0.85, 0.045, 0.005) * seam * (0.12 + hot * 1.8) * (0.7 + 0.5 * kindled);
		vec3 light = finale_sky.rgb * vec3(1.0, 0.72, 0.75) * (0.4 + 0.5 * bent.y) + finale_key(finale_key_a, finale_key_a_color.rgb, at, bent, 0.2) * vec3(0.5, 0.36, 0.4) + b14_flames(at, bent, 0.0, 0.1);
		vec3 back = reflect(-view, bent);
		vec3 shine = b14_air(back) * (0.12 + 0.9 * pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0));
		// The fire on the landing's braziers and in the mist before the walls comes back from below.
		shine += vec3(0.022, 0.0016, 0.0004) * exp(-high * 0.2) * (0.4 + 0.6 * bent.z);
		ALBEDO = iron;
		EMISSION = b14_veil((iron * light + glow + shine * 0.8) * COLOR.r, CAMERA_POSITION_WORLD, at);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}
