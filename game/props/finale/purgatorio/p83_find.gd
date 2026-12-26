class_name P83Find
extends Prop
## Small things along the track of 83, one for each value of `what`: the starting stone, the sundial with its
## bench, the spout, the siren's shell and the two posts of the laurel wreath.

@export_enum("start", "dial", "spout", "shell", "post", "goal") var what := "start"

const MODEL := "res://art/models/finale_rock/p83_%s.glb"
const MARBLE := Color("#aba293")
const WREATH := &"p83_wreath"
const WATER := preload("res://game/props/finale/purgatorio/p83_spout.gdshader")
const LETTERS := preload("res://game/finale/finale_letters.gdshader")

var _shadow: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _pearl: ShaderMaterial
var _listening := 0.0
var _wreath: Node3D
var _use: Interactable
var _water: MeshInstance3D
var _drinking := 0.0
var _until_look := 0.0


func _ready() -> void:
	set_process(false)
	match what:
		"start":
			_make_start()
		"dial":
			_make_dial()
		"spout":
			_make_spout()
		"shell":
			_make_shell()
		"post", "goal":
			remember()
			add_to_group(WREATH)
			_make_post()


func _make_start() -> void:
	_carved("starting_stone", _stone(MARBLE))
	handle("Set your feet in the grooves", Vector3(3.8, 0.12, 0.6), Vector3(0, 0.05, 0), func(player: Player) -> void:
		sound("finale_p83_stone", Vector3.ZERO, -6.0)
		var x := clampf(to_local(player.global_position).x, -1.6, 1.6)
		player.place(to_global(Vector3(x, 0.08, -0.06)), global_rotation.y + PI, -0.05))


func _make_dial() -> void:
	_carved("dial", _stone(MARBLE))
	var bronze := _bronze()
	_carved("dial_fin", bronze)
	var plate := QuadMesh.new()
	plate.size = Vector2(0.86, 0.86)
	plate.orientation = PlaneMesh.FACE_Y
	var lines := part(plate, Vector3(0, 1.048, 0))
	lines.rotation.y = PI
	var cut := ShaderMaterial.new()
	cut.shader = LETTERS
	cut.set_shader_parameter(&"words", load("res://art/textures/finale_p83/dial.png"))
	cut.set_shader_parameter(&"size", plate.size)
	cut.set_shader_parameter(&"color", Color("#5c4a34"))
	cut.set_shader_parameter(&"edge", 0.003)
	lines.material_override = cut
	# The shadow of the fin: a long thin leaf that lies away from the light.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in [Vector3(-0.010, 0, 0.02), Vector3(-0.006, 0, 1), Vector3(0.010, 0, 0.02), Vector3(0.010, 0, 0.02), Vector3(-0.006, 0, 1), Vector3(0.006, 0, 1)] as Array[Vector3]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(corner)
	_shadow = part(tool.commit(), Vector3(0, 1.0515, 0.0))
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.albedo_color = Color(0.12, 0.11, 0.20, 0.72)
	_shadow.material_override = dark
	Blocks.add_shape(self, "Foot", Vector3(0.6, 1.05, 0.6), Vector3(0, 0.52, 0))
	var seat_at := pivot(Vector3(0, 0, -1.55))
	var bench := _carved("bench", _stone(MARBLE), seat_at)
	bench.position.z = 0.0
	Blocks.add_shape(self, "Bench", Vector3(2.1, 0.45, 0.55), Vector3(0, 0.22, -1.62))
	for x: float in [-0.55, 0.55]:
		var seat := Seat.new()
		seat.position = Vector3(x, 0.50, -1.62)
		add_child(seat)
	set_process(true)


