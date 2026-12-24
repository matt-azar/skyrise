class_name DinerHopLocker
extends Prop
## June's locker. Her cap can be worn, and whatever the customers wrote is pinned up
## inside the door.

const SIZE := Vector3(0.46, 1.7, 0.42) # Matches data/props/diner_hop.json
const HOOK := Vector3(0.0, 1.32, -0.03)
const NOTES := 6

var is_open := false
var worn := false

var _door: Node3D
var _handle: Interactable
var _cap: Node3D
var _cap_handle: Interactable
var _notes: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	_door = pivot(Vector3(-SIZE.x / 2.0 + 0.012, 0.03, SIZE.z / 2.0 + 0.006))
	var leaf := BowlingAssembly.new()
	var wide := SIZE.x - 0.024
	leaf.rounded(Vector3(wide, 1.63, 0.02), 0.006, Vector3(wide / 2.0, 0.82, 0), "#3fb5ac r0.35")
	for i: int in 5:
		leaf.box(Vector3(0.22, 0.008, 0.004), Vector3(wide / 2.0, 1.38 + 0.03 * i, 0.0105), "#17191d r0.6")
	leaf.rounded(Vector3(0.14, 0.05, 0.004), 0.002, Vector3(wide / 2.0, 1.28, 0.011), "#f1e7d0 r0.45")
	leaf.rounded(Vector3(0.022, 0.12, 0.022), 0.008, Vector3(wide - 0.05, 0.85, 0.02), "chrome")
	leaf.box(Vector3(wide - 0.03, 1.58, 0.002), Vector3(wide / 2.0, 0.82, -0.0112), "#349a92 r0.5")
	part(leaf.build(), Vector3.ZERO, _door)
	words("JUNE", 0.036, Vector3(wide / 2.0, 1.28, 0.0145), Color("b81f2b"), "sign", _door).visibility_range_end = 8.0
	_notes = pivot(Vector3.ZERO, _door)
	_handle = handle("Open June’s locker", Vector3(wide, 1.63, 0.05), Vector3(wide / 2.0, 0.82, 0.0), func(_player: Player) -> void: _open(not is_open), _door)
	_cap = pivot(HOOK)
	part(cap_mesh(), Vector3.ZERO, _cap)
	_cap_handle = handle("", Vector3(0.36, 0.28, 0.3), HOOK + Vector3(0, 0.02, 0.0), _wear)
	FloorManager.when_complete(func() -> void:
		var diner := Diner.of(self)
		if diner != null:
			diner.changed.connect(_pin_notes)
			diner.restored.connect(_pin_notes)
		_pin_notes())
	_show()


## The little boat-shaped cap, with a comet on its side. It faces +Z.
static func cap_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var side := PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.142, 0.035), Vector2(0.09, 0.078), Vector2(0, 0.088), Vector2(-0.09, 0.078), Vector2(-0.142, 0.035)])
	for lean: float in [-1.0, 1.0]:
		made.prism(side, 0.006, Vector3(0, 0, lean * 0.03), "#3fb5ac r0.8", Vector3(lean * -20.0, 0, 0))
		made.tube([Vector3(-0.14, 0.004, lean * 0.034), Vector3(0, 0.0, lean * 0.045), Vector3(0.14, 0.004, lean * 0.034)], 0.004, "#f1e7d0 r0.8", 6)
	made.box(Vector3(0.2, 0.004, 0.02), Vector3(0, 0.077, 0), "#349a92 r0.8")
	made.ball(Vector3(0.026, 0.026, 0.006), Vector3(0.05, 0.045, 0.045), "#c4202b r0.6", Vector3(-20, 0, 0), 12)
	for i: int in 3:
		made.box(Vector3(0.06 - 0.012 * absf(i - 1), 0.003, 0.002), Vector3(0.005 - 0.004 * absf(i - 1), 0.045 + (i - 1) * 0.009, 0.0455 - (i - 1) * 0.003), "#c4202b r0.6", Vector3(-20, 0, 0))
	return made.build()


func _open(now: bool) -> void:
	is_open = now
	sound("diner_hop_locker", Vector3(0, 0.9, 0.2), -7.0, 1.0 if now else 0.9)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_door, "rotation:y", _angle(), 0.45).set_trans(Tween.TRANS_SINE)
	_show()


func _angle() -> float:
	return deg_to_rad(-112) if is_open else 0.0


func _wear(player: Player) -> void:
	worn = not worn
	sound("diner_hop_laces", HOOK, -10.0, 1.3)
	player.hint_changed.emit("It fits." if worn else "")
	_show()


func _show() -> void:
	_handle.prompt = "Close the locker" if is_open else "Open June’s locker"
	DinerHopStand.enable(_cap_handle, ("Hang up June’s cap" if worn else "Put on June’s cap") if is_open else "")
	_cap.visible = not worn


## The newest notes from the lot, on the inside of the door.
func _pin_notes() -> void:
	for old: Node in _notes.get_children():
		old.queue_free()
	var kept: Array = DinerHop.shift(self).get("notes", [])
	if kept.is_empty():
		return
	var papers := BowlingAssembly.new()
	for i: int in mini(kept.size(), NOTES):
		var at := Vector3(0.115 + 0.205 * (i % 2), 1.42 - 0.2 * (i / 2), -0.0135)
		var turn := 4.0 * sin(i * 2.3)
		papers.box(Vector3(0.18, 0.17, 0.001), at, "#f1e9a8 r0.9" if i % 3 != 1 else "#f7e3e0 r0.9", Vector3(0, 0, turn))
		papers.ball(Vector3.ONE * 0.012, at + Vector3(0, 0.07, -0.003), "#c4202b r0.3", Vector3.ZERO, 8)
		var line := words(String(kept[-1 - i]), 0.0155, at + Vector3(0, -0.008, -0.0016), Color("26304a"), "hand", _notes)
		line.rotation = Vector3(0, PI, deg_to_rad(-turn))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.width = 0.16 / line.pixel_size
		line.visibility_range_end = 3.0
	part(papers.build(), Vector3.ZERO, _notes)
	Blocks.light_from_probes(_notes)


func capture() -> Variant:
	return {"open": is_open, "worn": worn}


func restore(state: Variant) -> void:
	is_open = bool((state as Dictionary).get("open", false))
	worn = bool((state as Dictionary).get("worn", false))
	_door.rotation.y = _angle()
	_show()
