extends "res://game/props/mall/video/shop.gd"
## A desk phone. Lift it and somebody recorded talks, with music between.

const Pieces := preload("res://game/props/mall/pieces.gd")
const REST := Vector3(0, 0.118, -0.052)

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
	var look: String = {"#d86c9c": "Pink", "#1f8a86": "Teal"}.get(paint.get_slice(" ", 0), "Peach")
	part(Pieces.of("mall_phone", look), Vector3.ZERO)
	_receiver = pivot(REST)
	part(Pieces.of("mall_phone", look + "Receiver"), Vector3.ZERO, _receiver)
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
	tween.tween_property(_receiver, "position", Vector3(-0.2, 0.034, 0.03) if now else REST, 0.3)
	tween.tween_property(_receiver, "rotation:y", 1.9 if now else 0.0, 0.3)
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
