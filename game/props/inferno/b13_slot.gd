class_name InfernoB13Slot
extends Prop
## A slot machine of about 1931. Pull its lever: the reels run and stop one after another. It always gives something back.

const MODEL := "res://art/models/inferno_b13/things.glb"
const PICTURES := 10

var _reels: Array[MeshInstance3D] = []
var _lever: MeshInstance3D
var _busy := false


func _ready() -> void:
	var parts := InfernoParts.of(MODEL)
	for i: int in 3:
		var reel := part(parts.slot_reel, Vector3(-0.09 + 0.09 * i, 1.22, 0.105))
		reel.rotation.x = TAU * float(posmod(hash(String(name)) + i * 7, PICTURES)) / PICTURES
		_reels.append(reel)
	_lever = part(parts.slot_lever, Vector3(0.255, 1.16, 0.06))
	handle("Pull the lever", Vector3(0.6, 0.75, 0.5), Vector3(0.05, 1.2, 0.08), func(_who: Player) -> void: pull())


func pull() -> void:
	if _busy:
		return
	_busy = true
	sound("casino_slots_lever", Vector3(0.3, 1.3, 0.1))
	var arm := create_tween()
	arm.tween_property(_lever, ^"rotation:x", 1.15, 0.35).set_trans(Tween.TRANS_SINE)
	arm.tween_property(_lever, ^"rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i: int in _reels.size():
		var stop := (ceilf(_reels[i].rotation.x / TAU * PICTURES) + PICTURES * (2 + i) + randi_range(0, PICTURES - 1)) * TAU / PICTURES
		var spin := create_tween()
		spin.tween_interval(0.3)
		spin.tween_property(_reels[i], ^"rotation:x", stop, 1.5 + 0.55 * i).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		spin.tween_callback(sound.bind("casino_slots_stop", Vector3(0, 1.2, 0.2), -4.0))
	await get_tree().create_timer(3.4).timeout
	sound("casino_slots_payout", Vector3(0, 0.9, 0.3), -4.0)
	_busy = false
