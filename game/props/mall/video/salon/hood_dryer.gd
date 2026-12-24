extends "res://game/props/mall/video/shop.gd"
## A chair under a hood dryer. It comes on when somebody sits down.

var _hood: Node3D
var _roar: AudioStreamPlayer3D
var _light: MeshInstance3D
var _glow: OmniLight3D
var _seat: Seat
var _on := false
var _minutes := 0.0


func _ready() -> void:
	_hood = pivot(Vector3(0, 1.5, -0.12))
	lathe([Vector2(0.2, 0), Vector2(0.235, 0.02), Vector2(0.24, 0.16), Vector2(0.2, 0.29), Vector2(0.1, 0.35), Vector2(0, 0.36)], Vector3.ZERO, "#e8b8a0 r0.25", _hood)
	lathe([Vector2(0, 0.3), Vector2(0.16, 0.24), Vector2(0.2, 0.12), Vector2(0.2, 0)], Vector3.ZERO, "#2a2c30 r0.8", _hood)
	lathe([Vector2(0.228, 0.0), Vector2(0.25, 0.0), Vector2(0.25, 0.025), Vector2(0.236, 0.025)], Vector3.ZERO, "chrome", _hood)
	_light = box(Vector3(0.03, 0.02, 0.008), Vector3(0.08, 0.1, 0.236), "#5a1a14 r0.4", _hood)
	weld(_hood, [_light])
	words("PERMATIC", 0.028, Vector3(-0.05, 0.11, 0.241), Color("6a3a62"), "round", _hood)
	_glow = lamp(Vector3(0, 1.45, -0.05), Color("ffb070"), 0.0, 1.2)
	_roar = loop("loop_mall_v_hood", Vector3(0, 1.6, -0.1), -30.0, 11.0)
	handle("Lift the hood", Vector3(0.46, 0.34, 0.2), Vector3(0, 1.68, 0.12), func(_player: Player) -> void:
		var up := _hood.rotation.x > -0.4
		sound("mall_v_latch", Vector3(0, 1.6, 0), -12.0, 0.8)
		create_tween().tween_property(_hood, "rotation:x", -0.85 if up else 0.0, 0.5).set_trans(Tween.TRANS_SINE))


func _process(delta: float) -> void:
	if _seat == null:
		for node: Node in find_children("*", "Seat", true, false):
			_seat = node as Seat
		return
	var wanted := _seat.sitter != null
	if wanted != _on:
		_on = wanted
		_minutes = 0.0
		sound("mall_v_switch", Vector3(0, 1.6, 0), -8.0)
		if _on:
			_hood.rotation.x = 0.0
			_roar.play()
		_light.mesh = Blocks.box_mesh(Vector3(0.03, 0.02, 0.008), "#ff5030 r0.4 g2" if _on else "#5a1a14 r0.4")
	if not _on and not _roar.playing:
		return
	_roar.volume_db = move_toward(_roar.volume_db, -3.0 if _on else -40.0, delta * 28.0)
	_roar.pitch_scale = remap(clampf(_roar.volume_db, -40.0, -3.0), -40.0, -3.0, 0.5, 1.0)
	_glow.light_energy = move_toward(_glow.light_energy, 0.6 if _on else 0.0, delta)
	if not _on and _roar.volume_db <= -39.0:
		_roar.stop()
	if _on:
		var before := _minutes
		_minutes += delta
		if before < 9.0 and _minutes >= 9.0:
			Captions.say(self, "You cannot hear the mall from in here. It cannot hear you either.", 5.0)
