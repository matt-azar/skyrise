extends Prop
## A disk drive the size of a washing machine, and as loud. It has to stop
## before the lid opens, and then the whole pack of disks lifts out.

const WELL := Vector3(0, 0.755, 0.03)
const PACK_ID := "office80_disk_pack"
const SPIN_UP := 3.4

@export var starts_with_pack := true
@export var starts_spinning := true

var spinning := false
var has_pack := true

var _lid: Node3D
var _is_open := false
var _lid_handle: Interactable
var _pack_handle: Interactable
var _pack: Node3D
var _speed := 0.0
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _switch: Node3D


func _ready() -> void:
	has_pack = starts_with_pack
	_lid = pivot(Vector3(0, 0.92, -0.30))
	var frame := "#cfc4a8 r0.55"
	rounded(Vector3(0.585, 0.045, 0.05), 0.012, Vector3(0, 0.022, 0.655), frame, _lid)
	rounded(Vector3(0.585, 0.045, 0.07), 0.012, Vector3(0, 0.022, 0.03), frame, _lid)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.05, 0.045, 0.66), 0.012, Vector3(side * 0.267, 0.022, 0.34), frame, _lid)
	rounded(Vector3(0.50, 0.03, 0.59), 0.012, Vector3(0, 0.035, 0.345), "#3a3028 r0.08 a0.45", _lid)
	rounded(Vector3(0.16, 0.016, 0.022), 0.006, Vector3(0, 0.03, 0.688), "chrome", _lid)
	_lid_handle = handle("Open the lid", Vector3(0.6, 0.07, 0.7), Vector3(0, 0.03, 0.34), func(_player: Player) -> void: _use_lid(), _lid)
	_pack_handle = handle("", Vector3(0.38, 0.17, 0.38), WELL + Vector3.UP * 0.07, _use_pack)
	_pack_handle.enabled = false
	_switch = pivot(Vector3(0.19, 0.825, 0.388))
	rounded(Vector3(0.05, 0.034, 0.014), 0.004, Vector3.ZERO, "#c79a34 r0.5", _switch)
	words("START\nSTOP", 0.011, Vector3(0.19, 0.825, 0.3965), Color("26201a"), "sign").line_spacing = -8.0
	handle("Start or stop the disks", Vector3(0.09, 0.08, 0.04), Vector3(0.19, 0.825, 0.395), func(_player: Player) -> void: _use_switch())
	_lamp = cylinder(0.008, 0.008, Vector3(0.10, 0.825, 0.386), "#62f08a g1.1")
	_lamp.rotation.x = PI / 2.0
	words("TESSERA  DISK STORAGE  29 MB", 0.02, Vector3(-0.09, 0.825, 0.3865), Color("e6dcc0"), "sign")
	_hum = loop("loop_office80_disk", Vector3(0, 0.6, 0), -13.0, 9.0)
	_show_pack()
	_set_spinning(starts_spinning and has_pack, false)
	remember()


func capture() -> Dictionary:
	return {"pack": has_pack, "spinning": spinning, "open": _is_open}


func restore(saved: Dictionary) -> void:
	has_pack = bool(saved.get("pack", true))
	_show_pack()
	_set_spinning(bool(saved.get("spinning", false)) and has_pack, false)
	_set_lid(bool(saved.get("open", false)) and not spinning, false)


## Six disks on a spindle, with a handle. The origin is under the middle.
static func make_pack() -> Node3D:
	var pack := MeshInstance3D.new()
	var parts: Array = []
	for i: int in 6:
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.178, 0), Vector2(0.178, 0.002), Vector2(0.05, 0.002)]), Blocks.material("#5a3622 r0.2 m0.4"), 48), Transform3D(Basis.IDENTITY, Vector3(0, 0.012 + i * 0.019, 0))])
	parts.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.056, 0.118), Vector2(0.045, 0.126), Vector2(0, 0.126)]), Blocks.material("#8d8a80 r0.4 m0.7")), Transform3D.IDENTITY])
	parts.append([Shapes.tube(PackedVector3Array([Vector3(-0.045, 0.12, 0), Vector3(-0.045, 0.145, 0), Vector3(-0.035, 0.155, 0), Vector3(0.035, 0.155, 0), Vector3(0.045, 0.145, 0), Vector3(0.045, 0.12, 0)]), 0.006, Blocks.material("#2a2522 r0.35")), Transform3D.IDENTITY])
	parts.append([Blocks.box_mesh(Vector3(0.05, 0.0006, 0.022), "#ece6d4 r0.9"), Transform3D(Basis.IDENTITY, Vector3(0, 0.1095, 0.11))])
	pack.mesh = Office80Reel.join(parts)
	pack.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return pack


