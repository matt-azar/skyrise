extends WhiteRoomProp
## The black slab. Nothing on it, nothing in it. One stands in the dark room and
## one, sometimes, at the foot of the bed. Touching either leads to the other.

const SECONDS := 7.5
const NEAR := 4.5

## This is the one in the dark, where nobody has ever lit it.
@export var waits := false

var traveling := false

var _tone: AudioStreamPlayer3D
var _cover: CanvasLayer


func _ready() -> void:
	middle = Vector3(0, 1.4, 0)
	room_needed = 2.4
	_tone = loop("loop_white_room_slab", Vector3(0, 1.4, 0), -60.0, 13.0)
	handle("Touch it", Vector3(1.14, 2.4, 0.3), Vector3(0, 1.25, 0), _touch)
	if waits: # Just enough light to see that something is missing from it.
		for side: float in [-1.0, 1.0]:
			lamp(Vector3(side * 1.6, 0.4, -0.5), Color(0.55, 0.7, 1.0), 0.5, 3.2)
	live()


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or not here:
		_tone.stop()
		return
	# Voices, only to those who come close.
	var close := 1.0 - clampf((player.global_position.distance_to(global_position) - 0.8) / NEAR, 0.0, 1.0)
	if close > 0.0 and not _tone.playing:
		_tone.play()
	elif close <= 0.0 and _tone.playing:
		_tone.stop()
	_tone.volume_db = lerpf(-34.0, -3.0, close)


func _touch(player: Player) -> void:
	if traveling:
		return
	traveling = true
	fact("white_room_slab")
	player.frozen = true
	_tone.stop()
	var light := ColorRect.new()
	light.set_anchors_preset(Control.PRESET_FULL_RECT)
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/white_room/journey.gdshader") as Shader
	var screen := get_viewport().get_visible_rect().size
	look.set_shader_parameter(&"shape", screen.x / maxf(screen.y, 1.0))
	light.material = look
	_cover = CanvasLayer.new()
	_cover.layer = 0 # Under the captions.
	_cover.add_child(light)
	add_child(_cover)
	sound("white_room_journey", Vector3(0, 1.5, 0), -3.0)
	var going := create_tween()
	going.tween_method(func(share: float) -> void: look.set_shader_parameter(&"progress", share), 0.0, 1.0, SECONDS)
	await going.finished
	_arrive(player)
	var white := ColorRect.new()
	white.color = Color(0.96, 0.98, 1.0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(white)
	light.queue_free()
	var opening := create_tween()
	opening.tween_property(white, "color:a", 0.0, 2.2)
	await opening.finished
	_end(player)


## Out of the dark into the suite, or the other way.
func _arrive(player: Player) -> void:
	var up := Vector3.UP * (global_position.y + 0.02)
	if waits:
		if room != null:
			room.set_age(WhiteRoom.SLAB)
		player.place(Vector3(12.6, 0, 8.4) + up, PI, 0.0) # Before the slab, with the bed beyond.
	else:
		player.place(Vector3(-14, 0, -12.2) + up, PI, 0.0) # With the slab behind.


func _end(player: Player) -> void:
	traveling = false
	if _cover != null:
		_cover.queue_free()
		_cover = null
	if is_instance_valid(player):
		player.frozen = false


func _exit_tree() -> void:
	if traveling:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			player.frozen = false
