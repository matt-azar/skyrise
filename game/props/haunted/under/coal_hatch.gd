class_name HauntedCoalHatch
extends HauntedProp
## The coal chute's hatch. It opens on a square of summer sky and a street in
## the 1890s, whatever is above it. A delivery comes down if you wait.

const SECONDS := 26.0
const HATCH := 0.92 # How wide the opening is.
const TOP := 2.93
const CHAIN := Vector3(-1.05, 1.5, 0.95)

var is_open := false
var loads := 0

var _doors: Array[Node3D] = []
var _sky: MeshInstance3D
var _sun: SpotLight3D
var _street: AudioStreamPlayer3D
var _voice: Voice
var _handle: Interactable
var _pull: Node3D
var _turn := 0


func _ready() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(HATCH, HATCH)
	sheet.flip_faces = true
	var sky := ShaderMaterial.new()
	sky.shader = load(HauntedUnder.FOLDER + "summer.gdshader") as Shader
	sheet.material = sky
	_sky = part(sheet, Vector3(0, TOP + 0.02, 0))
	for side: float in [-1.0, 1.0]:
		var leaf := pivot(Vector3(side * HATCH / 2.0, TOP - 0.02, 0))
		box(Vector3(HATCH / 2.0 - 0.01, 0.035, HATCH), Vector3(-side * HATCH / 4.0, 0, 0), "haunted_boards", leaf)
		for z: float in [-0.3, 0.3]:
			box(Vector3(HATCH / 2.0 - 0.04, 0.012, 0.05), Vector3(-side * HATCH / 4.0, -0.022, z), "haunted_iron", leaf)
		_doors.append(leaf)
	_sun = SpotLight3D.new()
	_sun.position = Vector3(0, TOP - 0.05, 0)
	_sun.rotation = Vector3(-PI / 2.0 + 0.3, 0.5, 0)
	_sun.spot_angle = 34.0
	_sun.spot_range = 5.5
	_sun.light_color = Color(1.0, 0.95, 0.82)
	_sun.light_energy = 0.0
	_sun.light_specular = 0.3
	_sun.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_sun)
	_street = loop("loop_haunted_under_street", Vector3(0, TOP, 0), -4.0, 14.0)
	_voice = Voice.add_to(self, Vector3(0, TOP, 0), 0.0)
	_pull = pivot(CHAIN + Vector3(0, 1.4, 0))
	tube([Vector3.ZERO, Vector3(0, -1.32, 0)], 0.005, "haunted_iron", _pull)
	tube([Vector3(-0.05, -1.4, 0), Vector3(0, -1.32, 0), Vector3(0.05, -1.4, 0), Vector3(-0.05, -1.4, 0)], 0.007, "haunted_brass", _pull)
	_handle = handle("", Vector3(0.2, 0.5, 0.2), CHAIN + Vector3(0, 0.12, 0), func(_by: Player) -> void: set_open(not is_open))
	_show(0.0)
	_handle.prompt = "Pull the chain"


func set_open(now: bool) -> void:
	is_open = now
	_turn += 1
	_handle.prompt = "Let the hatch fall shut" if now else "Pull the chain"
	sound("haunted_under_chain", CHAIN, -8.0)
	sound("creak" if now else "cupboard_close", Vector3(0, TOP, 0), -6.0, 0.7)
	var jerk := create_tween()
	jerk.tween_property(_pull, ^"position:y", CHAIN.y + 1.25, 0.15)
	jerk.tween_property(_pull, ^"position:y", CHAIN.y + 1.4, 0.4)
	create_tween().tween_method(_show, 0.0 if now else 1.0, 1.0 if now else 0.0, 1.3 if now else 0.5).set_trans(Tween.TRANS_SINE)
	if not now:
		_street.stop()
		return
	_street.play()
	fact("haunted_coal_hatch")
	var mine := _turn
	await get_tree().create_timer(7.0).timeout
	if mine != _turn:
		return
	_voice.speak("haunted_under/coal_" + ("first" if loads == 0 else "again"))
	await get_tree().create_timer(3.4).timeout
	if mine != _turn:
		return
	_deliver()
	await get_tree().create_timer(SECONDS - 10.4).timeout
	if mine == _turn:
		set_open(false)


func _show(open: float) -> void:
	for i: int in 2:
		_doors[i].rotation.z = open * 1.45 * (1.0 if i == 0 else -1.0)
	_sun.light_energy = open * 5.0
	_sun.visible = open > 0.01
	_sky.visible = open > 0.01


## Lumps fall through the light onto the heap.
func _deliver() -> void:
	loads += 1
	sound("haunted_under_tumble", Vector3(0, 1.0, 0), 0.0)
	for i: int in 34:
		var lump := ball(randf_range(0.03, 0.07), Vector3(randf_range(-0.36, 0.36), TOP - 0.05, randf_range(-0.36, 0.36)), "haunted_under_coal")
		lump.scale = Vector3(1, randf_range(0.6, 0.9), randf_range(0.7, 1.2))
		lump.visible = false
		var to := Vector3(lump.position.x * 2.2, randf_range(0.7, 1.05), lump.position.z * 1.6)
		var fall := lump.create_tween()
		fall.tween_interval(i * 0.075)
		fall.tween_callback(lump.show)
		fall.tween_property(lump, ^"position", to, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(lump, ^"position", to + Vector3(to.x * 0.6, -0.35, 0.35), 0.4).set_trans(Tween.TRANS_QUAD)
		fall.tween_interval(9.0)
		fall.tween_callback(lump.queue_free)
