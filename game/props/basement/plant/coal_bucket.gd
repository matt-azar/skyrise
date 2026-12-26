class_name PlantCoalBucket
extends Prop
## The coal bucket: it hangs from a rail round the coal bunker, from under the coal
## chute to the hopper of the coal feed, and is driven from the cage behind it. The
## player's body waits at this stand while the view rides in the cage.
##
## It swings. Taken too fast round a bend, or stopped too hard, it spills.

const HEIGHT := 3.75 # Of the rail over the catwalk.
const BEND := 2.2 # Radius.
## The rail's corners on the floor's plan.
const CORNERS: Array[Vector2] = [Vector2(-37.4, -12.8), Vector2(-42.3, -12.8), Vector2(-42.3, -25.4), Vector2(-35.0, -25.4), Vector2(-35.0, -6.35)]
const STEP := 0.1 # Meters between points of the rail.
const BEHIND := 1.95 # From the bucket back to the cage.
const START := 2.6 # Where the bucket is under the chute, along the rail.
const SHORT := 1.05 # Left between the bucket and the end of the rail, at the hopper.
const TRUNNION := -1.5 # Under the rail.
const TOP_SPEED := 5.2
const TONS := 2.0
const FILLING := 0.42 # Of a bucket, each second.
const SWUNG := 0.8 # Radians the spout swings out.
const FORE := 0.33 # How far it may swing before coal goes over the edge.
const ASIDE := 0.4
const GOOD := 1.9 # Tons that count as a full bucket.

## Where the bucket is, in meters along the rail.
var along := START
var speed := 0.0
var load_now := 0.0
var total := 0.0
var best := 0.0
var last_tons := 0.0
var last_seconds := 0.0

var _points := PackedVector2Array()
var _ways := PackedVector2Array()
var _bends := PackedFloat32Array() # 1 / radius, with its side.
var _end := 0.0
var _station: PropStation
var _hall: Node3D
var _car: Node3D
var _swing: Node3D
var _tub: Node3D
var _cage: Node3D
var _coal: Node3D
var _handle: Node3D
var _spout: Node3D
var _tilt := Vector2.ZERO # Fore and aft, and to the side.
var _tilting := Vector2.ZERO
var _tipping := false
var _filling := false
var _clock := -1.0
var _blend := 0.0
var _from := Transform3D.IDENTITY
var _rail_noise: AudioStreamPlayer3D
var _coal_noise: AudioStreamPlayer3D
var _chute_fall: CPUParticles3D
var _pour: CPUParticles3D
var _spill: CPUParticles3D
var _board: Array[Label3D] = []
var _basement: Basement


func _ready() -> void:
	remember()
	_basement = Basement.of(self)
	_lay_rail()
	_hall = pivot(Vector3.ZERO)
	_hall.name = "Hall"
	_hall.top_level = true
	_hall.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, global_position.y, 0))
	_build_rail()
	_build_chute()
	_build_hopper()
	_build_bucket()
	_build_cage()
	_build_stand()
	_station = station("Drive the coal bucket", "", Vector3(0.6, 0.6, 0.5), Vector3(0, 1.1, 0.05), Vector3(0, 1.7, 0.8), Vector3(0, 1.6, -3))
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_station.pressed.connect(_on_pressed)
	_place()
	_show_board()


func capture() -> Variant:
	return {"along": along, "load": load_now, "total": total, "best": best, "last_tons": last_tons, "last_seconds": last_seconds}


func restore(state: Variant) -> void:
	along = clampf(float(state.get("along", along)), START, _end)
	load_now = float(state.get("load", 0.0))
	total = float(state.get("total", 0.0))
	best = float(state.get("best", 0.0))
	last_tons = float(state.get("last_tons", 0.0))
	last_seconds = float(state.get("last_seconds", 0.0))
	_place()
	_show_board()


func at_chute() -> bool:
	return along < START + 0.3


func at_hopper() -> bool:
	return along > _end - 0.45


