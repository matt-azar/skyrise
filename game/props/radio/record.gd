class_name RadioRecord
## The records in data/radio/records.json as things: the disc, the sleeve, and
## the sleeve with its disc in the player's hands.

## Every disc and carried sleeve on the floor is in this group, with its record
## as the meta value "slug". The bins leave a gap for whatever is found here.
const OUT := &"radio_record_out"
const MUSIC := "res://art/music/radio/"
const LP := 0.312
const SHELLAC := 0.258
const DISC_THICK := 0.002
const VINYL := """
shader_type spatial;
render_mode cull_disabled;
uniform float edge = 0.15;
uniform vec3 tint : source_color = vec3(0.012, 0.012, 0.014);
varying vec3 at;
varying vec3 world;
varying vec3 middle;
void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
}
void fragment() {
	float r = length(at.xz);
	float shown = 1.0 - smoothstep(0.0004, 0.002, fwidth(r));
	float groove = sin(r * 5200.0) * shown;
	// Bands between the pieces of music.
	float band = 0.0;
	for (int i = 1; i < 5; i++) {
		band = max(band, 1.0 - smoothstep(0.0006, 0.0012, abs(r - edge * (0.42 + 0.115 * float(i)))));
	}
	float played = step(edge * 0.4, r) * step(r, edge * 0.975);
	vec3 eye = CAMERA_POSITION_WORLD - world;
	vec2 out_way = normalize(world.xz - middle.xz + vec2(0.00001));
	float along = abs(dot(out_way, normalize(eye.xz + vec2(0.00001))));
	float wedge = pow(along, 26.0) + 0.35 * pow(abs(dot(out_way, vec2(0.8, 0.6))), 60.0);
	ALBEDO = tint + tint * groove * 0.5 + vec3(0.11, 0.115, 0.13) * wedge * played * (0.75 + 0.25 * groove) * (1.0 - 0.6 * band);
	ROUGHNESS = mix(0.16, 0.34, played * (1.0 - band));
	SPECULAR = 0.6;
}
"""

static var _records: Array = []
static var _vinyl: Dictionary[bool, ShaderMaterial] = {}


static func all() -> Array:
	if _records.is_empty():
		_records = Building.read_json("res://data/radio/records.json").get("records", [])
	return _records


static func find(slug: String) -> Dictionary:
	for record: Dictionary in all():
		if record.slug == slug:
			return record
	return {}


static func is_shellac(slug: String) -> bool:
	return int(find(slug).get("speed", 33)) == 78


## The music, or null if there is no recording of it.
static func music(slug: String) -> AudioStream:
	var path := MUSIC + slug + ".ogg"
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


## The record a carried or placed thing is, or "".
static func slug_of(held: Held) -> String:
	return String(held.id).trim_prefix("record:") if held != null and String(held.id).begins_with("record:") else ""


## True while the record is in someone's hands, on a platter or on the floor.
static func is_out(from: Node, slug: String) -> bool:
	return from.get_tree().get_nodes_in_group(OUT).any(func(node: Node) -> bool:
		return node.get_meta(&"slug", "") == slug and not node.is_queued_for_deletion())


## A record lying flat, label up. The origin is the middle of its underside.
static func disc(slug: String) -> Node3D:
	var made := _bare_disc(slug)
	made.set_meta(&"slug", slug)
	made.add_to_group(OUT)
	return made


## A closed sleeve standing on its bottom edge with its front toward +Z.
static func sleeve(slug: String) -> Node3D:
	var wide := SHELLAC if is_shellac(slug) else LP
	var made := Node3D.new()
	made.name = "Sleeve"
	var middle := Vector3(0, wide / 2.0, 0)
	var colors := colors_of(slug)
	_add(made, Blocks.box_mesh(Vector3(wide, wide, 0.004), "#%s r0.85" % colors[0].lerp(Color("d8ccb0"), 0.35).to_html(false)), middle)
	var front := QuadMesh.new()
	front.size = Vector2.ONE * wide
	front.material = SleeveArt.front(slug)
	_add(made, front, middle + Vector3(0, 0, 0.0022)).name = "Front"
	var back := QuadMesh.new()
	back.size = Vector2.ONE * wide
	back.material = SleeveArt.back(slug)
	var behind := _add(made, back, middle - Vector3(0, 0, 0.0022))
	behind.rotation.y = PI
	return made


