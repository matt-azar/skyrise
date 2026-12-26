class_name GymHallHoop
extends Held
## A gymnast's hoop in the hand. F sends it round the waist until it drops.

const RADIUS := 0.42

var spins := 0

var _ring: Node3D
var _left := 0.0
var _turned := 0.0


static func ring(paint: String) -> MeshInstance3D:
	var path := PackedVector3Array()
	for i: int in 49:
		path.append(Vector3(cos(TAU * i / 48.0), sin(TAU * i / 48.0), 0) * RADIUS)
	var node := MeshInstance3D.new()
	node.mesh = Shapes.tube(path, 0.0115, Blocks.material(paint), 8)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


func _init(paint: String, which: int) -> void:
	super(StringName("hoop:%d" % which), "Hoop", Vector3(0.84, 0.05, 0.84))
	verb = "Spin it"
	_ring = Node3D.new()
	add_child(_ring)
	var hoop := ring(paint)
	hoop.rotation.x = PI / 2.0
	hoop.position.y = 0.02
	_ring.add_child(hoop)
	on_use = _spin
	_rest()


func _ready() -> void:
	set_process(false) # Here, because Godot turns it on just before.


func _rest() -> void:
	pose = Transform3D(Basis.from_euler(Vector3(1.2, 0.5, 0.2)), Vector3(0.45, -0.42, -0.6))
	_ring.position = Vector3.ZERO


func _spin(_player: Player) -> void:
	# Each push in time keeps it up longer.
	if _left <= 0.0:
		spins = 0
		_turned = 0.0
	_left = 4.0
	pose = Transform3D(Basis.IDENTITY, Vector3(0, -0.52, -0.12))
	transform = pose
	Sounds.play(self, "gym_hall_whoosh", Vector3.ZERO, -14.0, 1.2)
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		set_process(false)
		_rest()
		transform = pose
		Sounds.play(self, "gym_hall_hoop_drop", Vector3(0, -1, 0), -8.0)
		if spins >= 3:
			var player := get_tree().get_first_node_in_group(&"player") as Player
			player.hint_changed.emit("%d times round" % spins)
		return
	_turned += delta * lerpf(5.0, 8.5, clampf(_left / 2.0, 0.0, 1.0))
	if floori(_turned / TAU) > spins:
		spins = floori(_turned / TAU)
		Sounds.play(self, "gym_hall_whoosh", Vector3.ZERO, -24.0, 1.4)
	var drop := clampf(1.0 - _left / 1.2, 0.0, 1.0)
	_ring.position = Vector3(cos(_turned) * 0.24, -0.35 * drop * drop, sin(_turned) * 0.24)
	_ring.rotation = Vector3(sin(_turned) * (0.1 + 0.25 * drop), 0, -cos(_turned) * (0.1 + 0.25 * drop))
