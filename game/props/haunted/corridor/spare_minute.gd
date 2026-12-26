class_name HauntedSpareMinute
extends Held
## A minute nobody used, in an hourglass. Turning it over spends it.

const SECONDS := 60.0

var _left := 0.0
var _low: MeshInstance3D
var _high: MeshInstance3D


## The hourglass by itself, for under the dome.
static func glass() -> Node3D:
	var made := Node3D.new()
	Blocks.add_mesh(made, "Foot", HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.006), Vector2(0.036, 0.012), Vector2(0, 0.012)]), Blocks.material("hotel_gold")), Vector3.ZERO)
	Blocks.add_mesh(made, "Top", HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.042, 0.006), Vector2(0.04, 0.012), Vector2(0, 0.012)]), Blocks.material("hotel_gold")), Vector3(0, 0.133, 0))
	Blocks.add_mesh(made, "Glass", HauntedShapes.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.03, 0.012), Vector2(0.028, 0.035), Vector2(0.004, 0.06), Vector2(0.028, 0.085), Vector2(0.03, 0.108), Vector2(0.02, 0.121)]), Blocks.material("#dce8ea r0.05 a0.25")), Vector3(0, 0.012, 0))
	for i: int in 3:
		Blocks.add_mesh(made, "Post", Blocks.cylinder_mesh(Vector3(0.005, 0.122, 0.005), "haunted_brass"), Vector3(sin(TAU * i / 3.0) * 0.034, 0.072, cos(TAU * i / 3.0) * 0.034))
	var sand := HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.027, 0), Vector2(0.024, 0.014), Vector2(0, 0.026)]), Blocks.material("#f0e6c8 r0.9 g0.5"))
	Blocks.add_mesh(made, "Low", sand, Vector3(0, 0.0145, 0))
	Blocks.add_mesh(made, "High", sand, Vector3(0, 0.13, 0)).scale.y = -0.01
	return made


func _init() -> void:
	super(&"spare_minute", "Spare minute", Vector3(0.09, 0.15, 0.09))
	verb = "Turn it over"
	pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.4, 0)), Vector3(0.2, -0.26, -0.46))
	var made := glass()
	add_child(made)
	_low = made.get_node(^"Low") as MeshInstance3D
	_high = made.get_node(^"High") as MeshInstance3D
	on_use = _spend


func _ready() -> void:
	set_process(false) # Here, because Godot turns it on just before.


func _spend(_player: Player) -> void:
	if _left > 0.0:
		Captions.say(self, "%d seconds are left." % ceili(_left))
		return
	_left = SECONDS
	set_process(true)
	Sounds.play(self, "clock_tick", Vector3.ZERO, -6.0, 0.6)
	Captions.say(self, "The sand is running upward.")


## The sand runs up.
func _process(delta: float) -> void:
	_left -= delta
	var gone := clampf(1.0 - _left / SECONDS, 0.0, 1.0)
	_low.scale.y = maxf(1.0 - gone, 0.01)
	_high.scale.y = -maxf(gone, 0.01)
	if _left <= 0.0:
		set_process(false)
		_low.scale.y = 1.0
		_high.scale.y = -0.01
		Captions.say(self, "The minute is over.")
