class_name CathedralChoirLamp
extends Prop
## The sanctuary lamp, on a long chain from the vault, and its cleat on the pier. Let
## it down, trim it, and pull it up again. It never goes out.
## The origin is on the floor under the lamp.

@export var cleat := Vector3(-1.3, 1.2, 2.72) ## From the origin, on a pier that faces -Z.
@export var peak := 13.3 ## Where the chain meets the vault.

const HIGH := 4.1
const LOW := 1.15
const SIZE := 1.45

var is_down := false
var is_trimmed := false

var _bowl: Node3D
var _chain: MeshInstance3D
var _flame: MeshInstance3D
var _cord: Interactable
var _wick: Interactable
var _wheel: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	_bowl = pivot(Vector3(0, HIGH, 0))
	_bowl.scale = Vector3.ONE * SIZE
	_bowl.add_child((load("res://art/models/cathedral/choir_lamp.glb") as PackedScene).instantiate())
	_flame = part(CathedralChoirFlames.mesh(), Vector3(0, 0.175, 0), _bowl)
	_flame.visibility_range_end = 0.0
	_chain = part(Blocks.cylinder_mesh(Vector3(0.018, 1.0, 0.018), "cathedral_choir_gilt"), Vector3.ZERO)
	_chain.visibility_range_end = 0.0
	# The line goes up the pier, over a pulley, and across to the crown of the vault.
	var line := tube([cleat, Vector3(cleat.x, 9.3, cleat.z), Vector3(0, peak, 0)], 0.007, "#6d5f49 r1")
	line.visibility_range_end = 24.0
	_wheel = pivot(cleat)
	rounded(Vector3(0.09, 0.30, 0.03), 0.008, Vector3(0, 0, 0.02), "cathedral_oak_loose", _wheel)
	for y: float in [-0.07, 0.07]:
		var horn := cylinder(0.012, 0.15, Vector3(0, y, -0.03), "cathedral_iron", _wheel)
		horn.rotation.x = 0.25 * signf(y)
	for i: int in 5: # Turns of cord round it
		var turn := rounded(Vector3(0.05, 0.012, 0.05), 0.005, Vector3(0, -0.035 + i * 0.016, -0.03), "#8d7c60 r1", _wheel)
		turn.rotation.y = 0.2 * i
	_cord = handle("", Vector3(0.24, 0.5, 0.16), cleat + Vector3(0, 0, -0.06), func(_player: Player) -> void: _run(not is_down))
	_wick = handle("Trim the lamp", Vector3(0.32, 0.4, 0.32), Vector3(0, 0.18, 0), _trim, _bowl)
	_place(HIGH)
	_show()


func _place(height: float) -> void:
	_bowl.position.y = height
	var foot := height + 0.62 * SIZE
	_chain.position.y = (foot + peak) / 2.0
	_chain.scale.y = peak - foot


func _run(down: bool, instant := false) -> void:
	is_down = down
	if _tween != null:
		_tween.kill()
	if instant:
		_place(LOW if down else HIGH)
	else:
		sound("cathedral_choir_chain", cleat, -2.0)
		_tween = create_tween()
		_tween.tween_method(_place, _bowl.position.y, LOW if down else HIGH, 2.6).set_trans(Tween.TRANS_SINE)
	_show()


func _trim(_player: Player) -> void:
	if is_trimmed:
		Captions.say(self, "Trimmed and full. Seven days’ oil. Up it goes.")
		return
	is_trimmed = true
	sound("cathedral_choir_light", _bowl.position, -6.0)
	Captions.say(self, "You nip the wick and top up the oil. It has not been out since 1390, or so they say.", 5.0)
	_show()


func _show() -> void:
	_cord.prompt = "Pull the lamp up" if is_down else "Let the lamp down"
	_wick.enabled = is_down
	_flame.scale = Vector3.ONE * (1.7 if is_trimmed else 1.1)


func capture() -> Variant:
	return {"down": is_down, "trimmed": is_trimmed}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	is_trimmed = bool(saved.get("trimmed", false))
	_run(bool(saved.get("down", false)), true)
