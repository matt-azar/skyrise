extends Prop
## A light table with eight frames of news film on it and a loupe. Each frame is
## a little closer to the same window.

const FRAMES := 8
const TOP := 0.915
const NOTES: Array[String] = [
	"Roll 45, frame 1. The skyline at dusk.", "Frame 2. One window on.", "Frame 3. The lens is getting closer.", "Frame 4. The camera, the log says, never moved.",
	"Frame 5. A desk. A lamp.", "Frame 6. A typewriter, and a chair pushed back.", "Frame 7. Someone has only just stood up.", "Frame 8. The lamp again. Still on.",
]

var frame := 0
var on := true

var _station: PropStation
var _loupe: Node3D
var _glass: MeshInstance3D
var _film: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	remember()
	_glass = box(Vector3(1.12, 0.006, 0.5), Vector3(0, TOP, 0), "#f4f1e4 g1.6")
	_light = lamp(Vector3(0, 1.25, 0.1), Color("fff4dc"), 0.7, 2.2)
	var view := SubViewport.new()
	view.size = Vector2i(1024, 384)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.add_child(Film.new())
	add_child(view)
	_film = StandardMaterial3D.new()
	_film.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_film.albedo_texture = view.get_texture()
	_film.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for strip: int in 2: # Two strips of four frames, with their edges.
		box(Vector3(0.94, 0.002, 0.17), Vector3(0, TOP + 0.004, -0.11 + strip * 0.21), "#1a1512 r0.3")
		for hole: int in 32:
			for side: float in [-1.0, 1.0]:
				if hole % 2 == 0:
					box(Vector3(0.012, 0.001, 0.007), Vector3(-0.45 + hole * 0.029, TOP + 0.0055, -0.11 + strip * 0.21 + side * 0.077), "#f4f1e4 g1.2")
	for i: int in FRAMES:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.215, 0.13)
		var picture := _film.duplicate() as StandardMaterial3D
		picture.uv1_scale = Vector3(0.25, 0.5, 1)
		picture.uv1_offset = Vector3((i % 4) * 0.25, (i / 4) * 0.5, 0)
		quad.material = picture
		var node := part(quad, _place(i))
		node.rotation.x = -PI / 2.0
	_loupe = pivot(_place(0))
	lathe([Vector2(0.05, 0.0), Vector2(0.054, 0.0), Vector2(0.048, 0.05), Vector2(0.044, 0.05), Vector2(0.05, 0.0)], Vector3.ZERO, "#17181a r0.25", _loupe)
	_station = station("Look at the film", "[A] [D]  Next frame      [Space]  Table light      [Esc]  Done", Vector3(1.1, 0.14, 0.5), Vector3(0, TOP, 0), Vector3(0, 1.5, 0.3), Vector3(0, TOP, 0))
	_station.began.connect(_look)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			step(1)
		elif event.is_action_pressed(&"left"):
			step(-1)
		elif event is InputEventKey and event.is_action_pressed(&"fire"):
			switch(not on))


func step(by: int) -> void:
	frame = clampi(frame + by, 0, FRAMES - 1)
	sound("click", _place(frame), -16.0, 1.2)
	_look()


func switch(now: bool) -> void:
	on = now
	sound("switch", Vector3(0.5, TOP, 0.2), -10.0)
	_glass.mesh.surface_set_material(0, Blocks.material("#f4f1e4 g1.6" if on else "#b9b6aa r0.3"))
	_light.visible = on


func capture() -> Variant:
	return {"frame": frame, "on": on}


func restore(state: Variant) -> void:
	frame = int(state.frame)
	switch(bool(state.on))
	_loupe.position = _place(frame) + Vector3(0.14, 0, 0.02)


func _place(i: int) -> Vector3:
	return Vector3(-0.345 + (i % 4) * 0.23, TOP + 0.007, -0.11 + (i / 4) * 0.21)


func _look() -> void:
	if not _station.in_use():
		return
	var at := _place(frame)
	create_tween().tween_property(_loupe, "position", at + Vector3(0.14, 0, 0.02), 0.25).set_trans(Tween.TRANS_SINE)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	var from := _station.view.global_transform
	var to := global_transform * Transform3D(Basis.looking_at(Vector3(0, -1, -0.12), Vector3.FORWARD), at + Vector3(0, 0.15, 0.016))
	tween.tween_method(func(part_way: float) -> void: _station.aim(from.interpolate_with(to, part_way)), 0.0, 1.0, 0.35)
	Captions.say(self, NOTES[frame], 5.0)


