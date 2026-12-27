class_name ElevatorLook
extends Prop
## What the elevator's doors, frames and cab are dressed in: steel, dark bronze and
## brass lines. Every method adds one thing to the node, in the elevator's own
## coordinates: the doorway faces +Z and its middle stands at the origin.

const WIDE := 1.2 ## The doorway, as in data/building.json.
const TALL := 2.2
const HEAD := 0.135 ## Height of the frame over the doorway, which holds the sign.
const FRONT := 1.48 ## Where the frame's face is.
const INSIDE := 0.95 ## Where the cab's front wall is.
const ROOF := 2.6

const BRASS := "#cfa65c r0.34 m0.5"
const GLINT := "#e2bd74 r0.28 m0.5"
const BRONZE := "#3a2c20 r0.36 m0.7"
const DARK := "#0c0a09 r0.9"
const GLOW := "#fff1d6 r0.5 g1.5"


## Goes around the landing, over the edge of the wall. The outside is the same steel as
## the shafts beside it on some floors.
func frame() -> void:
	var high := TALL + HEAD
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.12, high, 0.1), 0.012, Vector3(side * (WIDE / 2.0 + 0.06), high / 2.0, FRONT - 0.05), "steel")
	rounded(Vector3(WIDE + 0.02, HEAD, 0.098), 0.01, Vector3(0, TALL + HEAD / 2.0, FRONT - 0.05), "steel")
	var made := ArtMesh.new()
	for side: float in [-1.0, 1.0]:
		made.block(Vector3(side * 0.6075, TALL / 2.0, FRONT), Vector3(0.007, TALL, 0.006), GLINT)
		made.block(Vector3(side * 0.7055, high / 2.0 - 0.008, FRONT), Vector3(0.004, high - 0.016, 0.005), BRASS)
		# The doorway's own sides, from the frame to the doors. No light gets past them.
		made.block(Vector3(side * 0.594, TALL / 2.0, 1.284), Vector3(0.018, TALL, 0.222), BRONZE, Basis.IDENTITY, true)
		made.block(Vector3(side * 0.5855, TALL / 2.0, 1.215), Vector3(0.005, TALL, 0.008), BRASS)
		made.block(Vector3(side * 0.5855, TALL / 2.0, 1.345), Vector3(0.005, TALL, 0.008), BRASS)
	made.block(Vector3(0, TALL - 0.006, 1.284), Vector3(WIDE, 0.018, 0.222), BRONZE, Basis.IDENTITY, true)
	made.block(Vector3(0, TALL + 0.0075, FRONT), Vector3(WIDE + 0.022, 0.007, 0.006), GLINT)
	made.block(Vector3(0, high - 0.012, FRONT), Vector3(WIDE + 0.215, 0.004, 0.005), BRASS)
	_trim(made)


## A plate over the seam between the elevator and the floor. It lies 4 mm over both,
## because two surfaces at one height flicker.
func sill(from: float) -> void:
	var to := 1.402
	var made := ArtMesh.new()
	made.block(Vector3(0, -0.018, (from + to) / 2.0), Vector3(WIDE - 0.026, 0.044, to - from), "#8d8a84 r0.36 m0.6")
	for z: float in [1.04, 1.14]: # The doors run in these.
		if z > from:
			made.block(Vector3(0, 0.0045, z), Vector3(WIDE - 0.026, 0.001, 0.014), DARK)
	for i: int in 5:
		made.block(Vector3(0, 0.0048, 1.2 + i * 0.03), Vector3(WIDE - 0.06, 0.0016, 0.004), "#5e5b56 r0.5 m0.6")
	made.block(Vector3(0, 0.0046, to - 0.012), Vector3(WIDE - 0.026, 0.0012, 0.016), BRASS)
	_trim(made)


## Closes the shaft behind a floor's wall, where the doors slide, so that nobody sees
## past their edges. `back` also closes it behind them.
func shaft(from: float, back: bool) -> void:
	var made := ArtMesh.new()
	var middle := (from + 1.2) / 2.0
	var deep := 1.2 - from
	for side: float in [-1.0, 1.0]:
		made.block(Vector3(side * 1.29, 1.32, middle), Vector3(0.02, 2.86, deep), DARK, Basis.IDENTITY, true)
	made.block(Vector3(0, 2.74, middle), Vector3(2.6, 0.02, deep), DARK, Basis.IDENTITY, true)
	made.block(Vector3(0, -0.1, middle), Vector3(2.6, 0.02, deep), DARK, Basis.IDENTITY, true)
	if back:
		made.block(Vector3(0, 1.32, from), Vector3(2.6, 2.86, 0.02), DARK, Basis.IDENTITY, true)
	_trim(made)