func _show_pack() -> void:
	if _pack != null:
		_pack.queue_free()
		_pack = null
	if has_pack:
		_pack = make_pack()
		_pack.position = WELL
		add_child(_pack)


func _use_lid() -> void:
	if spinning or _speed > 0.05:
		Captions.say(self, "The lid is locked while the disks turn. There is a switch.")
		sound("office80_cabinet_latch", Vector3(0, 0.92, 0.38), -12.0, 1.4)
		return
	_set_lid(not _is_open)


func _set_lid(open: bool, slowly := true) -> void:
	_is_open = open
	_lid_handle.prompt = "Close the lid" if open else "Open the lid"
	_pack_handle.enabled = open
	var angle := -1.35 if open else 0.0
	if slowly:
		sound("office80_cabinet_latch", Vector3(0, 0.92, 0.35), -9.0, 0.9)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "rotation:x", angle, 0.6)
	else:
		_lid.rotation.x = angle


func _use_pack(player: Player) -> void:
	var offered := Hands.has(self, PACK_ID)
	if has_pack and not offered:
		has_pack = false
		_show_pack()
		var held := Held.new(PACK_ID, "Disk pack", Vector3(0.36, 0.16, 0.36))
		held.add_child(make_pack())
		held.mass = 4.0
		held.pose = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.12, -0.42, -0.62))
		held.verb = "Read label"
		held.on_use = func(by: Player) -> void: Captions.say(by, "RECORDS A TO Z, 1891 TO DATE. 29 MB. DO NOT DROP.")
		Hands.of(player).take(held)
		sound("office80_cabinet_latch", WELL, -11.0, 0.7)
	elif not has_pack and offered:
		Hands.of(player).discard()
		has_pack = true
		_show_pack()
		sound("office80_cabinet_latch", WELL, -8.0, 0.6)


func _use_switch() -> void:
	sound("office80_panel_button", _switch.position, -9.0)
	var push := create_tween()
	push.tween_property(_switch, "position:z", 0.382, 0.05)
	push.tween_property(_switch, "position:z", 0.388, 0.12)
	if not spinning and not has_pack:
		Captions.say(self, "There is no disk pack in it.")
		return
	if not spinning and _is_open:
		_set_lid(false)
	_set_spinning(not spinning)


func _set_spinning(spin: bool, slowly := true) -> void:
	spinning = spin
	(_lamp.mesh as CylinderMesh).material = Blocks.material("#62f08a g1.1" if spin else "#4a1c10 r0.4")
	if not slowly:
		_speed = 1.0 if spin else 0.0
		_hum.pitch_scale = 1.0
		_hum.playing = spin
	elif spin:
		sound("office80_disk_start", WELL, -10.0)
	else:
		create_tween().tween_property(_hum, "pitch_scale", 0.25, 1.8)


func _process(delta: float) -> void:
	if _is_open:
		var offered := Hands.has(self, PACK_ID)
		_pack_handle.prompt = "Lift out the disk pack" if has_pack else ("Lower the disk pack in" if offered else "Empty. It takes a disk pack")
	if not spinning and _speed <= 0.0:
		return
	var was := _speed
	_speed = move_toward(_speed, 1.0 if spinning else 0.0, delta / (SPIN_UP if spinning else 2.0))
	if was < 1.0 and _speed >= 1.0:
		_hum.pitch_scale = 1.0
		_hum.play()
	elif was > 0.0 and _speed <= 0.0:
		_hum.stop()
	if _pack != null:
		_pack.rotation.y += _speed * 34.0 * delta
