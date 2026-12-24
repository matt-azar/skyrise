extends Prop
## The wall of cold drinks: three glass doors with a light behind them.

const SORTS: Array[String] = ["dusk", "aqua", "marker"]
const WIDE := 0.8
const SHELVES: Array[float] = [0.3, 0.68, 1.06, 1.44]

var _open: Array[bool] = [false, false, false]
var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _cans: Array[Interactable] = []


func _ready() -> void:
	for i: int in 3:
		var x := (i - 1) * WIDE
		var places: Array[Transform3D] = []
		for level: float in SHELVES:
			for column: int in 9:
				for deep: int in 3:
					places.append(Transform3D(Basis.IDENTITY, Vector3(x + (column - 4) * 0.078, level, 0.14 - deep * 0.08)))
		add_child(RestStopThings.row(SORTS[i], places))
		var door := pivot(Vector3(x - WIDE / 2.0 + 0.02, 1.05, 0.33))
		_doors.append(door)
		var pane := box(Vector3(WIDE - 0.12, 1.66, 0.012), Vector3(WIDE / 2.0 - 0.02, 0, 0), "glass", door)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.05, 1.76, 0.035), Vector3(WIDE / 2.0 - 0.02 + side * (WIDE / 2.0 - 0.045), 0, 0), "#d0d6d6 r0.35 m0.6", door)
			box(Vector3(WIDE - 0.05, 0.05, 0.035), Vector3(WIDE / 2.0 - 0.02, side * 0.855, 0), "#d0d6d6 r0.35 m0.6", door)
		box(Vector3(0.02, 0.4, 0.03), Vector3(WIDE - 0.085, 0, 0.035), "#1c2022 r0.5", door)
		_handles.append(handle("Open the door", Vector3(WIDE - 0.04, 1.76, 0.07), Vector3(WIDE / 2.0 - 0.02, 0, 0), func(_player: Player) -> void: _swing(i), door))
		var can := handle("Take a " + String(RestStopThings.KINDS[SORTS[i]].title).trim_prefix("Can of "), Vector3(WIDE - 0.1, 1.5, 0.1), Vector3(x, 1.0, 0.16), func(player: Player) -> void:
			sound("reststop_can", Vector3(x, 1.1, 0.1), -8.0, randf_range(0.95, 1.1))
			Hands.of(player).take(RestStopThings.make(SORTS[i])))
		can.enabled = false
		_cans.append(can)
	loop("loop_fridge", Vector3(0, 1.0, 0), -14.0, 9.0).play()


func _swing(which: int) -> void:
	_open[which] = not _open[which]
	var now := _open[which]
	_handles[which].prompt = "Close the door" if now else "Open the door"
	_cans[which].enabled = now
	sound("fridge_open" if now else "fridge_close", _doors[which].position, -10.0)
	create_tween().tween_property(_doors[which], "rotation:y", -1.75 if now else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	if now: # They close by themselves.
		await get_tree().create_timer(9.0, false).timeout
		if _open[which]:
			_swing(which)