## Eight pictures side by side, each nearer to one window.
class Film extends Control:
	const CELL := Vector2(256, 192)

	func _init() -> void:
		size = Vector2(1024, 384)

	func _draw() -> void:
		for i: int in 8:
			var corner := Vector2(i % 4, i / 4) * CELL
			var closer := pow(1.95, i)
			_scene(corner, closer, i)

	func _scene(corner: Vector2, closer: float, number: int) -> void:
		var frame_rect := Rect2(corner, CELL)
		var window := corner + CELL * Vector2(0.5, 0.48)
		for band: int in 8:
			var sky := Color("#2b3358").lerp(Color("#d98a4a"), pow(band / 7.0, 1.4))
			draw_rect(Rect2(corner.x, corner.y + band * 24, CELL.x, 24), sky)
		var dice := RandomNumberGenerator.new()
		dice.seed = 45
		for n: int in 26: # The city, spreading as the lens closes in.
			var x := (n - 13) * 14.0 + dice.randf_range(-4, 4)
			var top := dice.randf_range(6, 60)
			var wide := dice.randf_range(9, 16)
			_clipped(Rect2(window + Vector2(x, top) * closer, Vector2(wide, 200) * closer), frame_rect, Color("#1a2036").lerp(Color("#39324a"), dice.randf()))
		_clipped(Rect2(window + Vector2(-9, -26) * closer, Vector2(18, 300) * closer), frame_rect, Color("#10141f"))
		for row: int in range(-6, 14):
			for column: int in range(-3, 4):
				if row == 0 and column == 0:
					continue
				_clipped(Rect2(window + Vector2(column * 2.4 - 0.75, row * 4.0 - 1.2) * closer, Vector2(1.5, 2.4) * closer), frame_rect, Color("#1e2536"))
		if number == 0:
			return
		var pane := Rect2(window + Vector2(-0.75, -1.2) * closer, Vector2(1.5, 2.4) * closer)
		_clipped(pane, frame_rect, Color("#ffd58a"))
		if number < 4:
			return
		# The room behind it: a desk, a lamp, a typewriter, a chair.
		var wide := pane.size.x
		var dark := Color("#6a4220")
		var floor_line := pane.position + pane.size * Vector2(0, 0.72)
		_clipped(Rect2(floor_line + Vector2(wide * 0.12, 0), Vector2(wide * 0.62, wide * 0.05)), frame_rect, dark)
		_clipped(Rect2(floor_line + Vector2(wide * 0.16, 0), Vector2(wide * 0.05, wide * 0.4)), frame_rect, dark)
		_clipped(Rect2(floor_line + Vector2(wide * 0.64, 0), Vector2(wide * 0.05, wide * 0.4)), frame_rect, dark)
		_clipped(Rect2(floor_line + Vector2(wide * 0.2, -wide * 0.2), Vector2(wide * 0.02, wide * 0.2)), frame_rect, dark)
		_clipped(Rect2(floor_line + Vector2(wide * 0.14, -wide * 0.27), Vector2(wide * 0.14, wide * 0.08)), frame_rect, Color("#c9652a"))
		if number >= 5:
			_clipped(Rect2(floor_line + Vector2(wide * 0.38, -wide * 0.09), Vector2(wide * 0.2, wide * 0.09)), frame_rect, Color("#2f6f73"))
			_clipped(Rect2(floor_line + Vector2(wide * 0.42, -wide * 0.2), Vector2(wide * 0.12, wide * 0.12)), frame_rect, Color("#fff8e8"))
			_clipped(Rect2(floor_line + Vector2(wide * 0.82, -wide * 0.24), Vector2(wide * 0.05, wide * 0.5)), frame_rect, dark)
			_clipped(Rect2(floor_line + Vector2(wide * 0.72, wide * 0.1), Vector2(wide * 0.15, wide * 0.05)), frame_rect, dark)

	func _clipped(what: Rect2, inside: Rect2, color: Color) -> void:
		var shown := what.intersection(inside)
		if shown.has_area():
			draw_rect(shown, color)
