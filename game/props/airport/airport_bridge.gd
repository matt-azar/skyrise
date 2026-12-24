class_name AirportBridge
extends Prop
## The jet bridge of gate D4. It is straight, and both ends look the same. Whoever
## passes its middle is turned round with it, unseen, so walking on brings them out
## of the door they went in by. Dropped things turn with it too.
##
## The origin is the middle of the floor. The real door is at +Z.

const LENGTH := 15.6
const WIDE := 2.3
const HEIGHT := 2.45

@export var gate := "d4"

var crossed := false
var door: AirportGateDoor

var _inside := false
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(&"airport_bridge")
	_build()
	_hum = loop("loop_airport_bridge", Vector3(0, 1.6, 0), -80.0, 40.0)
	_hum.unit_size = 12.0


## Everything is made in pairs, turned half round the middle.
func _build() -> void:
	var weld := Office80Weld.new()
	var tubes := Office80Weld.new()
	for half: int in 2:
		var turn := Transform3D(Basis(Vector3.UP, PI * half), Vector3.ZERO)
		for i: int in 6:
			var z := 0.62 + i * 1.24
			for side: float in [-1.0, 1.0]:
				weld.place(Blocks.box_mesh(Vector3(0.07, HEIGHT, 0.09), "#8d8a80 r0.7"), turn * Transform3D(Basis.IDENTITY, Vector3(side * (WIDE / 2.0 - 0.035), HEIGHT / 2.0, z)))
				for fold: int in 3: # Rubber bellows between the frames.
					weld.place(Blocks.rounded_mesh(Vector3(0.05, HEIGHT - 0.3, 0.07), 0.02, "#33363a r0.9"), turn * Transform3D(Basis.IDENTITY, Vector3(side * (WIDE / 2.0 - 0.02), HEIGHT / 2.0, z + 0.62 + (fold - 1) * 0.13)))
			weld.place(Blocks.box_mesh(Vector3(WIDE, 0.07, 0.09), "#8d8a80 r0.7"), turn * Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT - 0.035, z)))
			weld.place(Blocks.box_mesh(Vector3(WIDE, 0.006, 0.05), AirportKit.STEEL), turn * Transform3D(Basis.IDENTITY, Vector3(0, 0.003, z)))
		for side: float in [-1.0, 1.0]:
			weld.place(Blocks.box_mesh(Vector3(0.02, 0.12, LENGTH / 2.0), AirportKit.YELLOW), turn * Transform3D(Basis.IDENTITY, Vector3(side * (WIDE / 2.0 - 0.012), 0.98, LENGTH / 4.0)))
			var rail := PackedVector3Array([turn * Vector3(side * (WIDE / 2.0 - 0.12), 0.9, 0.0), turn * Vector3(side * (WIDE / 2.0 - 0.12), 0.9, LENGTH / 2.0 - 0.5)])
			weld.tube(rail, 0.02, AirportKit.STEEL)
		for i: int in 2:
			tubes.place(Blocks.box_mesh(Vector3(0.16, 0.03, 1.2), "airport_tube"), turn * Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT - 0.085, 1.86 + i * 3.72)))
	part(weld.done(), Vector3.ZERO).name = "Lining"
	part(tubes.done(), Vector3.ZERO).name = "Tubes"
	door = AirportGateDoor.new()
	door.name = "GateDoor"
	door.width = 1.05
	door.height = 2.1
	door.locked = true
	door.closes = true
	door.position = Vector3(0, 0, LENGTH / 2.0 + 0.1)
	add_child(door)
	# The other door is a picture of this one.
	var other := StaticBody3D.new()
	other.name = "OtherDoor"
	other.position = Vector3(0, 0, -LENGTH / 2.0 - 0.1)
	other.rotation.y = PI
	add_child(other)
	Blocks.add_mesh(other, "Leaf", AirportGateDoor.leaf(1.05, 2.1), Vector3.ZERO).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	Blocks.add_shape(other, "Shape", Vector3(1.05, 2.1, 0.05), Vector3(0, 1.05, 0))


func unlock() -> void:
	door.locked = false
	door.open()


func is_inside(at: Vector3) -> bool:
	return absf(at.x) < WIDE / 2.0 and absf(at.z) < LENGTH / 2.0 and at.y > -0.5 and at.y < 2.5


## After the player has moved, so the turn is over before anything is drawn.
func _physics_process(_delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var inside := is_inside(at)
	if inside:
		var deep := 1.0 - absf(at.z) / (LENGTH / 2.0)
		_hum.volume_db = lerpf(-26.0, -8.0, deep)
		player.rumble = 0.0016 * deep
		if not _hum.playing:
			_hum.play(randf() * 3.0)
		if at.z < 0.0:
			_turn_round(player)
	elif _inside:
		player.rumble = 0.0
		_hum.stop()
	if crossed and at.z > LENGTH / 2.0 + 0.75: # Clear of the door.
		crossed = false
		_come_out()
	_inside = inside


func _turn_round(player: Player) -> void:
	if door.is_open: # The two ends would differ.
		door.close(true)
	var middle := global_position
	var swap := func(point: Vector3) -> Vector3:
		return Vector3(2.0 * middle.x - point.x, point.y, 2.0 * middle.z - point.z)
	var half := Basis(Vector3.UP, PI)
	player.global_position = swap.call(player.global_position)
	player.set(&"_was", swap.call(player.get(&"_was")))
	player.set(&"_now", swap.call(player.get(&"_now")))
	player.velocity = half * player.velocity
	player.yaw = wrapf(player.yaw + PI, -PI, PI)
	player.call(&"_update_camera", 0.0)
	var hands := Hands.of(player)
	hands.set(&"_last", hands.global_basis)
	for thing: Node in get_tree().root.find_children("*", "RigidBody3D", true, false):
		var dropped := thing as Hands.Dropped
		if dropped != null and is_inside(to_local(dropped.global_position)):
			dropped.global_transform = Transform3D(half * dropped.global_basis, swap.call(dropped.global_position))
			dropped.linear_velocity = half * dropped.linear_velocity
	crossed = true


func _come_out() -> void:
	door.locked = true
	door.close()
	var airport := Airport.of(self)
	if airport != null:
		airport.arrive(airport.memory.get("boarding", {"to": "CONCOURSE D"}))