## Works out the rail's points, with a round bend at each corner.
func _lay_rail() -> void:
	var at := CORNERS[0]
	for i: int in CORNERS.size() - 1:
		var way := (CORNERS[i + 1] - CORNERS[i]).normalized()
		var last := i == CORNERS.size() - 2
		var stop := CORNERS[i + 1] if last else CORNERS[i + 1] - way * BEND
		var count := roundi(at.distance_to(stop) / STEP)
		for k: int in count:
			_points.append(at.lerp(stop, float(k) / count))
			_ways.append(way)
			_bends.append(0.0)
		if last:
			_points.append(stop)
			_ways.append(way)
			_bends.append(0.0)
			break
		var next := (CORNERS[i + 2] - CORNERS[i + 1]).normalized()
		var side := signf(way.cross(next))
		var middle := stop + next * BEND
		var turns := roundi(BEND * PI / 2.0 / STEP)
		for k: int in turns:
			var a := side * PI / 2.0 * k / turns
			_points.append(middle + (stop - middle).rotated(a))
			_ways.append(way.rotated(a))
			_bends.append(side / BEND)
		at = stop + (way + next) * BEND
	_end = (_points.size() - 1) * STEP - SHORT


## Position and heading at a distance along the rail.
func _spot(far: float) -> Transform3D:
	var f := clampf(far / STEP, 0.0, _points.size() - 1.001)
	var i := int(f)
	var at := _points[i].lerp(_points[i + 1], f - i)
	var way := _ways[i].lerp(_ways[i + 1], f - i)
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), Vector3(at.x, HEIGHT, at.y))


func _build_rail() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#2a3032 r0.45 m0.4"))
	var beam: Array[Vector2] = [Vector2(-0.08, 0), Vector2(0.08, 0), Vector2(0.08, 0.03), Vector2(0.015, 0.045), Vector2(0.015, 0.2), Vector2(0.08, 0.215), Vector2(0.08, 0.245), Vector2(-0.08, 0.245), Vector2(-0.08, 0.215), Vector2(-0.015, 0.2), Vector2(-0.015, 0.045), Vector2(-0.08, 0.03)]
	var i := 0
	while i < _points.size() - 1:
		var next := i + 1
		if _bends[i] == 0.0: # One long piece for a straight.
			while next < _points.size() - 1 and _bends[next] == 0.0:
				next += 1
		else:
			next = mini(i + 2, _points.size() - 1)
		for k: int in beam.size():
			var a := beam[k]
			var b := beam[(k + 1) % beam.size()]
			var corners: Array[Vector3] = [_beside(i, a), _beside(i, b), _beside(next, a), _beside(next, b)]
			for corner: int in [0, 1, 2, 2, 1, 3]:
				tool.add_vertex(corners[corner])
		i = next
	tool.generate_normals()
	part(tool.commit(), Vector3.ZERO, _hall)
	var made := BowlingAssembly.new()
	var iron := "#2a3032 r0.5"
	for far: float in [0.5, 4.2, 8.2, 12.5, 16.5, 20.5, 24.5, 28.5, 32.0, 36.0, 40.0, (_points.size() - 1) * STEP - 0.3]:
		var at := _spot(far).origin
		made.cylinder(0.02, 1.51, at + Vector3(0, 1.0, 0), iron, Vector3.ZERO, 8)
		made.box(Vector3(0.2, 0.03, 0.2), at + Vector3(0, 1.735, 0), iron)
		made.box(Vector3(0.12, 0.08, 0.12), at + Vector3(0, 0.28, 0), PlantKit.BLACK)
	for far: float in [0.05, (_points.size() - 1) * STEP - 0.05]: # Buffers.
		made.box(Vector3(0.24, 0.34, 0.24), _spot(far).origin + Vector3(0, 0.1, 0), "#8a2d1c r0.5")
	part(made.build(), Vector3.ZERO, _hall)


func _beside(i: int, off: Vector2) -> Vector3:
	var way := _ways[i]
	return Vector3(_points[i].x - way.y * off.x, HEIGHT + off.y, _points[i].y + way.x * off.x)


