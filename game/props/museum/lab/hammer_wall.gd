extends Prop
## A pegboard of tools. The rock hammer comes down.

var _hammer: Node3D
var _handle: Interactable


func _ready() -> void:
	_hammer = _make_hammer()
	add_child(_hammer)
	_hammer.position = Vector3(0.42, 1.36, 0.06)
	_handle = handle("", Vector3(0.26, 0.42, 0.12), Vector3(0.42, 1.54, 0.07), _swap)
	_show()


func _swap(player: Player) -> void:
	if _hammer.visible:
		_hammer.hide()
		Hands.of(player).take(_held())
	elif Hands.has(self, "rock_hammer"):
		Hands.of(player).discard()
		_hammer.show()
		sound("click", _hammer.position, -12.0, 0.7)
	_show()


func _process(_delta: float) -> void:
	if not _hammer.visible:
		_show()


func _show() -> void:
	var back := Hands.has(self, "rock_hammer") if is_inside_tree() and not _hammer.visible else false
	_handle.prompt = "Take the rock hammer" if _hammer.visible else "Hang up the hammer"
	_handle.enabled = _hammer.visible or back
	set_process(not _hammer.visible)


func _held() -> Held:
	var held := Held.new(&"rock_hammer", "Rock hammer", Vector3(0.2, 0.05, 0.33))
	var body := _make_hammer()
	body.position = Vector3(0, -0.16, 0)
	held.add_child(body)
	held.verb = "Tap"
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.35, 1.3, 0.1)), Vector3(0.24, -0.2, -0.5))
	held.on_use = func(by: Player) -> void:
		var swing := body.create_tween()
		swing.tween_property(body, "rotation:z", -0.7, 0.09)
		swing.tween_property(body, "rotation:z", 0.0, 0.25)
		Sounds.play(by.camera, "museum_lab_tap", Vector3(0, 0, -0.6), -12.0, randf_range(0.92, 1.08))
	return held


func _make_hammer() -> Node3D:
	var made := Node3D.new()
	tube([Vector3(0, 0, 0), Vector3(0, 0.3, 0)], 0.011, "#8c4a1e r0.5", made)
	tube([Vector3(0, 0, 0), Vector3(0, 0.12, 0)], 0.015, "#1f3f66 r0.7", made)
	rounded(Vector3(0.07, 0.034, 0.03), 0.006, Vector3(0.03, 0.31, 0), "#8a8f94 r0.3 m1", made)
	tube([Vector3(0, 0.315, 0), Vector3(-0.06, 0.31, 0), Vector3(-0.11, 0.29, 0)], 0.009, "#8a8f94 r0.3 m1", made)
	return made
