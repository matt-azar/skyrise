class_name AirportGateDoor
extends Door
## A grey steel door with a small round window. A gate's door is locked from the
## concourse until a boarding pass has been read, and never from the other side.

@export var locked := false
## Shuts behind the player.
@export var closes := false

var _wait := 0.0


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position.x = -width / 2.0
	add_child(_hinge)
	Blocks.add_mesh(_hinge, "Leaf", leaf(width, height), Vector3(width / 2.0, 0, 0))
	Blocks.add_shape(_hinge, "LeafShape", Vector3(width - 0.01, height - 0.015, THICKNESS), Vector3(width / 2.0, height / 2.0, 0))
	Blocks.light_from_probes(self)
	_handle = Interactable.new()
	_hinge.add_child(_handle)
	Blocks.add_shape(_handle, "Shape", Vector3(width - 0.01, height - 0.015, THICKNESS + 0.03), Vector3(width / 2.0, height / 2.0, 0))
	_handle.used.connect(_on_used)
	_show()


## The door's leaf standing at its hinge line, also used for one that never opens.
static func leaf(wide: float, tall: float) -> ArrayMesh:
	var weld := Office80Weld.new()
	weld.box(Vector3(wide - 0.01, tall - 0.015, THICKNESS), Vector3(0, tall / 2.0, 0), "#8b9294 r0.5 m0.2")
	for side: float in [-1.0, 1.0]:
		weld.cylinder(0.17, 0.008, Vector3(0, 1.55, side * (THICKNESS / 2.0 + 0.002)), AirportKit.STEEL, Vector3(90, 0, 0))
		weld.cylinder(0.14, 0.011, Vector3(0, 1.55, side * (THICKNESS / 2.0 + 0.002)), "#20303a r0.1 g0.35", Vector3(90, 0, 0))
		weld.box(Vector3(wide - 0.2, 0.09, 0.012), Vector3(0, 1.0, side * (THICKNESS / 2.0 + 0.02)), AirportKit.STEEL, Vector3.ZERO, 0.005)
		weld.box(Vector3(wide - 0.1, 0.24, 0.004), Vector3(0, 0.16, side * (THICKNESS / 2.0 + 0.001)), AirportKit.STEEL)
		weld.box(Vector3(wide - 0.01, 0.07, 0.003), Vector3(0, 1.28, side * (THICKNESS / 2.0 + 0.001)), AirportKit.YELLOW)
	return weld.done()


func _on_used(player: Player) -> void:
	if not is_open and locked and to_local(player.global_position).z > 0.0:
		Sounds.play(self, "airport_locked", Vector3(0, 1, 0), -8.0)
		Captions.say(self, "The door is locked. It opens when a boarding pass is scanned at the desk.")
		return
	super(player)


## Opens and shuts always toward -Z, into the bridge.
func open(_from: Variant = null, instant := false) -> void:
	_wait = 3.5 if not instant else 60.0
	_swing(true, OPEN_ANGLE, instant)


func _swing(opening: bool, angle: float, instant: bool) -> void:
	super(opening, angle, instant)
	set_process(opening and closes)


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if not closes or not is_open or player == null:
		return
	var away := to_local(player.global_position)
	_wait -= delta
	if _wait <= 0.0 and Vector2(away.x, away.z).length() > 1.7:
		close()
