extends Prop
## A pot of ivy whose vines creep along a path over the floor and up the walls,
## a little farther on every visit. It never moves while anyone looks.

## Where it creeps: points counted from the prop's origin, as [x, y, z] or
## Vector3. It lies on the floor until the path turns up a wall.
@export var path: Array = [[0.45, 0, 0.25], [1.5, 0, 0.3], [2.6, 0, -0.1], [2.7, 0, -1.0], [2.7, 1.2, -1.0], [3.4, 2.2, -1.0], [4.2, 2.5, -1.0]]
@export var stages := 12
## The farthest it goes, in meters.
@export var longest := 8.0

const RIM := 0.29
const THANKS: Array[String] = [
	"The soil drinks it at once.", "The nearest leaf dips, like a curtsy.", "One leaf turns over to see who it was.",
	"She was fine. She is finer.", "The label has not changed. It seems to mind.",
]

## Waterings so far, at most one for each visit, and the visit of the last.
var waterings := 0
var watered_on := -1

var _garden: Garden
var _pot: Node3D
var _vines: MeshInstance3D
var _touch: Interactable
var _said := 0
var _nod: Tween


func _ready() -> void:
	remember()
	_garden = Garden.of(self)
	_pot = pivot(Vector3.UP * (RIM - 0.03))
	part(_mound(), Vector3.ZERO, _pot)
	for line: Array in [["Ivy.", 0.034, 0.247], ["Do not water.", 0.016, 0.211], ["She is fine.", 0.016, 0.188]]:
		words(line[0], line[1], Vector3(0.0, line[2], 0.2265), Color("ece6d2"), "serif_bold").rotation.x = -0.18
	_vines = part(ArrayMesh.new(), Vector3.ZERO)
	_touch = handle("Touch a leaf", Vector3(0.42, 0.5, 0.48), Vector3(0, 0.3, 0), _touched)
	var watch := Timer.new() # The prompt follows what the player carries.
	watch.wait_time = 0.25
	watch.autostart = true
	watch.timeout.connect(func() -> void: _touch.prompt = "Water the ivy" if Hands.has(self, "greenhouse_can") else "Touch a leaf")
	add_child(watch)
	regrow()


func capture() -> Dictionary:
	return {"waterings": waterings, "watered_on": watered_on}


func restore(state: Dictionary) -> void:
	waterings = int(state.get("waterings", 0))
	watered_on = int(state.get("watered_on", -1))
	regrow()


## How far along it is, from 1 to `stages`. Water shows on the visit after.
func stage() -> int:
	var drunk := waterings - (1 if watered_on == _garden.visits else 0)
	return clampi(_garden.visits + drunk, 1, stages)


## How long the vine is now, in meters.
func reach() -> float:
	return minf(_length(_route()), longest) * stage() / stages


func regrow() -> void:
	_vines.mesh = _creep(reach())


func _touched(player: Player) -> void:
	sound("greenhouse_tree_leaves", Vector3.UP * 0.35, -10.0)
	var held := Hands.carried(self)
	if held == null or held.id != &"greenhouse_can":
		Captions.say(self, "It holds quite still. It has only just stopped.")
		return
	var water := float(held.data.get("water", 0.0))
	if water < 0.05:
		Captions.say(self, "The can is empty. She does not mention it.")
		return
	held.data["water"] = maxf(water - 0.25, 0.0)
	Hands.of(player).describe()
	if watered_on != _garden.visits:
		watered_on = _garden.visits
		waterings += 1
		_garden.put(&"watered", int(_garden.value(&"watered", 0)) + 1)
	Captions.say(self, THANKS[_said % THANKS.size()])
	_said += 1
	if _nod != null:
		_nod.kill()
	_nod = create_tween().set_trans(Tween.TRANS_SINE)
	_nod.tween_property(_pot, ^"rotation", Vector3(0.09, 0, 0.02), 0.5)
	_nod.tween_property(_pot, ^"rotation", Vector3.ZERO, 0.9)


## The bush in the pot itself.
static func _mound() -> ArrayMesh:
	var flora := Flora.new(59)
	for i: int in 96:
		var part := i / 95.0
		var heading := i * 137.5 + flora.vary(0.0, 12.0)
		var rise := rad_to_deg(asin(lerpf(0.98, -0.25, part)))
		if rise < 24.0 and absf(wrapf(heading - 180.0, -180.0, 180.0)) < 42.0:
			continue # Not in front of the label.
		var out := Flora.aim(Vector3.ZERO, heading, rise)
		var at := out.origin - out.basis.z * flora.vary(lerpf(0.13, 0.19, part), 0.02)
		flora.stem([Vector3.ZERO, at * 0.6 + Vector3.UP * 0.02, at], 0.0022, 0.0015, Color("3f4a26"), 3)
		_ivy_leaf(flora, Flora.aim(at, heading + flora.vary(0.0, 40.0), lerpf(22.0, -28.0, part) + flora.vary(0.0, 14.0)), flora.vary(0.09, 0.02), 0.5, 0.25 if i % 7 == 0 else 0.0)
	for i: int in 12: # And the middle, so no soil shows.
		_ivy_leaf(flora, Flora.aim(Vector3(0, flora.vary(0.09, 0.03), 0), i * 137.5, flora.vary(22.0, 16.0)), flora.vary(0.1, 0.015), 0.4, 0.15)
	return LeafCluster.trimmed(flora.mesh(Flora.material(0.55)))


