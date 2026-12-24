extends Prop
## The waveform monitor and vectorscope. Both really measure the picture that is
## on air, so they move when it does.

const WAVE := "shader_type spatial;
render_mode unshaded;
uniform sampler2D picture : source_color, filter_linear;
uniform float tint = 0.0;
void fragment() {
	vec2 at = (UV - 0.5) * 1.08 + 0.5;
	float glow = 0.0;
	for (int i = 0; i < 40; i++) {
		vec3 color = texture(picture, vec2(at.x, (float(i) + fract(TIME * 7.0)) / 40.0)).rgb;
		float level = dot(color, vec3(0.3, 0.59, 0.11));
		glow += smoothstep(0.016, 0.0, abs((1.0 - at.y) - 0.1 - level * 0.8)) * 0.16;
	}
	vec2 grid = smoothstep(vec2(0.488, 0.47), vec2(0.5), abs(fract(at * vec2(10.0, 5.0)) - 0.5));
	vec3 color = vec3(0.012, 0.03, 0.022) + vec3(0.9, 0.55, 0.15) * max(grid.x, grid.y) * 0.16 + vec3(0.25, 1.0, 0.5) * glow;
	ALBEDO = color * step(max(abs(at.x - 0.5), abs(at.y - 0.5)), 0.5);
}"
const VECTOR := "shader_type spatial;
render_mode unshaded;
uniform sampler2D picture : source_color, filter_linear;
void fragment() {
	vec2 at = (UV - 0.5) * vec2(2.0, -2.0);
	float glow = 0.0;
	for (int x = 0; x < 14; x++) {
		for (int y = 0; y < 9; y++) {
			vec3 c = texture(picture, (vec2(float(x), float(y)) + 0.5 + 0.3 * sin(TIME * 3.0 + float(x * y))) / vec2(14.0, 9.0)).rgb;
			float luma = dot(c, vec3(0.3, 0.59, 0.11));
			vec2 spot = vec2((c.b - luma) * 0.9, (c.r - luma) * 1.0) * 1.35;
			glow += 0.00016 / (dot(at - spot, at - spot) + 0.00035);
		}
	}
	float away = length(at);
	float ring = smoothstep(0.018, 0.0, abs(away - 0.88)) + smoothstep(0.008, 0.0, min(abs(at.x), abs(at.y))) * step(away, 0.88);
	for (int i = 0; i < 6; i++) {
		float turn = 1.0472 * float(i) + 0.25;
		vec2 box = abs(at - vec2(cos(turn), sin(turn)) * 0.62);
		ring += (smoothstep(0.01, 0.0, abs(max(box.x, box.y) - 0.055)));
	}
	ALBEDO = (vec3(0.012, 0.03, 0.022) + vec3(0.9, 0.55, 0.15) * ring * 0.3 + vec3(0.25, 1.0, 0.5) * min(glow, 1.6)) * step(away, 1.0);
}"

var _faces: Array[ShaderMaterial] = []


func _ready() -> void:
	_face(WAVE, Vector2(0.42, 0.3), Vector3(-0.27, 1.42, 0.31))
	_face(VECTOR, Vector2(0.3, 0.3), Vector3(0.27, 1.42, 0.31))
	var screen := TvScreen.make(&"program", Vector2(0.56, 0.315))
	screen.position = Vector3(0, 1.88, 0.312)
	add_child(screen)
	handle("Read the scopes", Vector3(1.0, 0.34, 0.06), Vector3(0, 1.42, 0.33), func(_player: Player) -> void:
		Captions.say(self, ["Whites are legal. Blacks are a little blacker than black.", "Flesh tones sit on the line. There is no flesh in the picture.",
				"The trace lifts, very slightly, when you breathe."].pick_random()))
	FloorManager.when_complete(_connect_picture)


func _connect_picture() -> void:
	for face: ShaderMaterial in _faces:
		face.set_shader_parameter(&"picture", TvNet.of(self).texture(&"program"))


func _face(code: String, size: Vector2, at: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = code
	quad.material = material
	_faces.append(material)
	part(quad, at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
