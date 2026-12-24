extends "res://game/props/mall/video/shop.gd"
## A desk phone. Lift it and somebody recorded talks, with music between.

@export var file := "mall_video"
@export var lines: Array = ["hot_1", "hot_2", "hot_3"]
@export var music := ""
@export var paint := "#e2bda4 r0.35"
## Seconds of music before the first line and between lines.
@export var gap := 1.2

var lifted := false

var _receiver: Node3D
var _voice: Voice
var _music: AudioStreamPlayer3D
var _handle: Interactable
var _next := 0
var _left := 0.0


func _ready() -> void:
	part(Shapes.prism(PackedVector2Array([Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.1, 0.03), Vector2(-0.08, 0.075), Vector2(-0.1, 0.07)]), 0.2, Blocks.material(paint)), Vector3.ZERO).rotation.y = -PI / 2.0
	var keys := []
	for i: int in 12:
		keys.append([Vector3(0.018, 0.008, 0.014), Vector3(0.012 + (i % 3) * 0.026, 0.062 - (i / 3) * 0.0062, -0.018 + (i / 3) * 0.024), "#f4ecd8 r0.4", Basis(Vector3.RIGHT, 0.245)])
	boxes(keys)
	weld()
	_receiver = pivot(Vector3(-0.055, 0.075, 0))
	rounded(Vector3(0.045, 0.022, 0.21), 0.01, Vector3(0, 0.012, 0), paint, _receiver)
	for z: float in [-0.085, 0.085]:
		rounded(Vector3(0.05, 0.03, 0.05), 0.012, Vector3(0, -0.006, z), paint, _receiver)
	weld(_receiver)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0), -4.0)
	_voice.said.connect(func(_line: String) -> void:
		_left = gap
		if lifted and _music.stream != null:
			_music.play())
	_music = loop("loop_mall_v_hold", Vector3(0, 0.3, 0), -16.0, 5.0) if not music.is_empty() else AudioStreamPlayer3D.new()
	if _music.get_parent() == null:
		add_child(_music)
	else:
		_music.stream = Sounds.stream(music)
	_handle = handle("Pick up the phone", Vector3(0.24, 0.16, 0.24), Vector3(0, 0.06, 0), func(_player: Player) -> void: _lift(not lifted))
	set_process(false)


func _lift(now: bool) -> void:
	lifted = now
	_handle.prompt = "Hang up" if now else "Pick up the phone"
	sound("mall_v_phone_up" if now else "mall_v_phone_down", Vector3(0, 0.1, 0), -6.0)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_receiver, "position", Vector3(-0.2, 0.012, 0.03) if now else Vector3(-0.055, 0.075, 0), 0.3)
	tween.tween_property(_receiver, "rotation:y", 0.35 if now else 0.0, 0.3)
	set_process(now)
	if now:
		_left = gap
		if _music.stream != null:
			_music.play()
	else:
		_voice.quiet()
		_music.stop()


func _process(delta: float) -> void:
	if not is_near(4.5):
		_lift(false)
		return
	if _voice.is_speaking():
		return
	_left -= delta
	if _left <= 0.0:
		_music.stop()
		_voice.speak(file + "/" + String(lines[_next % lines.size()]))
		_next += 1
