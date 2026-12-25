class_name P83Plan
## The track of level 83, as tools/finale/land/p83.py laid it out. Angles are in degrees, counterclockwise from
## the east as seen from above, which is the way the lap runs.

const PATH := "res://data/finale/p83_plan.json"

static var _plan: Dictionary = {}


static func of(id: String) -> Variant:
	if _plan.is_empty():
		_plan = Building.read_json(PATH)
	return _plan[id]


static func number(id: String) -> float:
	return of(id)


## A value that is given for every degree.
static func at(id: String, angle: float) -> float:
	var list := of(id) as Array
	var x := fposmod(angle, 360.0)
	var i := int(x)
	return lerpf(list[i], list[i + 1], x - i)


static func angle_of(place: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(-place.z, place.x)), 360.0)


static func place(angle: float, out: float, up := 0.0) -> Vector3:
	var a := deg_to_rad(angle)
	return Vector3(cos(a) * out, at("height", angle) + up, -sin(a) * out)


## Standing there and facing along the lap, with -Z ahead, as a camera does.
static func ahead(angle: float) -> float:
	return deg_to_rad(angle)


## Where the sun or moon stands at a part of the lap.
static func way(which: String, share: float) -> Vector3:
	var lists := of(which) as Array
	var times := lists[0] as Array
	var i := 0
	while i < times.size() - 2 and share > float(times[i + 1]):
		i += 1
	var k := clampf((share - float(times[i])) / (float(times[i + 1]) - float(times[i])), 0.0, 1.0)
	var around := deg_to_rad(lerpf(lists[1][i], lists[1][i + 1], k))
	var up := deg_to_rad(lerpf(lists[2][i], lists[2][i + 1], k))
	return Vector3(cos(around) * cos(up), sin(up), -sin(around) * cos(up))