## A spout on the end of the old chute. It hangs down out of the way and swings out
## over the bucket to fill it.
func _build_chute() -> void:
	var at := Vector3(_spot(START).origin.x, 3.74, -11.88)
	var iron := "#3a4142 r0.55 m0.3"
	var still := BowlingAssembly.new()
	still.box(Vector3(0.86, 0.5, 0.04), at + Vector3(0, 0.14, 0.07), PlantKit.BLACK)
	still.prism(PackedVector2Array([Vector2(-0.06, -0.12), Vector2(0.17, -0.08), Vector2(0.17, 0.08), Vector2(-0.06, 0.36)]), 0.74, at, iron, Vector3(0, 90, 0))
	for x: float in [-0.4, 0.4]:
		still.box(Vector3(0.05, 0.2, 0.2), at + Vector3(x, 0, -0.04), PlantKit.BLACK)
		still.cylinder(0.05, 0.07, at + Vector3(x, 0, -0.06), PlantKit.STEEL, Vector3(0, 0, 90), 14)
		for y: float in [0.0, 0.14, 0.28]:
			still.cylinder(0.014, 0.02, at + Vector3(x, y, 0.045), PlantKit.STEEL, Vector3(90, 0, 0), 6)
	part(still.build(), Vector3.ZERO, _hall)
	_spout = pivot(at + Vector3(0, 0, -0.06), _hall)
	var made := BowlingAssembly.new()
	made.box(Vector3(0.68, 1.0, 0.02), Vector3(0, -0.5, 0.07), iron)
	made.box(Vector3(0.68, 0.86, 0.02), Vector3(0, -0.4, -0.08), iron)
	for x: float in [-0.35, 0.35]:
		made.box(Vector3(0.02, 1.0, 0.17), Vector3(x, -0.5, -0.005), iron)
		for y: int in 6:
			made.cylinder(0.012, 0.016, Vector3(signf(x) * 0.31, -0.12 - y * 0.14, -0.092), PlantKit.STEEL, Vector3(90, 0, 0), 6)
	for y: float in [-0.3, -0.62]:
		made.box(Vector3(0.75, 0.05, 0.2), Vector3(0, y, -0.005), PlantKit.BLACK)
	made.box(Vector3(0.66, 0.01, 0.13), Vector3(0, -0.86, -0.005), "#08080a r1")
	made.tube([Vector3(-0.3, -0.9, -0.09), Vector3(-0.3, -0.9, -0.15), Vector3(0.3, -0.9, -0.15), Vector3(0.3, -0.9, -0.09)], 0.012, "#a87a1e r0.45")
	part(made.build(), Vector3.ZERO, _spout)
	_chute_fall = _falling(_hall, at + Vector3(0, -0.74, -0.68), 90, 0.26, 0.42)
	_chute_fall.initial_velocity_min = 1.0
	_chute_fall.initial_velocity_max = 1.8
	_chute_fall.direction = Vector3(0, -1, -0.45)
	_coal_noise = loop("loop_plant_coal", at + Vector3(0, -0.7, -0.6), -2.0, 30.0, _hall)


func _build_hopper() -> void:
	var made := BowlingAssembly.new()
	var x := CORNERS[4].x
	var z := -6.72
	# Four sloping sides round a square mouth, down to the pipe through the wall.
	made.add(PlantKit.square([Vector2(0.184, 0), Vector2(0.608, 0.95), Vector2(0.608, 1.2), Vector2(0.573, 1.2), Vector2(0.573, 0.96), Vector2(0.163, 0.02)]), Vector3(x, 0.42, z), PlantKit.GREEN)
	made.box(Vector3(0.36, 0.06, 0.36), Vector3(x, 0.5, z), "#08080a r1")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.06, 0.07, 1.3), Vector3(x + side * 0.61, 1.6, z), PlantKit.BLACK)
		made.box(Vector3(1.28, 0.07, 0.06), Vector3(x, 1.6, z + side * 0.61), PlantKit.BLACK)
		made.box(Vector3(0.08, 1.7, 0.08), Vector3(x + side * 0.68, 0.76, -6.06), PlantKit.BLACK)
		made.box(Vector3(0.06, 0.06, 1.2), Vector3(x + side * 0.68, 1.3, z + 0.1), PlantKit.BLACK)
	made.box(Vector3(0.6, 0.46, 0.95), Vector3(x, 0.28, z + 0.24), "#3a4142 r0.5 m0.35")
	made.box(Vector3(0.8, 0.66, 0.06), Vector3(x, 0.3, -6.04), "#3a4142 r0.5 m0.35")
	made.text("BOILERS", 0.13, Vector3(x, 1.32, z - 0.615), "#e2c98c r0.5", "deco", Vector3(0, 180, 0))
	part(made.build(), Vector3.ZERO, _hall)
	Blocks.add_shape(_hall_body(), "Hopper", Vector3(1.3, 1.7, 1.3), Vector3(x, 0.8, z))