func _make_spout() -> void:
	_carved("spout", _stone(MARBLE))
	_carved("spout_pipe", _bronze())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 18
	for i: int in steps + 1: # A thread of water, round, that thins out as it falls.
		var t := i / float(steps)
		var at := Vector3(0, 1.335 - 0.81 * t * t - 0.02 * t, 0.40 + 0.12 * t)
		for k: int in 7:
			var a := TAU * k / 6.0
			var out := Vector3(cos(a), 0, sin(a))
			tool.set_normal(out)
			tool.set_uv(Vector2(k / 6.0, t))
			tool.add_vertex(at + out * lerpf(0.024, 0.013, sqrt(t)))
	for i: int in steps:
		for k: int in 6:
			for j: int in [0, 7, 1, 1, 7, 8]:
				tool.add_index(i * 7 + k + j)
	var wet := ShaderMaterial.new()
	wet.shader = WATER
	_water = part(tool.commit(), Vector3.ZERO)
	_water.material_override = wet
	var disc := CylinderMesh.new()
	disc.top_radius = 0.375
	disc.bottom_radius = 0.375
	disc.height = 0.002
	disc.cap_bottom = false
	var pool := part(disc, Vector3(0, 0.50, 0.52))
	var still := wet.duplicate() as ShaderMaterial
	still.set_shader_parameter(&"pool", true)
	pool.material_override = still
	Blocks.add_shape(self, "Stone", Vector3(0.8, 1.6, 0.3), Vector3(0, 0.8, 0))
	Blocks.add_shape(self, "Basin", Vector3(0.85, 0.55, 0.8), Vector3(0, 0.27, 0.52))
	loop("loop_rome_forum_water", Vector3(0, 0.6, 0.5), -16.0, 9.0).play()
	handle("Drink", Vector3(0.7, 0.9, 0.7), Vector3(0, 1.0, 0.45), func(_player: Player) -> void:
		sound("finale_p83_drink", Vector3(0, 0.8, 0.5), -4.0)
		create_tween().tween_method(func(on: float) -> void: wet.set_shader_parameter(&"held", sin(on * PI)), 0.0, 1.0, 1.7))


func _make_shell() -> void:
	_carved("fan", _stone(Color("#cfc0ae")))
	_carved("shell_stand", _stone(MARBLE))
	_pearl = _stone(Color("#e9cfc0"), 0.32)
	_pearl.set_shader_parameter(&"shine", 0.35)
	_carved("shell", _pearl).position.y = 0.87
	_hum = loop("loop_finale_p83_shell", Vector3(0, 1.2, 0), -30.0, 16.0)
	_hum.play()
	_lamp = lamp(Vector3(0, 1.35, 0.25), Color("#ffb59a"), 0.0, 3.0)
	Blocks.add_shape(self, "Stand", Vector3(0.55, 1.4, 0.55), Vector3(0, 0.7, 0))
	handle("Listen", Vector3(0.9, 0.7, 0.7), Vector3(0, 1.15, 0.05), func(_player: Player) -> void:
		_listening = 0.0 if _listening > 0.0 else 26.0
		set_process(true))


func _make_post() -> void:
	_carved("post", _stone(MARBLE))
	_carved("peg", _bronze())
	Blocks.add_shape(self, "Post", Vector3(0.36, 1.5, 0.36), Vector3(0, 0.75, 0))
	_wreath = _laurel()
	_wreath.position = Vector3(0, 1.07, 0.215)
	_wreath.rotation.x = -0.10
	add_child(_wreath)
	_wreath.visible = what == "post"
	_use = handle("Take the wreath", Vector3(0.5, 0.6, 0.4), Vector3(0, 1.1, 0.2), func(player: Player) -> void:
		var hands := Hands.of(player)
		if _wreath.visible:
			var held := Held.new(WREATH, "Laurel wreath", Vector3(0.34, 0.06, 0.34))
			var worn := _laurel()
			worn.rotation.x = -0.9
			held.add_child(worn)
			held.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.27, -0.55))
			hands.take(held)
			_wreath.visible = false
		elif Hands.has(self, WREATH):
			hands.discard()
			_wreath.visible = true
		sound("finale_p83_leaves", Vector3(0, 1.1, 0.2), -8.0)
		_say_what())
	_say_what()
	set_process(true)


