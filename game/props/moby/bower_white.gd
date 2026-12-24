class_name MobyBowerWhite
extends Prop
## The white room of "The Whiteness of the Whale". The longer a visitor stays,
## the less there is of it, down to "a dumb blankness, full of meaning". It
## comes back when they leave, and always near their hands. Its origin is the
## middle of the floor.
##
## Everything white in it is painted by `paint`, so that all of it goes alike.

## The robe was shaken.
signal shaken

const GROUP := &"moby_bower_white"
const BEGINS := 30.0 ## Seconds before anything is lost.
const LASTS := 170.0
const COMES_BACK := 7.0
const HALF := Vector2(5.9, 4.95)
const TRACK := 22 ## Prints of the bear, in the order it made them.
## Shadows: where, how wide and long, which way, and what of. See shadows() in
## tools/assets/moby_bower.py.
const SHADES: Array[Array] = [
	[Vector3(-3.7, 0, -1.75), Vector2(1.7, 1.7), -0.5, 0], # The saddle's is a horse
	[Vector3(0.2, 0, 2.45), Vector2(2.4, 2.4), 0.35, 1], # The bird's is a ship
	[Vector3(-0.65, 0, -2.75), Vector2(1.5, 2.6), 0.3, 2], # The veil's is a tall pale man
	[Vector3(-4.2, 0, 2.95), Vector2(1.2, 1.3), 0.5, 3], # The flowers' are flukes
	[Vector3(4.35, 0, -1.9), Vector2(1.9, 2.1), 0.9, 4], # The robe's stands up
	[Vector3(2.65, 0, -2.1), Vector2(1.7, 1.7), 0.5, 5], # The colt's has gone already
	[Vector3(3.5, 0, 3.35), Vector2(1.0, 1.2), -1.2, 6], # The easel's is a hand
	[Vector3(1.95, 0, -3.45), Vector2(1.8, 1.8), 0.2, 7], # The bust's
]
## Where the one black thing has been seen: place, size, and how it lies.
const HAUNTS: Array[Array] = [
	["sea", Vector3(0, 0.56, 0), 1.0], ["globe", Vector3(4.75, 0.695, 0.72), 0.33], ["stones", Vector3(-0.42, 1.045, 4.22), 0.6],
	["flowers", Vector3(-4.93, 1.42, 3.92), 0.42], ["saddle", Vector3(-3.8, 1.205, -2.92), 1.0],
]

var blank := 0.0
var dusk := 0.0
var staying := 0.0
var haunt := 0
var prints := 3
var is_lamp_low := false

var _skins: Array[ShaderMaterial] = []
var _shared: Dictionary[String, ShaderMaterial] = {}
var _track: MultiMeshInstance3D
var _black: Node3D
var _black_skin: StandardMaterial3D
var _diving := 0.0
var _bust: Node3D
var _air: AudioStreamPlayer3D
var _said := false
var _clock := 0.0


static func of(node: Node) -> MobyBowerWhite:
	return node.get_tree().get_first_node_in_group(GROUP) as MobyBowerWhite if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	var skin := paint()
	for id: String in ["shell", "drifts"]:
		MobyBower.add(self, "white/" + id, skin).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_make_shades()
	_make_track()
	_make_cards()
	MobyBower.add(self, "white/stand", paint("marble_basin", {"gloss": 0.8}), Vector3(2.15, 0, -4.15))
	_bust = pivot(Vector3(2.15, 0.96, -4.15))
	var head := (load("res://art/models/marble_bust_01/marble_bust_01.gltf") as PackedScene).instantiate() as Node3D
	head.scale = Vector3.ONE * 1.15
	_bust.add_child(head)
	for node: Node in head.find_children("*", "MeshInstance3D", true, false):
		var stone := node as MeshInstance3D
		stone.material_override = paint("marble", {"gloss": 0.8, "flat_color": 0.84})
		stone.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_black = pivot(HAUNTS[0][1])
	_black_skin = StandardMaterial3D.new()
	_black_skin.albedo_color = Color("08080a")
	_black_skin.roughness = 0.35
	MobyBower.add(self, "whales/black", _black_skin, Vector3(0, -0.006, -0.08), _black).visibility_range_end = 0.0
	_air = loop("loop_moby_bower_white", Vector3(0, 2.4, 0), -19.0, 12.0)
	MobyBower.every(self, 7.0, _behind_their_back)
	_show_haunt()