func _hall_body() -> StaticBody3D:
	var body := StaticBody3D.new()
	_hall.add_child(body)
	return body


func _build_bucket() -> void:
	_car = pivot(Vector3.ZERO, _hall)
	_trolley(_car)
	_swing = pivot(Vector3.ZERO, _car)
	var yoke := BowlingAssembly.new()
	yoke.cylinder(0.028, 0.7, Vector3(0, -0.42, 0), PlantKit.STEEL)
	yoke.box(Vector3(1.32, 0.12, 0.12), Vector3(0, -0.8, 0), "#a87a1e r0.45")
	yoke.box(Vector3(0.2, 0.2, 0.18), Vector3(0, -0.76, 0), "#a87a1e r0.45")
	for x: float in [-0.63, 0.63]:
		yoke.box(Vector3(0.05, 0.84, 0.1), Vector3(x, -1.2, 0), "#a87a1e r0.45")
		yoke.cylinder(0.07, 0.09, Vector3(x, TRUNNION, 0), PlantKit.STEEL, Vector3(0, 0, 90), 16)
	part(yoke.build(), Vector3.ZERO, _swing)
	_tub = pivot(Vector3(0, TRUNNION, 0), _swing)
	var made := BowlingAssembly.new()
	var paint := "#4a5452 r0.5 m0.3"
	var dark := "#26292a r0.7"
	var side := PackedVector2Array([Vector2(-0.52, 0.32), Vector2(-0.42, -0.4), Vector2(0.24, -0.46), Vector2(0.68, 0.32)])
	for x: float in [-0.53, 0.53]: # The outline runs along the rail.
		made.prism(side, 0.03, Vector3(x, 0, 0), paint, Vector3(0, -90, 0))
	made.box(Vector3(1.06, 0.03, 0.68), Vector3(0, -0.43, -0.09), paint, Vector3(5.2, 0, 0))
	made.box(Vector3(1.06, 0.74, 0.03), Vector3(0, -0.04, -0.47), paint, Vector3(-7.9, 0, 0))
	made.box(Vector3(1.06, 0.91, 0.03), Vector3(0, -0.07, 0.46), paint, Vector3(29.4, 0, 0))
	for x: float in [-0.55, 0.55]:
		made.box(Vector3(0.05, 0.06, 1.24), Vector3(x, 0.31, 0.08), dark)
		made.box(Vector3(0.02, 0.7, 0.06), Vector3(x, -0.05, 0.0), dark)
		for i: int in 7:
			made.cylinder(0.014, 0.02, Vector3(x * 1.012, 0.24, -0.42 + i * 0.16), PlantKit.STEEL, Vector3(0, 0, 90), 6)
	made.box(Vector3(1.14, 0.06, 0.05), Vector3(0, 0.31, -0.53), dark)
	for x: float in [-0.3, 0.3]: # Ribs on the back, which the driver sees.
		made.box(Vector3(0.05, 0.68, 0.04), Vector3(x, -0.03, -0.5), dark, Vector3(-7.9, 0, 0))
		for i: int in 5:
			made.cylinder(0.012, 0.016, Vector3(x, -0.28 + i * 0.12, -0.49 - i * 0.0167), PlantKit.STEEL, Vector3(82, 0, 0), 6)
	made.box(Vector3(1.14, 0.06, 0.05), Vector3(0, 0.31, 0.69), dark)
	made.text("2 TONS", 0.15, Vector3(0.556, 0.08, 0.06), "#d9cfa8 r0.6", "deco", Vector3(0, 90, 0))
	made.text("2 TONS", 0.15, Vector3(-0.556, 0.08, 0.06), "#d9cfa8 r0.6", "deco", Vector3(0, -90, 0))
	part(made.build(), Vector3.ZERO, _tub)
	_coal = pivot(Vector3.ZERO, _tub)
	var heap := BowlingAssembly.new()
	heap.ball(Vector3(1.1, 0.34, 1.12), Vector3(0, -0.02, 0.05), "plant_coal", Vector3.ZERO, 14)
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i: int in 90:
		var spot := Vector2(dice.randf_range(-0.42, 0.42), dice.randf_range(-0.4, 0.46))
		var high := 0.15 * sqrt(maxf(0.0, 1.0 - spot.length_squared() * 2.6))
		heap.box(Vector3(0.1, 0.08, 0.09) * dice.randf_range(0.5, 1.2), Vector3(spot.x, high - 0.02, spot.y + 0.05), "#101012 r0.3", Vector3(dice.randf() * 180, dice.randf() * 180, 0))
	part(heap.build(), Vector3.ZERO, _coal)
	_pour = _falling(_car, Vector3(0, TRUNNION - 0.35, 0.55), 110, 0.42, 0.75)
	_pour.direction = Vector3(0, -1, 0.35)
	_spill = _falling(_car, Vector3(0, TRUNNION + 0.3, 0), 40, 0.5, 1.2)