## Brass lines on a pair of doors, or on one of them: -1 is the left half and 1 the right.
## `at` is the middle of the doorway on the doors' face, and `deep` how thick the lines are.
func lines(halves: Array[float], at: Vector3, deep := 0.005, turn := 0.0) -> void:
	var made := ArtMesh.new()
	for half: float in halves:
		for i: int in 5: # Pointed arches inside each other.
			var x := 0.052 + i * 0.05
			var wide := 0.011 if i == 4 else 0.0075
			var foot := 0.2 if i % 2 == 0 else 0.34
			var spring := 1.36 + i * 0.03
			var paint := GLINT if i % 2 == 0 else BRASS
			made.block(Vector3(half * x, (foot + spring) / 2.0, 0), Vector3(wide, spring - foot, deep), paint)
			var top := Vector3(half * 0.004, spring + x * 1.7, 0)
			_line(made, Vector3(half * x, spring, 0), top, wide, deep, paint)
		for i: int in 4: # Rays over them.
			var angle := deg_to_rad(82.0 - i * 17.0)
			var from := Vector3(half * cos(angle), sin(angle), 0) * 0.19 + Vector3(0, 1.79, 0)
			var to := Vector3(half * cos(angle), sin(angle), 0) * (0.34 if i % 2 == 0 else 0.28) + Vector3(0, 1.79, 0)
			_line(made, from, to, 0.0075, deep, GLINT if i % 2 == 0 else BRASS)
		made.block(Vector3(half * 0.3, 0.11, 0), Vector3(0.56, 0.009, deep), BRASS)
		made.block(Vector3(half * 0.3, 0.132, 0), Vector3(0.56, 0.005, deep), BRASS)
		made.block(Vector3(half * 0.3, 2.155, 0), Vector3(0.56, 0.008, deep), BRASS)
	var mesh := _trim(made)
	mesh.position = at
	mesh.rotation.y = turn


## The inside of the cab, over its plain walls.
func cab() -> void:
	var made := ArtMesh.new()
	# Around the top and the bottom of the walls, and up the corners.
	for wall: Array in [[Vector3(0, 0, -0.985), 0.0, 2.2], [Vector3(-1.085, 0, -0.02), PI / 2.0, 1.94], [Vector3(1.085, 0, -0.02), -PI / 2.0, 1.94], [Vector3(0, 0, INSIDE), PI, 2.2]]:
		var turn := Basis(Vector3.UP, wall[1])
		var at: Vector3 = wall[0]
		var long: float = wall[2]
		for band: Array in [[2.525, 0.15, 0.03, BRONZE], [2.565, 0.05, 0.055, BRONZE], [2.452, 0.007, 0.038, GLINT], [2.536, 0.005, 0.062, BRASS]]:
			made.block(at + turn * Vector3(0, band[0], float(band[2]) / 2.0), Vector3(long, band[1], band[2]), band[3], turn)
		if is_zero_approx(absf(turn.z.z) - 1.0) and at.z > 0.0: # The doorway is in this one.
			for side: float in [-1.0, 1.0]:
				_skirting(made, at + Vector3(side * 0.856, 0, 0), turn, 0.478)
		else:
			_skirting(made, at, turn, long)
	for x: float in [-1.075, 1.075]:
		made.block(Vector3(x, 1.27, -0.97), Vector3(0.07, 2.36, 0.07), BRONZE)
		made.block(Vector3(x - signf(x) * 0.0355, 1.27, -0.9345), Vector3(0.006, 2.36, 0.006), GLINT)
		made.block(Vector3(signf(x) * 1.09, 1.27, 0.927), Vector3(0.014, 2.36, 0.046), BRONZE) # Thin, beside the buttons.
	# Between the upper and lower wood.
	for side: float in [-1.0, 1.0]:
		made.block(Vector3(side * 1.082, 1.03, -0.03), Vector3(0.012, 0.014, 1.86), BRASS)
	made.block(Vector3(0, 1.03, -0.982), Vector3(2.1, 0.014, 0.012), BRASS)
	# Around the doorway.
	for side: float in [-1.0, 1.0]:
		made.block(Vector3(side * 0.612, TALL / 2.0, INSIDE), Vector3(0.012, TALL, 0.012), GLINT, Basis(Vector3.UP, PI))
	made.block(Vector3(0, TALL + 0.006, INSIDE), Vector3(1.236, 0.012, 0.012), GLINT, Basis(Vector3.UP, PI))
	_floor(made)
	_ceiling(made)
	_trim(made)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 1.02, 0.95, -0.86), Vector3(side * 1.02, 0.95, 0.76)], 0.017, "hotel_gold")
		for z: float in [-0.86, 0.76]:
			ball(0.021, Vector3(side * 1.02, 0.95, z), "hotel_gold")
		for z: float in [-0.68, -0.05, 0.58]:
			tube([Vector3(side * 1.02, 0.945, z), Vector3(side * 1.082, 0.93, z)], 0.008, "hotel_gold")


func _skirting(made: ArtMesh, at: Vector3, turn: Basis, long: float) -> void:
	made.block(at + turn * Vector3(0, 0.055, 0.0125), Vector3(long, 0.11, 0.025), BRONZE, turn)
	made.block(at + turn * Vector3(0, 0.113, 0.014), Vector3(long, 0.006, 0.028), GLINT, turn)


