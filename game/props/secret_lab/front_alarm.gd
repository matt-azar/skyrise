extends Prop
## The test alarm's lever. The lab hears `alarm` from it. It stops by itself.

const SECONDS := 15.0

var is_on := false

var _lever: Node3D
var _handle: Interactable
var _turn := 0


func _ready() -> void:
	part(LabFrontKit.picture("alarm"), Vector3(0, 0.17, 0.082))
	_lever = pivot(Vector3(0, -0.02, 0.09))
	part(LabFrontKit.join([[Blocks.rounded_mesh(Vector3(0.022, 0.13, 0.014), 0.005, "#b9bcbd r0.3 m0.9"), LabFrontKit.at(0, 0.05, 0.006)],
		[Blocks.cylinder_mesh(Vector3(0.034, 0.1, 0.034), "#a81f6b r0.4"), LabFrontKit.at(0, 0.115, 0.012, Vector3(0, 0, PI / 2.0))],
		[Blocks.cylinder_mesh(Vector3(0.05, 0.03, 0.05), "#7f8486 r0.4 m0.8"), LabFrontKit.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))]]), Vector3.ZERO, _lever)
	_handle = handle("Test the alarm", Vector3(0.32, 0.46, 0.18), Vector3(0, 0.05, 0.1), func(_player: Player) -> void: switch_to(not is_on))


func _exit_tree() -> void:
	is_on = false


func switch_to(now: bool) -> void:
	is_on = now
	_turn += 1
	var mine := _turn
	_handle.prompt = "Stop the test" if now else "Test the alarm"
	sound("lab_front_lever", Vector3.ZERO, -5.0)
	create_tween().tween_property(_lever, "rotation:z", -2.2 if now else 0.0, 0.18).set_trans(Tween.TRANS_BACK)
	var lab := SecretLab.of(self)
	if lab != null:
		lab.tell(&"alarm", {"on": now})
	if now:
		await get_tree().create_timer(SECONDS, false).timeout
		if is_on and mine == _turn:
			switch_to(false)