func _laurel() -> Node3D:
	var node := Node3D.new()
	var green := FinaleFigures.stone(Color("#56682c"), 0.45, 0.0, 0.1)
	green.set_shader_parameter(&"shine", 0.12)
	_carved("wreath", green, node)
	_carved("berries", FinaleFigures.stone(Color("#2b1b33"), 0.3, 0.0, 0.0), node)
	return node


func _say_what() -> void:
	_use.prompt = "Take the wreath" if _wreath.visible else "Hang up the wreath"
	_use.enabled = _wreath.visible or Hands.has(self, WREATH)


func capture() -> Dictionary:
	return {"wreath": _wreath.visible} if _wreath != null else {}


func restore(state: Dictionary) -> void:
	if _wreath != null and state.has("wreath"):
		_wreath.visible = state.wreath
		_say_what()


func _process(delta: float) -> void:
	match what:
		"dial":
			var lap := FinaleAct.here(self) as P83Lap
			if lap == null:
				return
			var way := P83Plan.way("sun", lap.share())
			if way.y < 0.02:
				way = P83Plan.way("moon", lap.share())
			var flat := to_local(global_position - Vector3(way.x, 0, way.z))
			_shadow.visible = way.y > 0.02
			_shadow.rotation.y = atan2(flat.x, flat.z)
			_shadow.scale.z = clampf(0.2 * Vector2(way.x, way.z).length() / maxf(way.y, 0.02), 0.05, 0.42)
		"shell":
			_listening = maxf(_listening - delta, 0.0)
			var on := clampf(_listening, 0.0, 1.0)
			_hum.volume_db = lerpf(_hum.volume_db, lerpf(-30.0, -5.0, on), 1.0 - exp(-1.5 * delta))
			_lamp.light_energy = lerpf(_lamp.light_energy, on * 1.6, 1.0 - exp(-1.5 * delta))
			_pearl.set_shader_parameter(&"glow", Color("#ff9d7c") * (_lamp.light_energy * 0.28))
			if _listening <= 0.0 and _lamp.light_energy < 0.01:
				set_process(false)
		"post", "goal":
			if not _wreath.visible:
				_say_what()
				_until_look -= delta
				if what == "post" and _until_look <= 0.0:
					_until_look = 1.0
					_bring_back()


## A wreath thrown into the sea, or left behind on another level, hangs on its first post again once nobody is near.
func _bring_back() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or Hands.has(self, WREATH) or to_local(player.global_position).length() < 12.0:
		return
	for post: P83Find in get_tree().get_nodes_in_group(WREATH):
		if post._wreath.visible:
			return
	for loose: Hands.Dropped in get_tree().get_nodes_in_group(Hands.Dropped.GROUP):
		if loose.item != null and loose.item.id == WREATH:
			if to_local(loose.global_position).y > -20.0:
				return
			loose.queue_free()
	_wreath.visible = true
	_say_what()


func _stone(color: Color, roughness := 0.6) -> ShaderMaterial:
	return FinaleFigures.stone(color, roughness, 0.0, 0.18)


func _bronze() -> ShaderMaterial:
	var made := FinaleFigures.stone(Color("#8a6a3c"), 0.38, 0.8, 0.0)
	made.set_shader_parameter(&"shine", 0.5)
	return made


func _carved(model: String, material: Material, under: Node3D = self) -> Node3D:
	var whole := Node3D.new()
	var scene := (load(MODEL % model) as PackedScene).instantiate()
	for piece: Node in scene.find_children("part_*", "MeshInstance3D", true, false):
		var copy := part((piece as MeshInstance3D).mesh, Vector3.ZERO, whole)
		copy.material_override = material
		copy.visibility_range_end = 0.0
	scene.free()
	under.add_child(whole)
	return whole