## Wide at the shoulders with a long middle point.
static func _ivy_leaf(flora: Flora, at: Transform3D, size: float, sway: float, fresh := 0.0) -> void:
	var green := flora.shade(Color("27502a").lerp(Color("7fa046"), fresh), 0.16)
	flora.leaf(at, size, size * 1.05, 24.0, green, green.lightened(0.1), [0.35, 1.0, 0.42, 0.0], 8.0, sway)


## The points it follows: over the pot's rim, down to the floor and onward.
func _route() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for place: Variant in path:
		points.append(place if place is Vector3 else Vector3(place[0], place[1], place[2]))
	var way := (points[0] * Vector3(1, 0, 1)).normalized()
	var start: Array[Vector3] = [Vector3.UP * RIM + way * 0.1, Vector3.UP * (RIM + 0.015) + way * 0.165, Vector3.UP * 0.12 + way * 0.185, way * 0.24]
	return start + points


static func _length(points: Array[Vector3]) -> float:
	var total := 0.0
	for i: int in range(1, points.size()):
		total += points[i].distance_to(points[i - 1])
	return total


## One long vine and two shorter ones beside it, as long as `total` meters.
func _creep(total: float) -> ArrayMesh:
	var flora := Flora.new(12)
	for strand: Vector3 in [Vector3(0.0, 1.0, 0.3), Vector3(0.09, 0.86, 2.0), Vector3(-0.11, 0.7, 4.4)]:
		_strand(flora, total * strand.y, strand.x, strand.z)
	return LeafCluster.trimmed(flora.mesh(Flora.material(0.55)))


## A vine beside the path by `aside` meters, hugging whatever it lies on.
func _strand(flora: Flora, total: float, aside: float, phase: float) -> void:
	var route := _route()
	var stem: Array[Vector3] = []
	var gone := 0.0
	var surface := (route[2] * Vector3(1, 0, 1)).normalized() # Out from the pot's side.
	var before := Vector3.DOWN
	for i: int in range(1, route.size()):
		var span := route[i] - route[i - 1]
		var way := span.normalized()
		if i == 4 or i < 4:
			surface = Vector3.UP if i == 4 else surface
		elif way.dot(surface) > 0.6: # Into an inside corner: up a wall from the floor.
			surface = -before
		elif way.dot(surface) < -0.6: # Over an edge.
			surface = before
		surface = (surface - way * surface.dot(way)).normalized()
		before = way
		var across := surface.cross(way)
		var steps := maxi(1, roundi(span.length() / 0.075))
		for step: int in steps:
			if gone >= total:
				break
			gone += span.length() / steps
			var drift := aside * clampf((gone - 0.3) * 2.0, 0.25, 1.0) + 0.075 * sin(gone * 2.3 + phase) + 0.018 * sin(gone * 9.0 + phase * 2.0)
			var at := route[i - 1].lerp(route[i], float(step + 1) / steps) + across * drift + surface * 0.007
			stem.append(at)
			var left := clampf((total - gone) / 0.6, 0.0, 1.0)
			var side := 1.0 if stem.size() % 2 == 0 else -1.0
			for more: int in 2 if flora.random.randf() < 0.6 else 1:
				var off := side * (1.0 if more == 0 else -1.0)
				var out := (way * flora.vary(0.55, 0.35) + across * off).normalized()
				var size := flora.vary(lerpf(0.045, 0.085, left), 0.012)
				var foot := at + out * size * 0.35 + surface * flora.vary(0.014, 0.006)
				var pose := Transform3D(Basis.looking_at((out + surface * flora.vary(0.28, 0.12)).normalized(), surface), foot)
				_ivy_leaf(flora, pose, size, 0.15, (1.0 - left) * 0.8)
				flora.stem([at, foot], 0.0014, 0.0012, Color("7a6a3e"), 3)
	if stem.size() > 1:
		flora.stem(stem, lerpf(0.004, 0.0085, clampf(total / 4.0, 0.0, 1.0)), 0.002, Color("6b5a38"), 3, 0.0, Color("8a9a4a"))
