class_name PlantLineShaft
extends Prop
## One motor turns this shaft, and belts bring it down to every machine in the
## workshop. It stops with the power.

const RADIUS := 0.2
## Where each belt goes: the machine's pulley, from this prop, and its size.
const BELTS: Array[Array] = [[Vector3(-4.7, -1.93, 1.65), 0.17], [Vector3(1.0, -0.89, 1.35), 0.15], [Vector3(4.6, -1.97, 1.65), 0.12]]

var speed := 1.0

var _shaft: Node3D
var _seams: Array[MeshInstance3D] = []
var _slap: AudioStreamPlayer3D
var _basement: Basement
var _time := 0.0


static func turning(node: Node) -> float:
	var shaft := FloorManager.containing(node).floor_root.get_node_or_null(^"Generated/Props/LineShaft") as PlantLineShaft
	return shaft.speed if shaft != null else 0.0


func _ready() -> void:
	_basement = Basement.of(self)
	speed = 1.0 if _basement.power() else 0.0
	_shaft = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	made.cylinder(0.035, 14.0, Vector3.ZERO, PlantKit.STEEL, Vector3(0, 0, 90))
	var still := BowlingAssembly.new()
	for belt: Array in BELTS:
		var to: Vector3 = belt[0]
		var wide: float = belt[1]
		made.cylinder(RADIUS, 0.16, Vector3(to.x, 0, 0), "#5b3a22 r0.5", Vector3(0, 0, 90))
		for i: int in 3:
			made.box(Vector3(0.165, 0.03, 0.34), Vector3(to.x, 0, 0), "#3a2414 r0.6", Vector3(i * 60, 0, 0))
		var out := Vector3(0, to.z, -to.y).normalized() # Square to the belt, across its run.
		for side: float in [-1.0, 1.0]:
			var a := Vector3(to.x, 0, 0) + out * side * RADIUS
			var b := to + out * side * wide
			var way := b - a
			still.box(Vector3(0.09, 0.006, way.length()), (a + b) / 2.0, "#4b2f1c r0.75", Vector3(rad_to_deg(-atan2(way.y, way.z)), 0, 0))
		_seams.append(box(Vector3(0.096, 0.012, 0.05), Vector3.ZERO, "#c9b58a r0.8"))
	made.cylinder(0.3, 0.18, Vector3(-6.7, 0, 0), PlantKit.GREEN, Vector3(0, 0, 90))
	made.box(Vector3(0.184, 0.05, 0.4), Vector3(-6.7, 0, 0), PlantKit.BRASS)
	still.rounded(Vector3(0.7, 0.5, 0.5), 0.05, Vector3(-6.75, 0.32, 0.55), PlantKit.GREEN)
	part(made.build(), Vector3.ZERO, _shaft)
	part(still.build(), Vector3.ZERO)
	_slap = loop("loop_plant_shaft", Vector3.ZERO, -11.0, 18.0)
	PlantSqueak.add(self, Vector3(2, -0.24, 0.12), func() -> bool: return speed > 0.1, 1.1)


func _process(delta: float) -> void:
	speed = move_toward(speed, 1.0 if _basement.power() else 0.0, delta * 0.22)
	if not PlantKit.is_near(self, 22.0):
		if _slap.playing:
			_slap.stop()
		return
	if (speed > 0.02) != _slap.playing:
		_slap.playing = speed > 0.02
	_slap.pitch_scale = maxf(speed, 0.1)
	_time += delta * speed
	_shaft.rotation.x = _time * 9.0
	for i: int in BELTS.size():
		var to: Vector3 = BELTS[i][0]
		var out := Vector3(0, to.z, -to.y).normalized()
		var along := fposmod(_time * 1.8 / Vector2(to.y, to.z).length() + i * 0.3, 2.0)
		var side := 1.0 if along < 1.0 else -1.0
		var part_way := along if along < 1.0 else 2.0 - along
		_seams[i].position = (Vector3(to.x, 0, 0) + out * side * RADIUS).lerp(to + out * side * float(BELTS[i][1]), part_way)
		_seams[i].rotation.x = -atan2(to.y, to.z)