## The record in its sleeve, to carry. It lies flat with its front up.
static func held(slug: String) -> Held:
	var record := find(slug)
	var wide := SHELLAC if is_shellac(slug) else LP
	var made := Held.new(StringName("record:" + slug), String(record.get("title", "Unmarked record")), Vector3(wide, 0.008, wide))
	made.data = {"slug": slug}
	made.set_meta(&"slug", slug)
	made.add_to_group(OUT)
	made.mass = 0.25
	var cover := sleeve(slug)
	cover.rotation.x = -PI / 2.0
	cover.position = Vector3(0, 0.004, wide / 2.0)
	made.add_child(cover)
	var record_disc := _bare_disc(slug)
	record_disc.position = Vector3(0.04, 0.003, 0)
	made.add_child(record_disc)
	var away := Transform3D(Basis(Vector3.UP, -0.22) * Basis(Vector3.RIGHT, deg_to_rad(76.0)) * Basis(Vector3.UP, 0.05), Vector3(0.27, -0.19, -0.6))
	made.pose = away
	made.verb = "Read the back"
	var state := {"shown": false}
	made.on_use = func(player: Player) -> void:
		state.shown = not state.shown
		if state.shown and not made.has_node(^"Back"):
			_add_back(made, slug, wide)
		var goal := away
		if state.shown:
			goal = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0.0, -0.01, -0.36))
		made.verb = "Turn it over" if state.shown else "Read the back"
		Hands.of(player).describe()
		Sounds.play(made, "page", Vector3.ZERO, -10.0, 0.8)
		var from := Transform3D(made.basis, made.pose.origin)
		made.create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part: float) -> void:
			var now := from.interpolate_with(goal, part)
			made.pose = now
			made.basis = now.basis, 0.0, 1.0, 0.45)
	return made


## The paper, ink and accent of a record's design.
static func colors_of(slug: String) -> Array[Color]:
	return colors_in(find(slug))


static func colors_in(record: Dictionary) -> Array[Color]:
	var made: Array[Color] = []
	for color: String in record.get("colors", ["#6b5a44", "#f0e6cf", "#b8532a"]):
		made.append(Color(color))
	return made


static func _add_back(made: Held, slug: String, wide: float) -> void:
	var sheet := SleeveArt.page(slug, SleeveArt.Face.BACK, 768)
	sheet.name = "Back"
	made.add_child(sheet)
	var material := StandardMaterial3D.new()
	material.roughness = 0.8
	material.albedo_texture = sheet.get_texture()
	material.emission_enabled = true
	material.emission_texture = sheet.get_texture()
	material.emission_energy_multiplier = 0.18
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * wide
	quad.material = material
	var node := _add(made, quad, Vector3(0, 0.0013, 0))
	node.basis = Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN)


static func _bare_disc(slug: String) -> Node3D:
	var small := is_shellac(slug)
	var radius := 0.127 if small else 0.15
	var made := Node3D.new()
	made.name = "Disc"
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(radius - 0.0008, 0), Vector2(radius, DISC_THICK / 2.0),
			Vector2(radius - 0.0008, DISC_THICK), Vector2(0, DISC_THICK)]
	if not _vinyl.has(small):
		var shader := Shader.new()
		shader.code = VINYL
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter(&"edge", radius)
		if small:
			material.set_shader_parameter(&"tint", Color("171210"))
		_vinyl[small] = material
	_add(made, Shapes.lathe(PackedVector2Array(outline), _vinyl[small], 64), Vector3.ZERO)
	var label := QuadMesh.new()
	label.size = Vector2.ONE * (0.076 if small else 0.1)
	label.orientation = PlaneMesh.FACE_Y
	label.material = SleeveArt.label(slug)
	_add(made, label, Vector3(0, DISC_THICK + 0.0003, 0)).name = "Label"
	return made


static func _add(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