func _trolley(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	for x: float in [-0.13, 0.13]:
		made.box(Vector3(0.03, 0.24, 0.46), Vector3(x, 0.0, 0), "#a87a1e r0.45")
		for z: float in [-0.14, 0.14]:
			made.cylinder(0.055, 0.04, Vector3(x * 0.55, 0.085, z), PlantKit.STEEL, Vector3(0, 0, 90), 14)
	made.box(Vector3(0.28, 0.05, 0.2), Vector3(0, -0.12, 0), "#a87a1e r0.45")
	part(made.build(), Vector3.ZERO, on)


## The driver's cage, on a trolley of its own.
func _build_cage() -> void:
	_cage = pivot(Vector3.ZERO, _hall)
	_trolley(_cage)
	var made := BowlingAssembly.new()
	var yellow := "#a87a1e r0.45"
	made.cylinder(0.09, 0.3, Vector3(0.0, -0.06, -0.42), PlantKit.GREEN, Vector3(90, 0, 0), 18)
	made.box(Vector3(0.09, 0.34, 0.09), Vector3(0, -0.28, 0), yellow)
	made.box(Vector3(0.96, 0.06, 1.0), Vector3(0, -0.44, -0.05), "#3d4a45 r0.5")
	made.box(Vector3(0.96, 0.05, 1.0), Vector3(0, -2.2, -0.05), "#3a3f40 r0.6")
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.52, 0.42]:
			made.box(Vector3(0.05, 1.8, 0.05), Vector3(x, -1.32, z), yellow)
		for y: float in [-1.25, -1.72]:
			made.box(Vector3(0.03, 0.04, 0.94), Vector3(x, y, -0.05), yellow)
	for y: float in [-1.25, -1.72]:
		made.box(Vector3(0.9, 0.04, 0.03), Vector3(0, y, 0.42), yellow)
	made.box(Vector3(0.9, 0.7, 0.02), Vector3(0, -1.85, 0.42), "#3d4a45 r0.5")
	made.rounded(Vector3(0.5, 0.05, 0.34), 0.02, Vector3(0, -1.72, -0.34), "#5b3a22 r0.6")
	made.cylinder(0.03, 0.45, Vector3(0, -1.96, -0.34), PlantKit.BLACK)
	# The controller, with a handle that shows how it is set.
	made.rounded(Vector3(0.24, 0.34, 0.16), 0.03, Vector3(0.26, -1.32, 0.32), PlantKit.GREEN)
	made.cylinder(0.1, 0.03, Vector3(0.26, -1.135, 0.32), PlantKit.BRASS, Vector3.ZERO, 20)
	part(made.build(), Vector3.ZERO, _cage)
	_handle = pivot(Vector3(0.26, -1.11, 0.32), _cage)
	var crank := BowlingAssembly.new()
	crank.box(Vector3(0.03, 0.016, 0.16), Vector3(0, 0, -0.06), PlantKit.BRASS)
	crank.cylinder(0.016, 0.07, Vector3(0, 0.04, -0.13), PlantKit.BLACK, Vector3.ZERO, 12)
	part(crank.build(), Vector3.ZERO, _handle)
	_rail_noise = loop("loop_plant_rail", Vector3(0, 0, 0.6), -4.0, 45.0, _cage)