## Brass let into the stone: two lines around the edge and a star in the middle.
func _floor(made: ArtMesh) -> void:
	for edge: Array in [[Vector2(0.92, 0.78), 0.012, GLINT], [Vector2(0.885, 0.745), 0.005, BRASS]]:
		var half: Vector2 = edge[0]
		for side: float in [-1.0, 1.0]:
			made.block(Vector3(side * half.x, 0.0007, -0.05), Vector3(edge[1], 0.0014, half.y * 2.0 + float(edge[1])), edge[2])
			made.block(Vector3(0, 0.0007, -0.05 + side * half.y), Vector3(half.x * 2.0 - float(edge[1]), 0.0014, edge[1]), edge[2])
	for i: int in 16:
		var way := Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0))
		var long := 0.42 if i % 4 == 0 else (0.33 if i % 2 == 0 else 0.24)
		_ray(made, Vector3(0, 0.0016 - (i % 2) * 0.0004, -0.05), way, 0.09, long, 0.026 if i % 2 == 0 else 0.016, GLINT if i % 2 == 0 else BRASS)
	for i: int in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		for ring: Array in [[0.066, 0.074], [0.45, 0.46]]:
			_flat(made, [_round(a, ring[1]), _round(b, ring[1]), _round(b, ring[0]), _round(a, ring[0])], 0.0014, BRASS)


## A thin diamond that points away from the middle.
func _ray(made: ArtMesh, middle: Vector3, way: Vector3, from: float, to: float, wide: float, paint: String) -> void:
	var across := Vector3(way.z, 0, -way.x) * wide / 2.0
	var waist := middle + way * lerpf(from, to, 0.22)
	var corners: Array[Vector3] = [middle + way * from, waist + across, middle + way * to, waist - across]
	made.quad(corners, paint)


func _round(angle: float, radius: float) -> Vector2:
	return Vector2(sin(angle), cos(angle)) * radius


func _flat(made: ArtMesh, points: Array[Vector2], y: float, paint: String) -> void:
	var corners: Array[Vector3] = []
	for point: Vector2 in points:
		corners.append(Vector3(point.x, y, point.y - 0.05))
	corners.reverse()
	made.quad(corners, paint)


## A glass light in brass bars, hung below the glow that comes from behind its edge.
func _ceiling(made: ArtMesh) -> void:
	var under := ROOF - 0.1
	var middle := Vector3(0, 0, -0.03)
	made.block(middle + Vector3(0, under + 0.012, 0), Vector3(1.86, 0.03, 1.61), BRONZE)
	for edge: Array in [[Vector2(0.9, 0.775), 0.016, GLINT], [Vector2(0.62, 0.5), 0.022, GLINT]]:
		var half: Vector2 = edge[0]
		for side: float in [-1.0, 1.0]:
			made.block(middle + Vector3(side * half.x, under - 0.007, 0), Vector3(edge[1], 0.014, half.y * 2.0 + float(edge[1])), edge[2])
			made.block(middle + Vector3(0, under - 0.007, side * half.y), Vector3(half.x * 2.0 - float(edge[1]), 0.014, edge[1]), edge[2])
	box(Vector3(1.22, 0.004, 0.98), middle + Vector3(0, under - 0.003, 0), GLOW)
	# Bars that spread from one side of the glass to the other, like the sun in the relief.
	var foot := middle + Vector3(0, under - 0.0075, 0.49)
	for i: int in 13:
		var angle := PI * (i + 0.0) / 12.0
		var way := Vector3(cos(angle), 0, -sin(angle))
		var reach := minf(0.61 / maxf(absf(way.x), 0.001), 0.98 / maxf(-way.z, 0.001))
		if i == 0 or i == 12:
			continue
		var from := foot + way * 0.2
		var to := foot + way * reach
		made.block((from + to) / 2.0, Vector3(from.distance_to(to), 0.008, 0.007), BRASS, Basis(Vector3.UP, angle))
	for ring: float in [0.2, 0.5]:
		for i: int in 16:
			var a := PI * i / 16.0
			var b := PI * (i + 1) / 16.0
			var from := foot + Vector3(cos(a), 0, -sin(a)) * ring
			var to := foot + Vector3(cos(b), 0, -sin(b)) * ring
			made.block((from + to) / 2.0, Vector3(from.distance_to(to) + 0.003, 0.009, 0.008), BRASS, Basis(Vector3.UP, (a + b) / 2.0 + PI / 2.0))
	for x: float in [-0.76, 0.76]:
		for z: float in [-0.6, 0.0, 0.54]:
			part(Blocks.cylinder_mesh(Vector3(0.1, 0.008, 0.1), "hotel_gold"), Vector3(x, under - 0.006, z))
			part(Blocks.cylinder_mesh(Vector3(0.078, 0.01, 0.078), GLOW), Vector3(x, under - 0.0075, z))


func _line(made: ArtMesh, from: Vector3, to: Vector3, wide: float, deep: float, paint: String) -> void:
	var along := to - from
	made.block((from + to) / 2.0, Vector3(along.length(), wide, deep), paint, Basis(Vector3.BACK, atan2(along.y, along.x)))


func _trim(made: ArtMesh) -> MeshInstance3D:
	var node := part(made.finish(ArtMesh.material("pins", 0.25)), Vector3.ZERO)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
