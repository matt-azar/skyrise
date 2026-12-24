class_name LullFrontClock
extends Prop
## A wall clock that says 1:47. It can be wound, and then it goes, until nobody is looking.
## The origin is the middle of the face, which looks toward +Z.

const STOPPED := 107.0 # Minutes.

@export var radius := 0.2
@export var case := "jazz_wood_loose"
@export var face := "#efe6cc r0.6"
@export var brand := "A. LULL & CO."

var minutes := STOPPED
var going := false

var _long: Node3D
var _short: Node3D
var _tick := 0.0


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	for ring: Array in [[1.16, 0.05, case, 0.025], [1.05, 0.056, LullFront.BRASS, 0.028], [1.0, 0.058, face, 0.0292]]:
		cylinder(radius * ring[0], ring[1], Vector3(0, 0, ring[3]), ring[2], still).rotation.x = PI / 2.0
	for i: int in 60:
		var long := radius * (0.09 if i % 5 == 0 else 0.045)
		var mark := box(Vector3(radius * (0.022 if i % 5 == 0 else 0.01), long, 0.001), Vector3.ZERO, LullFront.BLACK, still)
		mark.transform = Transform3D(Basis(Vector3.BACK, -TAU * i / 60.0), Vector3(0, 0, 0.0588)) * Transform3D(Basis.IDENTITY, Vector3(0, radius * 0.95 - long / 2.0, 0))
	LullFront.merge(still)
	var numbers: Array[Array] = [[brand, radius * 0.085, Vector3(0, radius * 0.34, 0.0592)]]
	for i: int in 12:
		var way := Vector2(sin(TAU * (i + 1) / 12.0), cos(TAU * (i + 1) / 12.0)) * radius * 0.74
		numbers.append([str(i + 1), radius * 0.2, Vector3(way.x, way.y, 0.0592)])
	part(LullFront.lettering(numbers, LullFront.BLACK, "deco"), Vector3.ZERO)
	_short = _hand(radius * 0.48, radius * 0.045, 0.062)
	_long = _hand(radius * 0.8, radius * 0.03, 0.065)
	cylinder(radius * 0.05, 0.01, Vector3(0, 0, 0.066), LullFront.BRASS).rotation.x = PI / 2.0
	handle("Wind the clock", Vector3(radius * 2.2, radius * 2.2, 0.08), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		sound("jazz_front_wind", Vector3.ZERO, -6.0)
		if not going:
			going = true
			set_process(true)
			Captions.say(self, "It goes. It won’t keep it up."))
	set_process(false)
	_show()


func _hand(long: float, wide: float, z: float) -> Node3D:
	var hand := pivot(Vector3(0, 0, z))
	part(Shapes.prism(PackedVector2Array([Vector2(-wide * 0.6, -long * 0.18), Vector2(wide * 0.6, -long * 0.18), Vector2(wide, long * 0.6), Vector2(0, long), Vector2(-wide, long * 0.6)]), 0.0015, Blocks.material(LullFront.BLACK)), Vector3.ZERO, hand)
	return hand


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 1.0:
		return
	_tick = 0.0
	minutes += 0.2
	sound("clock_tick", Vector3.ZERO, -16.0)
	_show()
	var club := Lull.of(self)
	if minutes > STOPPED + 0.7 and (club == null or not club.is_watched(global_position + global_basis.z * 0.1)):
		going = false
		minutes = STOPPED
		_show()
		set_process(false)


func _show() -> void:
	_long.rotation.z = -TAU * fmod(minutes, 60.0) / 60.0
	_short.rotation.z = -TAU * minutes / 720.0