## The stand by the railing, with a slate for the runs.
func _build_stand() -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(0.5, 0.06, 0.34), Vector3(0, 0.03, 0), PlantKit.BLACK)
	made.rounded(Vector3(0.4, 0.96, 0.26), 0.04, Vector3(0, 0.52, 0), PlantKit.GREEN)
	made.cylinder(0.14, 0.03, Vector3(0, 1.01, 0), PlantKit.BRASS, Vector3.ZERO, 22)
	made.box(Vector3(0.03, 0.016, 0.2), Vector3(0, 1.04, 0.07), PlantKit.BRASS)
	made.cylinder(0.018, 0.09, Vector3(0, 1.08, 0.16), PlantKit.BLACK, Vector3.ZERO, 12)
	made.rounded(Vector3(0.3, 0.16, 0.012), 0.004, Vector3(0, 0.76, 0.133), PlantKit.BRASS)
	made.text("COAL BUCKET", 0.036, Vector3(0, 0.785, 0.1405), "#1a1814 r0.6", "deco")
	made.text("2 TONS", 0.028, Vector3(0, 0.73, 0.1405), "#1a1814 r0.6", "sign")
	for x: float in [-0.32, 0.32]:
		made.box(Vector3(0.04, 1.84, 0.04), Vector3(x, 0.92, -0.17), PlantKit.BLACK)
	made.box(Vector3(0.74, 0.5, 0.03), Vector3(0, 1.58, -0.14), "#5b3a22 r0.6")
	made.box(Vector3(0.68, 0.44, 0.01), Vector3(0, 1.58, -0.122), "#23282a r0.85")
	part(made.build(), Vector3.ZERO)
	var chalk := Color("d9d8cf")
	for i: int in 3:
		var y := 1.7 - i * 0.12
		var name_of := words(["Last", "Best", "Total"][i], 0.062, Vector3(-0.31, y, -0.115), chalk, "hand")
		name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var value := words("", 0.062, Vector3(0.31, y, -0.115), chalk, "hand")
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_board.append(value)


