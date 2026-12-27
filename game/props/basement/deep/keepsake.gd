class_name DeepKeepsake
extends Held
## What one of the six years left on the chamber's table. Each can be carried off and
## works anywhere in the building, so it doesn't lean on anything down here.

const MODELS := "res://art/models/deep_chamber/things.glb"
const WATCH := "res://art/models/vintage_pocket_watch/vintage_pocket_watch.gltf"
## For each year: its node, title, verb, size, and how it lies in its place on the table.
const KINDS: Dictionary[String, Array] = {
	"1609": ["shell", "Oyster shell", "", Vector3(0.13, 0.04, 0.12), Vector3(0, 20, 0)],
	"1664": ["pipe", "Clay pipe", "", Vector3(0.24, 0.06, 0.03), Vector3(0, 28, 0)],
	"1791": ["spyglass", "Spyglass", "Look through it", Vector3(0.06, 0.06, 0.33), Vector3(0, 55, 0)],
	"1846": ["", "Pocket watch", "Listen to it", Vector3(0.07, 0.03, 0.09), Vector3(0, 0, 0)],
	"1931": ["harmonica", "Harmonica", "Play it", Vector3(0.11, 0.03, 0.03), Vector3(0, -24, 0)],
	"2091": ["jar", "Jar with a fern", "", Vector3(0.1, 0.17, 0.1), Vector3.ZERO],
}
const FIELD := 17.0 # Degrees seen through the spyglass.

var year := ""

var _hands: Array[Node3D] = []
var _raised := false
var _blend := 0.0
var _mask: CanvasLayer
var _quiet := 0.0


static func of_year(which: String) -> DeepKeepsake:
	var kind := KINDS[which]
	var made := DeepKeepsake.new(StringName("deep_" + which), kind[1], kind[3])
	made.year = which
	made.verb = kind[2]
	made.precious = true
	made.mass = 0.15 if which != "2091" else 0.6
	if not made.verb.is_empty():
		made.on_use = made._on_used
	if which == "1846":
		made._add_watch()
	else:
		made._add(MODELS, kind[0])
		if which == "2091":
			made._add(MODELS, "jar_glass")
	match which:
		"1791":
			made.pose = Transform3D(Basis.from_euler(Vector3(0.25, PI + 0.5, 0)), Vector3(0.2, -0.24, -0.45))
		"1846":
			made.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.1, 0)), Vector3(0.13, -0.16, -0.34))
		"2091":
			made.pose.origin = Vector3(0.2, -0.3, -0.45)
		_:
			made.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 0)), Vector3(0.15, -0.18, -0.36))
	made.process_priority = 100 # After the player has set the camera.
	return made


## The parts of one node of a file, without the scene around it.
static func pick(file: String, part: String) -> MeshInstance3D:
	var scene := (load(file) as PackedScene).instantiate()
	var found := scene.find_child(part, true, false) as MeshInstance3D
	found.get_parent().remove_child(found)
	found.owner = null
	scene.queue_free()
	return found


func _add(file: String, part: String) -> void:
	add_child(pick(file, part))


## It keeps the time of the player's own clock.
func _add_watch() -> void:
	var flat := Node3D.new()
	flat.rotation.x = -PI / 2.0
	flat.position = Vector3(0, 0.007, 0.01)
	add_child(flat)
	for part: String in ["", "_hour_hand", "_minute_hand", "_second_hand"]:
		var node := pick(WATCH, "vintage_pocket_watch" + part)
		node.position = Vector3.ZERO
		flat.add_child(node)
		if not part.is_empty():
			_hands.append(node)


func _on_used(player: Player) -> void:
	match year:
		"1791":
			_raised = not _raised
			verb = "Lower it" if _raised else "Look through it"
			Hands.of(player).describe()
			Sounds.play(self, "deep_cork", Vector3.ZERO, -16.0, 0.8)
		"1846":
			Sounds.play(self, "gym_ring_stopwatch", Vector3.ZERO, -4.0, 1.3)
		"1931":
			if _quiet <= 0.0:
				_quiet = 3.0
				Sounds.play(self, "harmonica", Vector3.ZERO, -4.0, [1.0, 1.122, 0.891, 1.335].pick_random())


func _process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	if year == "1846":
		var now := Time.get_time_dict_from_system()
		var minutes := float(now.minute) + float(now.second) / 60.0
		# The hands were modeled at different times: these are what each shows unturned.
		_hands[0].rotation.z = deg_to_rad(36.7) - TAU * (fmod(now.hour, 12.0) + minutes / 60.0) / 12.0
		_hands[1].rotation.z = deg_to_rad(54.0) - TAU * minutes / 60.0
		_hands[2].rotation.z = deg_to_rad(-46.0) - TAU * float(now.second) / 60.0
	elif year == "1791":
		_look(delta)


func _look(delta: float) -> void:
	var hands := get_parent() as Hands
	var player := get_tree().get_first_node_in_group(&"player") as Player if hands != null else null
	if player == null or player.station != null:
		_lower()
		return
	_blend = move_toward(_blend, 1.0 if _raised else 0.0, delta * 4.0)
	visible = _blend < 0.6
	if _blend <= 0.0:
		if _mask != null:
			_mask.queue_free()
			_mask = null
		return
	if _mask == null:
		_mask = CanvasLayer.new()
		_mask.layer = -1
		add_child(_mask)
		var ring := ColorRect.new()
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/basement/deep/spyglass.gdshader") as Shader
		ring.material = look
		_mask.add_child(ring)
	((_mask.get_child(0) as ColorRect).material as ShaderMaterial).set_shader_parameter(&"closed", 1.0 - _blend)
	var eased := smoothstep(0.0, 1.0, _blend)
	player.camera.fov = lerpf(player.camera.fov, FIELD, eased)


func _lower() -> void:
	if not _raised and _blend <= 0.0:
		return
	_raised = false
	_blend = 0.0
	verb = "Look through it"
	visible = true
	if _mask != null:
		_mask.queue_free()
		_mask = null


func _exit_tree() -> void:
	_lower()
