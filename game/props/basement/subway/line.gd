class_name SubwayLine
## Where track 1 runs, measured in meters from its west end. The same path is in
## tools/floors/basement_subway_kit.py, which lays the track. Places are in the
## floor's own coordinates.

const BED := -4.1
const PLATFORM := -3.0
const NORTH_TRACK := 24.45
const SOUTH_TRACK := 27.95
const LIP := 1.43 ## From a track's middle to the platform beside it.
const START := -50.0
const CURVE := 70.0
const RADIUS := 90.0
const SHIFT := 21.0
const END := 290.0

const HOME := &"larkspur"
const GHOST := &"tallow"
const FAR := &"harbor"
const STOPS: Dictionary[StringName, float] = {HOME: 60.0, GHOST: 238.4, FAR: 325.4}
const NAMES: Dictionary[StringName, String] = {HOME: "Larkspur Place", GHOST: "Tallow Street", FAR: "Harbor End"}
## How far the middle of the car may go either way.
const LOW := 21.0
const HIGH := 331.0


static func bend() -> float:
	return acos(1.0 - SHIFT / (2.0 * RADIUS))


## A place on the rails at the height of the track bed.
static func point(s: float) -> Vector3:
	var turn := bend()
	var arc := RADIUS * turn
	var along := s - (CURVE - START)
	if along <= 0.0:
		return Vector3(START + s, BED, NORTH_TRACK)
	if along <= arc:
		var a := along / RADIUS
		return Vector3(CURVE + RADIUS * sin(a), BED, NORTH_TRACK + RADIUS * (1.0 - cos(a)))
	var beyond := CURVE + 2.0 * RADIUS * sin(turn)
	along -= arc
	if along <= arc:
		var a := (arc - along) / RADIUS
		return Vector3(beyond - RADIUS * sin(a), BED, NORTH_TRACK + SHIFT - RADIUS * (1.0 - cos(a)))
	return Vector3(beyond + along - arc, BED, NORTH_TRACK + SHIFT)


## A car on two trucks, five meters either side of its middle.
static func car(s: float) -> Transform3D:
	var back := point(s - 5.0)
	var front := point(s + 5.0)
	var way := (front - back).normalized()
	return Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)), (back + front) / 2.0)


static func is_bent(s: float) -> bool:
	return s > CURVE - START - 4.0 and s < CURVE - START + 2.0 * RADIUS * bend() + 4.0


## The stop whose platform is beside a car here, or &"".
static func stop_at(s: float, near := 9.0) -> StringName:
	for id: StringName in STOPS:
		if absf(STOPS[id] - s) < near:
			return id
	return &""


## How far along the track the nearest point to a place is.
static func nearest(at: Vector3) -> float:
	var best := 0.0
	var least := INF
	var s := 0.0
	while s < 345.0:
		var here := point(s)
		var away := Vector2(here.x - at.x, here.z - at.z).length_squared()
		if away < least:
			least = away
			best = s
		s += 2.0
	return best
