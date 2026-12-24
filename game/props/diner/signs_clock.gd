class_name DinerSignsClock
extends Prop
## A wall clock that says 10:26, like every clock here. Its hand can be pushed on, and
## is back at 10:26 as soon as nobody looks. The origin is its middle, on the wall.

const HOUR := 10.0
const MINUTE := 26.0

@export var radius := 0.17
@export var rim := "#c3c8cb r0.28 m0.9"

var pushed := 0.0 ## Minutes past 10:26.

var _hour: Node3D
var _minute: Node3D
var _tween: Tween


func _ready() -> void:
	var made := BowlingAssembly.new()
	var r := radius
	made.lathe([Vector2(r * 1.1, 0), Vector2(r * 1.14, 0.012), Vector2(r * 1.12, 0.036), Vector2(r * 1.06, 0.046), Vector2(r * 0.99, 0.036), Vector2(r * 0.98, 0.022)], Vector3.ZERO, rim, Vector3(90, 0, 0), 36)
	made.cylinder(r * 1.08, 0.02, Vector3(0, 0, 0.01), "#17191d r0.6", Vector3(90, 0, 0), 36)
	part(made.build(), Vector3.ZERO)
	part(_face(), Vector3(0, 0, 0.022))
	_hour = _hand(0.5, 0.055, 0.026)
	_minute = _hand(0.76, 0.036, 0.03)
	cylinder(r * 0.05, 0.012, Vector3(0, 0, 0.03), "#c4202b r0.3").rotation.x = PI / 2.0
	_turn(0.0)
	handle("Push the hand on", Vector3(r * 2.0, r * 2.0, 0.05), Vector3(0, 0, 0.03), _push)


## A round piece of the painted sheet.
func _face() -> ArrayMesh:
	var at := DinerSignsBoard.place("clock")
	var paint := DinerSignsBoard.paint(false)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sheet := (paint.albedo_texture as Texture2D).get_size()
	for i: int in 40:
		for way: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * -i / 40.0), Vector2.from_angle(TAU * -(i + 1) / 40.0)]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv((at.get_center() + way * Vector2(1, -1) * at.size * 0.497) / sheet)
			tool.add_vertex(Vector3(way.x, way.y, 0) * radius)
	tool.set_material(paint)
	return tool.commit()


func _hand(long: float, wide: float, out: float) -> Node3D:
	var hand := pivot(Vector3(0, 0, out))
	part(Shapes.prism(PackedVector2Array([Vector2(-wide, -0.12) * radius, Vector2(wide, -0.12) * radius, Vector2(wide * 0.8, long * 0.6) * radius, Vector2(0, long) * radius, Vector2(-wide * 0.8, long * 0.6) * radius]), 0.002, Blocks.material("#17191d r0.4")), Vector3.ZERO, hand)
	return hand


func _turn(minutes: float) -> void:
	pushed = minutes
	_minute.rotation.z = -TAU * (MINUTE + minutes) / 60.0
	_hour.rotation.z = -TAU * (HOUR + (MINUTE + minutes) / 60.0) / 12.0


func _push(_player: Player) -> void:
	var waiting := pushed > 0.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_turn, pushed, pushed + 7.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pushed = maxf(pushed, 0.01)
	sound("diner_signs_ratchet", Vector3(0, 0, 0.05), -10.0)
	if not waiting:
		Diner.when_unseen(self, Vector3(0, 0, 0.05), func() -> void:
			if _tween != null:
				_tween.kill()
			_turn(0.0)
			sound("click", Vector3.ZERO, -22.0))