## A material for something white. The same `kind` gives the same one.
func paint(kind := "", values := {}, shader := "white") -> ShaderMaterial:
	if _shared.has(kind):
		return _shared[kind]
	var made := MobyBower.paint(shader, values)
	_shared[kind] = made
	_skins.append(made)
	_tell(made)
	return made


func _tell(skin: ShaderMaterial) -> void:
	var player := MobyBower.player_of(self)
	skin.set_shader_parameter(&"blank", blank)
	skin.set_shader_parameter(&"dusk", dusk)
	if player != null:
		skin.set_shader_parameter(&"visitor", player.global_position + Vector3.UP * 0.9)


func holds(at: Vector3) -> bool:
	return absf(at.x) < HALF.x and absf(at.z) < HALF.y and at.y > -1.0 and at.y < 5.0


func _process(delta: float) -> void:
	var near := MobyBower.away(self) < 14.0
	if near != _air.playing:
		_air.playing = near
	if not near:
		staying = 0.0
		blank = 0.0
		return
	_clock += delta
	var inside := holds(to_local(MobyBower.player_of(self).global_position))
	if inside:
		staying += delta
	else:
		staying = maxf(minf(staying, BEGINS + LASTS) - delta * LASTS / COMES_BACK, 0.0)
	blank = clampf((staying - BEGINS) / LASTS, 0.0, 1.0)
	dusk = move_toward(dusk, 1.0 if is_lamp_low else 0.0, delta / 2.5)
	_air.volume_db = lerpf(-19.0, -46.0, blank) # Then not even that.
	if blank >= 1.0 and not _said:
		_said = true
		Captions.say(self, "“a dumb blankness, full of meaning”", 6.0)
	for skin: ShaderMaterial in _skins:
		_tell(skin)
	if HAUNTS[haunt][0] == "sea":
		_swim(delta)


func _make_shades() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = sheet
	many.instance_count = SHADES.size()
	for i: int in SHADES.size():
		var size: Vector2 = SHADES[i][1]
		var lies := Transform3D(Basis(Vector3.UP, SHADES[i][2]) * Basis.from_scale(Vector3(size.x, 1, size.y)), (SHADES[i][0] as Vector3) + Vector3(0, 0.017 + 0.0008 * i, 0))
		many.set_instance_transform(i, lies)
		many.set_instance_custom_data(i, Color(float(SHADES[i][3]), 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint("shade", {"shapes": MobyBower.picture("shadows.png")}, "shade")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The bear came in through the north wall. It goes round the sea toward the
## chairs, a step or two at a time, and nobody has seen it.
static func step(i: int) -> Transform3D:
	var t := i / float(TRACK - 1)
	var path: Array[Vector2] = [Vector2(-1.9, -4.55), Vector2(-2.2, -3.0), Vector2(-2.55, -1.2), Vector2(-2.45, 0.8), Vector2(-1.3, 2.3), Vector2(0.6, 2.75), Vector2(2.4, 1.9), Vector2(3.1, 0.6)]
	var s := t * (path.size() - 1)
	var k := mini(int(s), path.size() - 2)
	var a := path[maxi(k - 1, 0)]
	var b := path[mini(k + 2, path.size() - 1)]
	var at := path[k].cubic_interpolate(path[k + 1], a, b, s - k)
	var next := path[k].cubic_interpolate(path[k + 1], a, b, minf(s - k + 0.05, 1.0))
	var way := (next - at).normalized() if next.distance_to(at) > 0.0001 else Vector2(0.4, -0.9)
	var side := Vector2(-way.y, way.x) * (0.15 if i % 2 else -0.15)
	return Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y) + (0.12 if i % 2 else -0.12)), Vector3(at.x + side.x, 0.0135, at.y + side.y))


func _make_track() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = MobyBower.mesh("white/paw")
	many.instance_count = TRACK
	for i: int in TRACK:
		many.set_instance_transform(i, step(i))
	many.visible_instance_count = prints
	_track = MultiMeshInstance3D.new()
	_track.multimesh = many
	_track.material_override = paint()
	add_child(_track)


