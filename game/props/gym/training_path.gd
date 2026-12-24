class_name GymTrackPath
## The running track as a line: `along` counts meters from the start line the way
## people run, and `out` meters from the inner edge. The corners are quarter
## circles around the rail's corners, banked toward the windows.

const INNER := Vector2(18.2, 13.2) # The rail, from the middle of the building.
const WIDE := 1.65 # To the wall.
const LANE := 0.82 # The line between the two lanes.
const MEASURED := 1.0 # `out` where the lap is measured.
const CORNER := PI / 2.0 * MEASURED
const HALF := INNER.x
const SIDE := INNER.y * 2.0
const LAP := 4.0 * INNER.x + 4.0 * INNER.y + TAU * MEASURED # 131.9 m
const BANK_FROM := 0.55
const BANK := 0.26

## Where each corner begins, and its middle: south east, north east, north west, south west.
const STARTS: Array[float] = [HALF, HALF + CORNER + SIDE, 3.0 * HALF + 2.0 * CORNER + SIDE, 3.0 * HALF + 3.0 * CORNER + 2.0 * SIDE]
const CORNERS: Array[Vector2] = [Vector2(18.2, 13.2), Vector2(18.2, -13.2), Vector2(-18.2, -13.2), Vector2(-18.2, 13.2)]


## The place on the ground, x and z on the plan and the height of the banking.
static func at(along: float, out: float) -> Vector3:
	along = fposmod(along, LAP)
	var spot: Vector2
	if along < STARTS[0]:
		spot = Vector2(along, INNER.y + out)
	else:
		for i: int in range(3, -1, -1):
			if along < STARTS[i]:
				continue
			var past := along - STARTS[i]
			var before := Vector2(0, 1).rotated(-i * PI / 2.0) # From the rail to the wall, before the corner.
			if past < CORNER:
				spot = CORNERS[i] + before.rotated(-past / MEASURED) * out
			else:
				spot = CORNERS[i] + before.rotated(-PI / 2.0) * out + before.rotated(-PI) * (past - CORNER)
			break
	return Vector3(spot.x, bank(spot), spot.y)


## Which way people run there.
static func heading(along: float) -> Vector3:
	var ahead := at(along + 0.05, 0.8) - at(along - 0.05, 0.8)
	ahead.y = 0.0
	return ahead.normalized()


## How far round the lap a place on the plan is.
static func along_of(spot: Vector2) -> float:
	for i: int in 4:
		var from := spot - CORNERS[i]
		var before := Vector2(0, 1).rotated(-i * PI / 2.0)
		var after := before.rotated(-PI / 2.0)
		if from.dot(before) >= 0.0 and from.dot(after) >= 0.0:
			return STARTS[i] + atan2(from.dot(after), from.dot(before)) * MEASURED
	if spot.y >= INNER.y:
		return fposmod(spot.x, LAP)
	if spot.x >= INNER.x:
		return STARTS[0] + CORNER + INNER.y - spot.y
	if spot.y <= -INNER.y:
		return STARTS[1] + CORNER + INNER.x - spot.x
	return STARTS[2] + CORNER + INNER.y + spot.y


## True if a place on the plan is on the rubber, give or take a step.
static func holds(spot: Vector2, slack := 0.0) -> bool:
	return absf(spot.x) >= INNER.x - slack or absf(spot.y) >= INNER.y - slack


## How high the banking is at a place on the plan.
static func bank(spot: Vector2) -> float:
	var from := spot.abs() - INNER
	if from.x <= 0.0 or from.y <= 0.0:
		return 0.0
	var away := from.length()
	return BANK * maxf(away - BANK_FROM, 0.0) * 2.0 * from.x * from.y / (away * away)
