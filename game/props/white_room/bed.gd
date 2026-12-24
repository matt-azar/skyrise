extends WhiteRoomProp
## The bed. Sleeping brings the next age. From the last one, the sleeper can
## reach for the slab, and the room begins again.
##
## Seen from behind the mirror, somebody is breathing under the cover.

const TOP := 0.6
const LINES: Array[String] = [
	"You sleep. Somebody lays a table.",
	"You sleep for a very long time.",
	"You wake, and are not alone.",
]
const BREATH := 4.6 # Seconds.

var asleep := false

var _bed: WhiteRoomLying
var _cover: MeshInstance3D
var _shape: MeshInstance3D
var _breath: AudioStreamPlayer3D
var _slept_in := false
var _time := 0.0
var _dark: CanvasLayer


func _ready() -> void:
	middle = Vector3(0, TOP, 0)
	var quilt := "#6f8f78 r0.8"
	_cover = rounded(Vector3(1.98, 0.09, 1.42), 0.04, Vector3(0, TOP + 0.02, 0.32), quilt)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.03, 0.34, 1.42), 0.012, Vector3(side * 0.99, TOP - 0.13, 0.32), quilt)
	rounded(Vector3(1.99, 0.03, 0.26), 0.014, Vector3(0, TOP + 0.075, -0.3), "#eef0ec r0.85")
	# Whoever lies here is only a shape under the cover.
	_shape = part(_sleeper(Blocks.material(quilt)), Vector3(-0.42, TOP + 0.03, 0.28))
	_breath = loop("loop_white_room_breath", Vector3(-0.42, TOP + 0.2, -0.6), -14.0, 9.0)
	_bed = WhiteRoomLying.new()
	_bed.name = "Station"
	_bed.prompt = "Lie down"
	_bed.hint = "[Space]  Close your eyes      [Esc]  Get up"
	_bed.position = Vector3(0, 0.45, 0)
	add_child(_bed)
	Blocks.add_shape(_bed, "Shape", Vector3(2.02, 0.7, 2.0), Vector3.ZERO)
	_bed.view = Marker3D.new()
	_bed.add_child(_bed.view)
	_bed.view.position = Vector3(0.4, 0.62, -0.72)
	_bed.rest = global_basis * Basis.looking_at(Vector3(-0.1, -0.13, 1.0))
	_bed.field_of_view = 78.0
	_bed.began.connect(_lie_down)
	_bed.finished.connect(func() -> void: sound("white_room_sheets", Vector3(0, TOP, 0), -8.0, 1.1))
	_bed.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _bed.is_ready_for_more():
			_use())
	live()
	_show_sleeper(false)


func _grow_old(age: int, _instant: bool) -> void:
	_slept_in = age == WhiteRoom.ABED
	_cover.rotation.y = 0.035 if age >= WhiteRoom.ABED else 0.0


## Someone is in the bed only while the player is somewhere else.
func _process(delta: float) -> void:
	if room == null or not _slept_in:
		if _shape.visible:
			_show_sleeper(false)
		return
	var place := room.player_place()
	var wanted := place != "suite" and not _bed.in_use()
	if wanted != _shape.visible and (not wanted or not room.is_watched(to_global(middle))):
		_show_sleeper(wanted)
	if _shape.visible:
		_time += delta
		var breath := 0.5 + 0.5 * sin(TAU * _time / BREATH)
		_shape.scale = Vector3(1.0, 1.0 + 0.09 * breath, 1.0)


func _show_sleeper(now: bool) -> void:
	_shape.visible = now
	if now:
		_breath.play()
	else:
		_breath.stop()


func _sleeper(material: Material) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for lump: Array in [[Vector3(0.52, 0.4, 0.66), Vector3(0, 0.03, -0.3)], [Vector3(0.44, 0.32, 0.8), Vector3(0.02, 0.03, 0.12)], [Vector3(0.34, 0.24, 0.8), Vector3(0.0, 0.02, 0.42)], [Vector3(0.24, 0.3, 0.2), Vector3(0.0, 0.02, 0.62)]]:
		tool.append_from(Shapes.sphere(lump[0], material, 20), 0, Transform3D(Basis.IDENTITY, lump[1]))
	return tool.commit()


func _lie_down() -> void:
	sound("white_room_sheets", Vector3(0, TOP, 0), -6.0)
	_show_sleeper(false)
	_slept_in = false
	_describe()


func _describe() -> void:
	var last_age := room != null and room.age == WhiteRoom.SLAB
	_bed.say_hint("[Space]  Reach out      [Esc]  Get up" if last_age and room.stars == 0.0 else "[Space]  Close your eyes      [Esc]  Get up")


func _use() -> void:
	if asleep or room == null or room.stars > 0.0:
		return
	if room.age == WhiteRoom.SLAB:
		_bed.say_hint("[Esc]  Get up")
		fact("white_room_reached")
		sound("white_room_stars", Vector3(0, 1.5, 3.0), 0.0)
		room.begin_again()
		return
	_sleep()


func _sleep() -> void:
	asleep = true
	var black := ColorRect.new()
	black.color = Color(0.93, 0.95, 0.95, 0.0) # The light comes through closed eyes.
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark = CanvasLayer.new()
	_dark.layer = 0 # Under the captions.
	_dark.add_child(black)
	add_child(_dark)
	var closing := create_tween()
	closing.tween_property(black, "color:a", 1.0, 2.0)
	await closing.finished
	Captions.say(self, LINES[room.age], 4.0)
	room.set_age(room.age + 1)
	await get_tree().create_timer(4.6, false).timeout
	var opening := create_tween()
	opening.tween_property(black, "color:a", 0.0, 2.4)
	await opening.finished
	_dark.queue_free()
	_dark = null
	asleep = false
	_describe()