## Loose coal in the air.
func _falling(on: Node3D, at: Vector3, count: int, wide: float, seconds: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var lump := BoxMesh.new()
	lump.size = Vector3(0.09, 0.07, 0.08)
	lump.material = Blocks.material("#1b1b1e r0.35")
	made.mesh = lump
	made.position = at
	made.emitting = false
	made.amount = count
	made.lifetime = seconds
	made.local_coords = false
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.emission_box_extents = Vector3(wide, 0.05, 0.12)
	made.direction = Vector3.DOWN
	made.spread = 12.0
	made.initial_velocity_min = 0.4
	made.initial_velocity_max = 1.2
	made.gravity = Vector3(0, -9.8, 0)
	made.angle_max = 180.0
	made.angular_velocity_min = -300.0
	made.angular_velocity_max = 300.0
	made.scale_amount_min = 0.5
	made.scale_amount_max = 1.5
	on.add_child(made)
	return made


func _on_began() -> void:
	_blend = 0.0
	_from = _station.view.global_transform
	_hint()


func _on_finished() -> void:
	_close_gate()


func _hint() -> void:
	if at_chute() and load_now < 0.95:
		_station.say_hint("[Space]  Hold to fill the bucket      [W]  Drive      [Esc]  Step back")
	elif at_hopper() and load_now > 0.0:
		_station.say_hint("[Space]  Tip the bucket      [S]  Go back      [Esc]  Step back")
	else:
		_station.say_hint("[W]  Drive      [S]  Brake and go back      [Space]  Tip the bucket      [Esc]  Step back")


func _on_pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or not _station.is_held():
		return
	if not at_chute():
		tip()
	elif load_now >= 1.0:
		_station.say_hint("The bucket is full.      [W]  Drive      [Esc]  Step back")


## Tips whatever is in the bucket out over its front edge.
func tip() -> void:
	if _tipping or load_now <= 0.02:
		return
	_tipping = true
	var there := at_hopper()
	var tons := load_now * TONS
	sound_at("plant_chain", _car.global_position, -4.0)
	var turning := create_tween()
	turning.tween_property(_tub, "rotation:x", 1.6, 0.9).set_trans(Tween.TRANS_SINE)
	turning.tween_interval(1.1)
	turning.tween_property(_tub, "rotation:x", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.45, false).timeout
	_pour.lifetime = 0.34 if there else 0.9 # Into the hopper, or down to the heap.
	_pour.emitting = true
	sound_at("plant_coal_fall", _car.global_position + Vector3(0, -2, 0), 3.0)
	var emptying := create_tween()
	emptying.tween_method(func(value: float) -> void:
		load_now = value
		_show_coal(), load_now, 0.0, 0.9)
	await emptying.finished
	_pour.emitting = false
	if there:
		_deliver(tons)
	elif _station.in_use():
		_station.say_hint("The coal is back on the heap. Tip it into the hopper at the end of the rail.")
	_clock = -1.0
	await turning.finished
	_tipping = false


func _deliver(tons: float) -> void:
	total += tons
	last_tons = tons
	last_seconds = maxf(_clock, 0.0)
	var record := tons >= GOOD and last_seconds > 0.0 and (best == 0.0 or last_seconds < best)
	if record:
		best = last_seconds
	var feed := PlantStoker.of(self)
	if feed != null:
		feed.add(tons)
	fact("plant_coal_delivered")
	_show_board()
	if not _station.in_use():
		return
	var text := "%.1f tons in %d seconds." % [tons, roundi(last_seconds)] if last_seconds > 0.0 else "%.1f tons." % tons
	if record:
		text += " That is the best run with a full bucket."
	elif tons < GOOD and last_seconds > 0.0:
		text += " The rest was spilled on the way."
	_station.say_hint(text + "      [S]  Go back")


func sound_at(id: String, at: Vector3, volume_db: float) -> void:
	sound(id, to_local(at), volume_db, randf_range(0.94, 1.06))


func _show_board() -> void:
	var run := ", %d s" % roundi(last_seconds) if last_seconds > 0.0 else ""
	_board[0].text = "%.1f tons%s" % [last_tons, run] if last_tons > 0.0 else ""
	_board[1].text = "%d s, full" % roundi(best) if best > 0.0 else ""
	_board[2].text = "%.1f tons" % total


func _process(delta: float) -> void:
	var driven := _station.in_use()
	if not driven and is_zero_approx(speed) and _tilt.length() + _tilting.length() < 0.002 and not _tipping and is_zero_approx(_spout.rotation.x):
		if _rail_noise.playing:
			_rail_noise.stop()
		return
	_drive(delta, driven)
	_fill(delta, driven)
	_sway(delta)
	_place()
	_listen()
	if driven:
		_look(delta)


func _drive(delta: float, driven: bool) -> void:
	var push := -_station.stick().y if driven else 0.0
	if absf(push) < 0.2 or _filling or _tipping:
		push = 0.0
	if push != 0.0 and not _basement.power():
		_station.say_hint("The bucket needs the power on.")
		push = 0.0
	_handle.rotation.y = lerpf(_handle.rotation.y, -push * 1.2, 1.0 - exp(-10.0 * delta))
	var before := speed
	if push == 0.0:
		speed = move_toward(speed, 0.0, delta * (0.5 if driven and not _tipping else 1.8))
	elif push * speed < 0.0:
		speed = move_toward(speed, 0.0, delta * 2.6)
	else:
		speed = move_toward(speed, push * (TOP_SPEED if push > 0.0 else 3.6), delta * 1.7)
	along += speed * delta
	if along < START or along > _end:
		if absf(speed) > 0.35: # Into the buffer.
			sound_at("plant_clang", _car.global_position, lerpf(-14.0, 0.0, minf(absf(speed) / 4.0, 1.0)))
			_tilting.x += speed * 0.9
		along = clampf(along, START, _end)
		speed = 0.0
		if driven:
			_hint()
	else:
		_tilting.x -= (speed - before) * 0.62
	if _clock >= 0.0:
		_clock += delta


func _fill(delta: float, driven: bool) -> void:
	var now := driven and _station.is_held() and at_chute() and absf(speed) < 0.1 and not _tipping and load_now < 1.0
	if now and not _filling:
		_filling = true
		sound_at("plant_vise", _spout.global_position, -8.0)
	elif not now and _filling:
		_close_gate()
		_clock = 0.0
		_hint()
	_spout.rotation.x = move_toward(_spout.rotation.x, SWUNG if _filling else 0.0, delta * 2.2)
	if _filling and _spout.rotation.x > SWUNG - 0.05:
		if not _chute_fall.emitting:
			_chute_fall.emitting = true
			_coal_noise.play(randf() * 3.0)
		load_now = minf(load_now + FILLING * delta, 1.0)
		_tilting.x += randf_range(-0.25, 0.25) * delta * 8.0
		_show_coal()


func _close_gate() -> void:
	if not _filling:
		return
	_filling = false
	_chute_fall.emitting = false
	_coal_noise.stop()
	sound_at("plant_vise", _spout.global_position, -6.0)


## The bucket is a pendulum. What drives and turns it makes it swing, and what
## swings too far goes over the edge.
func _sway(delta: float) -> void:
	var bend := _bends[clampi(int(along / STEP), 0, _bends.size() - 1)]
	_tilting.y += speed * speed * bend / 1.6 * delta
	_tilting -= _tilt * 6.1 * delta
	_tilting *= exp(-1.5 * delta)
	_tilt = (_tilt + _tilting * delta).limit_length(0.75)
	var over := maxf(absf(_tilt.x) - FORE, 0.0) + maxf(absf(_tilt.y) - ASIDE, 0.0)
	# The fuller it is, the sooner it spills.
	var lost := over * 1.8 * delta if load_now > 0.3 and not _tipping else 0.0
	_spill.emitting = lost > 0.0
	if lost > 0.0:
		load_now = maxf(load_now - lost, 0.0)
		_spill.position = Vector3(signf(_tilt.y) * 0.7 if absf(_tilt.y) > ASIDE else 0.0, TRUNNION + 0.25, 0.0 if absf(_tilt.y) > ASIDE else signf(_tilt.x) * 0.7)
		if Engine.get_process_frames() % 12 == 0:
			sound_at("plant_shovel", _car.global_position + Vector3(0, -3, 0), -8.0)


func _place() -> void:
	_car.transform = _spot(along)
	_cage.transform = _spot(along - BEHIND)
	_swing.rotation = Vector3(-_tilt.x, 0, _tilt.y)
	_cage.rotation.z = _tilt.y * 0.25
	_show_coal()


func _show_coal() -> void:
	_coal.visible = load_now > 0.02
	_coal.position.y = lerpf(-0.42, 0.24, load_now)
	_coal.scale = Vector3(lerpf(0.8, 0.93, load_now), 1, lerpf(0.5, 1.0, load_now))


func _listen() -> void:
	var moving := absf(speed) > 0.05
	if moving != _rail_noise.playing:
		_rail_noise.playing = moving
	_rail_noise.pitch_scale = 0.5 + absf(speed) * 0.13
	_rail_noise.volume_db = lerpf(-22.0, -3.0, clampf(absf(speed) / 4.0, 0.0, 1.0))


## From the driver's cage, looking over the bucket.
func _look(delta: float) -> void:
	_blend = minf(_blend + delta / 1.3, 1.0)
	var eye := _cage.global_transform * Vector3(0, -0.62, 0.16)
	var ahead := _hall.global_transform * _spot(along + 1.6).origin + Vector3.DOWN * 1.65
	if at_hopper():
		ahead += Vector3.DOWN * 0.5
	var seat := Transform3D(Basis.looking_at(ahead - eye), eye)
	seat.basis = seat.basis * Basis(Vector3.BACK, _tilt.y * 0.12)
	_station.aim(_from.interpolate_with(seat, smoothstep(0.0, 1.0, _blend)))
