extends "res://game/props/mall/video/shop.gd"
## A stereo viewer on a stand. Turning the disc changes the picture, and moving
## the eyes slides near things past far ones.

const SLIDES: Array[Array] = [
	["island", "noon", "", "1. The beach, before the towels."], ["canal", "dusk", "", "2. A street. Watch your step."], ["desert", "sand", "cactus", "3. A resident."],
	["castle", "dusk", "", "4. The hotel. Room with a draft."], ["ice", "ice", "", "5. The lights came out for this."], ["moon", "night", "rocket", "6. Extra leg room."],
	["corridor", "sepia", "chair", "7. No caption was printed for this one."],
]

var slide := 0

var _station: PropStation
var _sheet: SubViewport
var _picture: MeshInstance3D
var _lever: Node3D
var _look := Vector2.ZERO
var _to := Vector2.ZERO
var _time := 0.0
var _change := 0.0


func _ready() -> void:
	# Two round eyes, a slot for the disc and a lever.
	boxes([[Vector3(0.17, 0.1, 0.08), Vector3(0, 1.16, 0), "#a02838 r0.35"], [Vector3(0.12, 0.03, 0.06), Vector3(0, 1.22, -0.005), "#7a1c2a r0.35"],
			[Vector3(0.13, 0.06, 0.03), Vector3(0, 1.16, -0.05), "#e8dcc4 r0.5"]])
	for side: float in [-1.0, 1.0]:
		cylinder(0.031, 0.05, Vector3(side * 0.042, 1.165, 0.055), "#17161c r0.4").rotation.x = PI / 2.0
		cylinder(0.022, 0.004, Vector3(side * 0.042, 1.165, 0.081), "#6a8aa0 r0.05 m0.6").rotation.x = PI / 2.0
	var disc := cylinder(0.052, 0.003, Vector3(0, 1.225, -0.005), "#f4ecd8 r0.6")
	disc.rotation.x = PI / 2.0
	weld()
	_lever = pivot(Vector3(0.09, 1.2, 0))
	box(Vector3(0.012, 0.06, 0.012), Vector3(0.008, -0.02, 0), "#17161c r0.4", _lever)
	_station = station("Look inside", "[A] [D]  Next picture      [Mouse]  Look around it", Vector3(0.34, 0.34, 0.14), Vector3(0, 1.15, 0.06), Vector3(0, 1.165, 0.1), Vector3(0, 1.165, 0))
	_station.field_of_view = 62.0
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(800, 600)
	_sheet.disable_3d = true
	_sheet.msaa_2d = Viewport.MSAA_4X
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var page := Node2D.new()
	page.name = "Page"
	page.draw.connect(func() -> void: _paint(page))
	_sheet.add_child(page)
	add_child(_sheet)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_texture = _sheet.get_texture()
	glow.no_depth_test = true
	glow.render_priority = 10
	var quad := QuadMesh.new()
	quad.size = Vector2(0.36, 0.27) # Hung in front of the eyes, wider than they see.
	quad.material = glow
	_picture = part(quad, Vector3(0, 1.165, 0.0))
	_picture.hide()
	_station.began.connect(func() -> void:
		await wait(0.36)
		if _station.in_use():
			_picture.show()
			_draw_now())
	_station.finished.connect(func() -> void: _picture.hide())
	_station.pressed.connect(_pressed)


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_to = (_to + (event as InputEventMouseMotion).screen_relative * 0.012).clamp(Vector2.ONE * -3.0, Vector2.ONE * 3.0)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
		_turn(1)
	elif event.is_action_pressed(&"left"):
		_turn(-1)


func _turn(step: int) -> void:
	slide = posmod(slide + step, SLIDES.size())
	_change = 0.22
	sound("mall_v_slide", Vector3(0, 1.2, 0), -4.0)
	var tween := create_tween()
	tween.tween_property(_lever, "rotation:x", 0.7, 0.08)
	tween.tween_property(_lever, "rotation:x", 0.0, 0.15)


func _process(delta: float) -> void:
	if not _picture.visible:
		return
	_time += delta
	_change = maxf(_change - delta, 0.0)
	_look = _look.lerp(_to, 1.0 - exp(-7.0 * delta))
	_draw_now()


func _draw_now() -> void:
	(_sheet.get_node(^"Page") as Node2D).queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _paint(on: Node2D) -> void:
	var a := Rect2(0, 0, 800, 600)
	on.draw_rect(a, Color.BLACK)
	if _change > 0.0:
		return
	var one: Array = SLIDES[slide]
	var p := Art.look(one[1])
	var inner := Rect2(130, 90, 540, 400)
	var last := slide == SLIDES.size() - 1
	Art.scene(on, one[0], Rect2(inner.position - Vector2(30, 24) - _look * 5.0, inner.size + Vector2(60, 48)), p, 0.6 if last else _time, _look * 1.4)
	if last: # The chair is a little nearer each time it is looked at.
		var near := minf(60.0 + _time * 1.2, 120.0)
		Art.star(on, "chair", inner.get_center() + Vector2(0, 60 + near * 0.3) + _look * 9.0, near, Art.look("sepia"))
	elif not String(one[2]).is_empty():
		Art.star(on, one[2], inner.get_center() + Vector2(90, 90) + _look * 16.0, 74, p, _time * 0.4)
	# The card's window stands nearest of all.
	var hole := Rect2(inner.position + _look * 20.0, inner.size).grow(-44)
	on.draw_rect(Rect2(0, 0, 800, hole.position.y), Color.BLACK)
	on.draw_rect(Rect2(0, hole.end.y, 800, 600), Color.BLACK)
	on.draw_rect(Rect2(0, 0, hole.position.x, 600), Color.BLACK)
	on.draw_rect(Rect2(hole.end.x, 0, 800, 600), Color.BLACK)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var tip := hole.position + hole.size * corner
		var way := Vector2(1 - corner.x * 2, 1 - corner.y * 2)
		var bite := PackedVector2Array([tip - way * 2.0])
		for i: int in 9:
			var turn := PI / 2.0 * i / 8.0
			bite.append(tip + way * 40.0 * Vector2(1.0 - sin(turn), 1.0 - cos(turn)))
		on.draw_colored_polygon(bite, Color.BLACK)
	Art.write(on, one[3], "serif", 26, Vector2(400, 545), Color("b8ae98"))
