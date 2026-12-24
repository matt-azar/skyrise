class_name WhiteRoomHelmet
extends CanvasLayer
## The space suit's helmet while it is worn: the visor before the eyes, breathing,
## and a world that has gone dull. F or Q takes it off, and so does leaving the
## floor, because it belongs to the suit.

signal taken_off

const BREATH := 5.0 # Seconds, as in the recording.
const DULL := 750.0 # Hertz.

var _glass: ShaderMaterial
var _breathing: AudioStreamPlayer
var _filter: AudioEffectLowPassFilter
var _player: Player
var _time := 0.0


func _init(player: Player) -> void:
	_player = player
	layer = 0 # Under the captions.


func _ready() -> void:
	var visor := ColorRect.new()
	visor.set_anchors_preset(Control.PRESET_FULL_RECT)
	visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/white_room/capsule_visor.gdshader") as Shader
	_glass.set_shader_parameter(&"lowered", 0.0)
	visor.material = _glass
	add_child(visor)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_glass, "shader_parameter/lowered", 1.0, 0.7)
	Sounds.set_up()
	_filter = AudioEffectLowPassFilter.new()
	_filter.cutoff_hz = DULL
	AudioServer.add_bus_effect(AudioServer.get_bus_index(Sounds.ROOM_BUS), _filter)
	_breathing = AudioStreamPlayer.new()
	_breathing.stream = Sounds.stream("loop_white_room_capsule_helmet")
	_breathing.volume_db = -12.0
	add_child(_breathing)
	_breathing.play()
	Hands.of(_player) # Makes sure that the F key means something.
	_remind()


func _process(delta: float) -> void:
	var visor := get_child(0) as Control
	_glass.set_shader_parameter(&"shape", visor.size.x / maxf(visor.size.y, 1.0))
	_time = fposmod(_time + delta, BREATH)
	# It mists as breath goes out, and clears slowly.
	var mist := smoothstep(1.9, 3.2, _time) * (1.0 - smoothstep(3.4, 5.0, _time))
	_glass.set_shader_parameter(&"breath", 0.25 + 0.75 * mist)
	if Hands.of(_player).item == null:
		_remind()


## Before anything carried, because the helmet comes off first.
func _input(event: InputEvent) -> void:
	if _player.station != null or _player.frozen:
		return
	if event.is_action_pressed(Hands.USE) or event.is_action_pressed(&"extra"):
		get_viewport().set_input_as_handled()
		take_off()


func take_off() -> void:
	queue_free()


func _remind() -> void:
	Captions.carry(self, "Helmet     [F]  Take off")


func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, i) == _filter:
			AudioServer.remove_bus_effect(bus, i)
	if is_instance_valid(_player) and _player.is_inside_tree():
		var hands := Hands.of(_player)
		if hands.item == null:
			Captions.carry(_player, "")
		else:
			hands.describe()
	taken_off.emit()
