class_name HospitalXrayFilm
## X-ray films: their pictures, and films to carry and to hang on a light box.
##
##   HospitalXrayFilm.sheet("quill", 0.32)   a film on a quad that faces +Z, lit from behind
##   HospitalXrayFilm.held("quill")          one to carry, "hospital_film:quill"
##
## A film's `look` is how it was taken: "stops" too light or too dark, "contrast",
## "developed", "fog", "milk" and "aim". An empty one is a perfect film.
## `texture` gives the raw picture, which only makes sense through the shader.

const DATA := "res://data/hospital/xray_films.json"
const PICTURES := "res://art/textures/hospital_xray/"
const SHADER := preload("xray_film.gdshader")
const TALL := 1.25 # Times its width.
const PALE := -1.3
const DARK := 1.3

## Films of things nobody had a picture of, taken by the visitor: id to texture.
static var snapshots: Dictionary[String, Texture2D] = {}
static var _films: Dictionary = {}


static func films() -> Dictionary:
	if _films.is_empty():
		_films = Building.read_json(DATA).films
	return _films


## {"title", "caption", "kv", "mas"} and, for some, "drawer" or "box".
static func info(id: String) -> Dictionary:
	return films().get(base_id(id), {})


## "thing/umbrella" is a film of something the visitor brought: "thing" with its own title.
static func base_id(id: String) -> String:
	return id.get_slice("/", 0)


static func title(id: String) -> String:
	if id.is_empty():
		return "a blank film"
	return id.get_slice("/", 1) if "/" in id else String(info(id).get("title", "somebody"))


static func caption(id: String, look: Dictionary = {}) -> String:
	if id.is_empty():
		return "Nobody took a picture on this one."
	if float(look.get("fog", 0.0)) > 0.3:
		return "Fogged. It saw the light before anybody saw it."
	var off := judge(look)
	if off < 0:
		return "Too pale. More light next time."
	if off > 0:
		return "Too dark. Less light next time."
	return String(info(id).get("caption", ""))


static func exists(id: String) -> bool:
	return snapshots.has(id) or ResourceLoader.exists(PICTURES + base_id(id) + ".webp")


static func texture(id: String) -> Texture2D:
	if snapshots.has(id):
		return snapshots[id]
	var path := PICTURES + base_id(id) + ".webp"
	return load(path if ResourceLoader.exists(path) else PICTURES + "empty.webp") as Texture2D


static func material(id: String, look: Dictionary = {}, lit := 1.0) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = SHADER
	made.set_shader_parameter(&"tau", texture(id if not id.is_empty() else "empty"))
	apply(made, id, look)
	made.set_shader_parameter(&"lit", lit)
	return made


static func apply(film: ShaderMaterial, id: String, look: Dictionary) -> void:
	film.set_shader_parameter(&"stops", float(look.get("stops", 0.0)) if not id.is_empty() else -30.0)
	for name: String in ["contrast", "developed"]:
		film.set_shader_parameter(name, float(look.get(name, 1.0)))
	for name: String in ["fog", "milk"]:
		film.set_shader_parameter(name, float(look.get(name, 0.0)))
	var aim: Array = look.get("aim", [0.0, 0.0])
	film.set_shader_parameter(&"aim", Vector2(float(aim[0]), float(aim[1])))
	if id == "tower":
		light_window(film, int(look.get("floor", 30)))


## The brass tower's film has one lit window. It is on another floor each time.
static func light_window(film: ShaderMaterial, storey: int) -> void:
	var up := posmod(storey, 78) / 78.0
	var side := float(posmod(storey * 37, 5)) / 4.0 - 0.5
	var wide := 0.2 if up < 0.5 else (0.14 if up < 0.85 else 0.07)
	film.set_shader_parameter(&"window", Vector3(0.5 + side * wide, 0.83 - up * 0.78, 0.017))


## A film on a quad, its middle at the origin. Lit from behind unless `lit` is less.
static func sheet(id: String, width := 0.32, look: Dictionary = {}, lit := 1.0) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width * TALL)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material(id, look, lit)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 22.0
	return node


## A finished film to carry. Using it holds it up to the light.
static func held(id: String, look: Dictionary = {}) -> Held:
	var made := HospitalThings.make("hospital_film:" + id)
	made.title = "X-ray, " + title(id)
	made.data["look"] = look
	var picture := sheet(id, 0.274, look, 0.3)
	picture.name = "Picture"
	picture.rotation.x = -PI / 2.0
	picture.position.y = 0.0032
	made.add_child(picture)
	made.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.2, -0.2, -0.55))
	made.verb = "Hold it up to the light"
	made.on_use = func(player: Player) -> void: _raise(made, player)
	return made


static func _raise(film: Held, player: Player) -> void:
	var up := not film.data.has("up")
	if up:
		film.data["up"] = true
	else:
		film.data.erase("up")
	var home := Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.2, -0.2, -0.55))
	film.pose = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.0, -0.34)) if up else home
	film.verb = "Lower it" if up else "Hold it up to the light"
	var tween := film.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(film, "basis", film.pose.basis, 0.35)
	var picture := film.get_node(^"Picture") as MeshInstance3D
	tween.tween_property(picture.material_override, "shader_parameter/lit", 0.85 if up else 0.3, 0.35)
	Sounds.play(player.camera, "hospital_xray_film", Vector3(0, 0, -0.3), -10.0)
	Hands.of(player).describe()
	if up:
		Captions.say(player, caption(String(film.id).get_slice(":", 1), look_of(film)))


static func look_of(item: Held) -> Dictionary:
	return item.data.get("look", {}) if item != null else {}


## Its id and how it was taken, for saves. Films made elsewhere are perfect ones.
static func write(item: Held) -> Dictionary:
	return {"id": String(item.id).get_slice(":", 1), "look": look_of(item)}


## -1 too pale, 0 right, 1 too dark. Long developing makes up for a short exposure.
static func judge(look: Dictionary) -> int:
	var off := float(look.get("stops", 0.0)) + 1.6 * log(maxf(float(look.get("developed", 1.0)), 0.05)) / log(2.0)
	return -1 if off < PALE else (1 if off > DARK else 0)
