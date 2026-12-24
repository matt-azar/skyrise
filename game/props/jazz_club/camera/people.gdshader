shader_type spatial;
render_mode specular_disabled;
// Somebody who moved while the shutter was open. Each person is drawn many times, a little
// further along each time and a little out of focus, and each dot of the picture takes one of
// those moments. The dots melt together when the picture is made small.

uniform vec3 neck = vec3(0.0, 0.5, 0.0);
uniform float moments = 14.0;
uniform float nobody = 2.0; // Moments in which nobody was there, so that the room shows through.
uniform float soft = 0.011;

varying flat float moment;
varying float cloth;
varying float shade;

vec3 turn(vec3 p, float a) {
	return vec3(p.x * cos(a) + p.z * sin(a), p.y, p.z * cos(a) - p.x * sin(a));
}

void vertex() {
	// INSTANCE_CUSTOM: which moment, a number for the person, how light their clothes are, how far the head turns.
	moment = INSTANCE_CUSTOM.x;
	float who = INSTANCE_CUSTOM.y;
	float along = (moment + 0.5) / moments * 2.0 - 1.0;
	along = sign(along) * pow(abs(along), 1.5); // They were still for most of it.
	float restless = 0.35 + 1.1 * fract(who * 7.31);
	float a = (INSTANCE_CUSTOM.w + along * 0.3 * restless) * COLOR.g;
	VERTEX = neck + turn(VERTEX - neck, a);
	NORMAL = turn(NORMAL, a);
	float way = who * 40.0;
	vec3 sweep = vec3(sin(way), 0.35 * sin(way * 1.7), cos(way));
	VERTEX += sweep * along * restless * (0.008 + 0.035 * COLOR.b);
	// Out of focus, more with distance.
	float ring = sqrt(fract(moment * 0.618 + 0.13));
	float round_ = moment * 2.39996;
	vec3 from = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float away = distance(from, CAMERA_POSITION_WORLD);
	vec3 off = (INV_VIEW_MATRIX[0].xyz * cos(round_) + INV_VIEW_MATRIX[1].xyz * sin(round_)) * ring * soft * max(0.55 + 0.16 * away, 3.4 - 0.75 * away);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	cloth = COLOR.r;
	shade = INSTANCE_CUSTOM.z;
}

void fragment() {
	// Every four by four dots hold all the moments, spread evenly.
	ivec2 fine = ivec2(int(FRAGCOORD.x) & 1, int(FRAGCOORD.y) & 1);
	ivec2 coarse = ivec2((int(FRAGCOORD.x) >> 1) & 1, (int(FRAGCOORD.y) >> 1) & 1);
	float pick = float(4 * (2 * (fine.x ^ fine.y) + fine.y) + 2 * (coarse.x ^ coarse.y) + coarse.y) / 16.0;
	if (abs(floor(pick * (moments + nobody) + 0.01) - moment) > 0.5) {
		discard;
	}
	float tone = mix(cloth, cloth * shade, step(cloth, 0.56)); // Skin and shirts stay as they are.
	tone = mix(0.3, tone, 0.86);
	ALBEDO = vec3(tone * tone * 0.75 + tone * 0.25);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// Edges turn away from the flash.
	ALBEDO *= 0.45 + 0.55 * smoothstep(0.0, 0.75, dot(NORMAL, VIEW));
}
