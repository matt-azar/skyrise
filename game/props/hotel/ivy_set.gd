class_name HotelIvySet
extends ScreenStation
## The glass of Ivy's portable set. It works like a machine in the arcade, but
## its best scores stay with the hotel.

var game: HotelIvyGame

var _voice: AudioStreamPlayer3D


func _init() -> void:
	super()
	name = "IvySet"


func _ready() -> void:
	game = HotelIvyGame.new()
	screen_size = Vector2(0.27, 0.253)
	super()
	add_to_group(FloorManager.PERSIST)
	wants_mouse = false
	prompt = "Play the little set"
	hint = ""
	viewport.size = game.size * 2
	viewport.size_2d_override = game.size
	viewport.size_2d_override_stretch = true
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/arcade/screen.gdshader")
	glass.set_shader_parameter(&"picture", viewport.get_texture())
	glass.set_shader_parameter(&"dots", Vector2(game.size))
	((get_node(^"Glass") as MeshInstance3D).mesh as QuadMesh).material = glass
	view.position.z = 0.24
	_voice = AudioStreamPlayer3D.new()
	_voice.unit_size = 1.5
	_voice.volume_db = -8.0
	add_child(_voice)
	game.sounded.connect(func(stream: AudioStream) -> void:
		_voice.stream = stream
		_voice.play())
	game.scores_changed.connect(func(_scores: Array) -> void: Facts.put("hotel.upstairs"))


func capture() -> Variant:
	return game.scores


func restore(state: Variant) -> void:
	game.scores = (state as Array).map(func(score: Variant) -> int: return int(score))
	game.queue_redraw()


func _make_interface() -> Control:
	var frame := Control.new()
	frame.add_child(game)
	return frame


func _begin() -> void:
	super()
	game.set_active(true)


func _finish() -> void:
	game.set_active(false)
	super()


func _station_input(_event: InputEvent) -> void:
	pass # The game reads the controls itself.