## Cards beside the things, with the book's own words.
func _make_cards() -> void:
	const CELL := Vector2i(512, 256)
	var cards := Document.find("moby_bower/white_cards")
	var sheet := SubViewport.new()
	sheet.size = CELL * Vector2i(2, 6)
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	var paper := ColorRect.new()
	paper.size = sheet.size
	sheet.add_child(paper)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var all: Array = cards.get("cards", [])
	for i: int in all.size():
		var corner := Vector2(i % 2, i / 2) * Vector2(CELL)
		var label := Label.new()
		label.text = all[i].text
		label.position = corner + Vector2(24, 14)
		label.size = Vector2(CELL) - Vector2(48, 28)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Lettering.apply(label, "serif", int(all[i].get("points", 34)), Color.BLACK)
		paper.add_child(label)
		var at := Vector3(all[i].at[0], all[i].at[1], all[i].at[2])
		var turn := Basis(Vector3.UP, deg_to_rad(float(all[i].get("yaw", 0)))) * Basis(Vector3.RIGHT, deg_to_rad(-32))
		var low := corner / Vector2(sheet.size)
		var high := low + Vector2(CELL) / Vector2(sheet.size)
		var half := Vector2(0.15, 0.075)
		for q: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			tool.set_normal(turn * Vector3.BACK)
			tool.set_uv(Vector2(lerpf(low.x, high.x, q.x), lerpf(low.y, high.y, q.y)))
			tool.add_vertex(at + turn * Vector3((q.x * 2.0 - 1.0) * half.x, (1.0 - q.y) * 2.0 * half.y, 0))
		if at.y < 0.9 and not bool(all[i].get("lies", false)): # Its little foot
			var foot := cylinder(0.008, at.y, Vector3(at.x, at.y / 2.0, at.z) - turn * Vector3(0, 0, 0.01), "#ffffff")
			foot.material_override = paint("foot", {"flat_color": 0.75})
	var node := part(tool.commit(), Vector3.ZERO)
	node.material_override = paint("card", {"words": sheet.get_texture(), "slant": 0.0}, "page")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- What happens behind the visitor's back ---

func _behind_their_back() -> void:
	if MobyBower.away(self) > 9.0:
		return
	if prints < TRACK and staying > 20.0:
		var at := to_global(step(prints).origin)
		if not MobyBower.is_watched(self, at) and MobyBower.player_of(self).global_position.distance_to(at) > 1.6:
			prints += 1
			_track.multimesh.visible_instance_count = prints
			sound("moby_bower_salt", step(prints - 1).origin, -17.0, randf_range(0.8, 0.95))
	if not MobyBower.is_watched(self, _bust.global_position + Vector3(0, 0.25, 0)):
		var way := to_local(MobyBower.player_of(self).global_position) - _bust.position
		_bust.rotation.y = lerp_angle(_bust.rotation.y, atan2(way.x, way.z), 0.6)
	if randf() < 0.35:
		move_black()


## The one black thing goes somewhere else, if neither place is in sight.
func move_black() -> bool:
	var next := (haunt + 1 + randi() % (HAUNTS.size() - 1)) % HAUNTS.size()
	for i: int in [haunt, next]:
		if MobyBower.is_watched(self, to_global(HAUNTS[i][1])):
			return false
	haunt = next
	_show_haunt()
	return true


func _show_haunt() -> void:
	_diving = 0.0
	_black.show()
	_black.position = HAUNTS[haunt][1]
	_black.scale = Vector3.ONE * float(HAUNTS[haunt][2])
	_black.rotation = Vector3(0.12 if HAUNTS[haunt][0] == "flowers" else 0.0, haunt * 1.9, 0)


## In the milk it swims, and goes under when someone comes too near.
func _swim(delta: float) -> void:
	var turn := _clock * 0.16
	var at := Vector3(cos(turn) * 0.72, 0.0, sin(turn) * 0.6)
	var up := smoothstep(-0.25, 0.35, sin(_clock * 0.42))
	var near := MobyBower.player_of(self).global_position.distance_to(to_global(at + Vector3(0, 0.9, 0))) < 1.15
	_diving = move_toward(_diving, 1.0 if near else 0.0, delta * (1.5 if near else 0.12))
	at.y = 0.553 + lerpf(-0.045, 0.004, up * (1.0 - _diving))
	_black.position = at
	_black.rotation = Vector3(0.10 * cos(_clock * 0.42) - 0.6 * _diving, -turn - PI, 0)
	_black.visible = at.y > 0.52


func shake() -> void:
	shaken.emit()


func set_lamp(low: bool) -> void:
	is_lamp_low = low


func capture() -> Dictionary:
	return {"prints": prints, "haunt": haunt, "low": is_lamp_low}


func restore(state: Dictionary) -> void:
	prints = clampi(int(state.get("prints", prints)), 0, TRACK)
	haunt = clampi(int(state.get("haunt", haunt)), 0, HAUNTS.size() - 1)
	is_lamp_low = bool(state.get("low", false))
	dusk = 1.0 if is_lamp_low else 0.0
	_track.multimesh.visible_instance_count = prints
	_show_haunt()
