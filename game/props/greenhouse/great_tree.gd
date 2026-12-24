extends Prop
## The great tree. It stands on the root floor and rises through the canopy walk
## at 4 m to the crown at 8 m. On each floor there is a trunk to listen to. The
## hollow on the lowest gives up one small thing each visit.

const STOREYS: Array[float] = [0.0, 4.0, 8.0]
## For each floor: how thick the solid trunk is, and how far out it can be used.
const TRUNK: Array[Vector2] = [Vector2(0.74, 1.02), Vector2(0.6, 0.8), Vector2(0.42, 0.62)]
const HEARD: Array[String] = ["Something slow, a long way down.", "The same, and a little nearer.", "Leaves. And under them, the same."]
## Closer than this, boughs show their full leaves.
const NEAR := 4.3
const TWIGS := 11.0
const KEEPSAKES := preload("res://game/props/greenhouse/keepsakes.gd")
## The elevator is heard on one listening in this many.
const DING_EVERY := 4

static var _flower: ArrayMesh
static var _fern: ArrayMesh

## How many things have come out of the hollow, and on which visit the last did.
var taken := 0
var taken_on := -1
var listened := 0

var _garden: Garden
var _pulse: AudioStreamPlayer3D
var _fade: Tween
var _heard: Array[int] = []
var _hollow: Interactable


## Grows what all copies share. See FloorManager._read.
func prepare() -> void:
	GreatTreeShape.grown()
	for kind: int in 3:
		LeafCluster.of(kind, true)
		LeafCluster.of(kind, false)


func _ready() -> void:
	remember()
	_garden = Garden.of(self)
	var shape := GreatTreeShape.grown()
	part(shape.wood, Vector3.ZERO)
	for bough: int in shape.leaves.size():
		_add_leaves(shape.leaves[bough], bough)
		part(shape.twigs[bough], Vector3.ZERO).visibility_range_end = TWIGS
		await FloorManager.breathe(self)
	_add_flowers(shape.flowers)
	await FloorManager.breathe(self)
	_add_ferns()
	await FloorManager.breathe(self)
	_add_solids()
	await FloorManager.breathe(self)
	for storey: int in STOREYS.size():
		_add_listening(storey)
	var angle := GreatTreeShape.HOLLOW.x
	_hollow = handle("Reach in", Vector3(0.36, 0.44, 0.4), GreatTreeShape.skin(angle, GreatTreeShape.HOLLOW.y) + _way(angle) * 0.2, _reach_in)
	_hollow.rotation.y = angle
	var heart := GreatTreeShape.HEART
	handle("Trace the letters", Vector3(0.36, 0.4, 0.2), GreatTreeShape.skin(heart.x, heart.y + 0.17) + _way(heart.x) * 0.16, func(_player: Player) -> void:
		sound("greenhouse_tree_bark", GreatTreeShape.skin(heart.x, heart.y), -8.0)
		Captions.say(self, "I.V.Y. The cut is old. The edges are not."))
	_pulse = loop("loop_greenhouse_tree", Vector3.UP * 1.5, -40.0, 5.0)


func capture() -> Dictionary:
	return {"taken": taken, "taken_on": taken_on, "listened": listened}


func restore(state: Dictionary) -> void:
	taken = int(state.get("taken", 0))
	taken_on = int(state.get("taken_on", -1))
	listened = int(state.get("listened", 0))


static func _way(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))


## One bough's leaves: full up close, simple farther away.
func _add_leaves(places: Array, bough: int) -> void:
	if places.is_empty():
		return
	var middle := Vector3.ZERO
	for place: Transform3D in places:
		middle += place.origin / places.size()
	for near: bool in [true, false]:
		var node := _scatter(LeafCluster.of(bough % 3, near), places, middle, bough)
		if near:
			node.visibility_range_end = NEAR
		else:
			node.visibility_range_begin = NEAR


## Many copies of one mesh, each a little lighter or darker.
func _scatter(mesh: Mesh, places: Array, middle: Vector3, seed_number: int, vary := 0.2) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = places.size()
	var random := RandomNumberGenerator.new()
	random.seed = seed_number
	for i: int in places.size():
		var place: Transform3D = places[i]
		many.set_instance_transform(i, Transform3D(place.basis, place.origin - middle))
		var light := random.randf_range(0.93 - vary, 0.93 + vary)
		many.set_instance_color(i, Color(light * random.randf_range(1.0 - vary * 0.5, 1.0 + vary * 0.7), light, light * random.randf_range(1.0 - vary, 1.0), 1))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = middle
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return node


## Waxy cream flowers, most of them in the crown.
func _add_flowers(places: Array[Transform3D]) -> void:
	if _flower == null:
		var flora := Flora.new(8)
		flora.flower(Transform3D(Basis.IDENTITY, Vector3.ZERO), 6, 0.13, 0.085, 0.55, Color("efe6cd"), Color("c9b45c"))
		flora.flower(Transform3D(Basis(Vector3.UP, 0.5), Vector3.UP * 0.01), 3, 0.1, 0.07, 0.25, Color("f4ecd8"), Color("a8903c"))
		_flower = LeafCluster.trimmed(flora.mesh(Flora.material(0.5)))
	var high: Array = places.filter(func(place: Transform3D) -> bool: return place.origin.y > 8.0)
	var low: Array = places.filter(func(place: Transform3D) -> bool: return place.origin.y <= 8.0)
	for some: Array in [high, low]:
		if not some.is_empty():
			_scatter(_flower, some, Vector3.UP * (10.0 if some == high else 5.5), 4, 0.05).visibility_range_end = 11.0


## Bird's-nest ferns that live where the boughs begin.
func _add_ferns() -> void:
	if _fern == null:
		var flora := Flora.new(31)
		for i: int in 17:
			var out := flora.vary(0.5, 0.5)
			flora.leaf(Flora.aim(Vector3.ZERO, i * 137.5, lerpf(72.0, 28.0, out)), flora.vary(0.46, 0.09), 0.085, flora.vary(62.0, 18.0),
					flora.shade(Color("3d6a2c"), 0.14), Color("5b8038"), [0.3, 0.8, 1.0, 0.75, 0.0], 14.0, 0.6)
		_fern = LeafCluster.trimmed(flora.mesh(Flora.material(0.6)))
	var places: Array = []
	for spot: Vector4 in [Vector4(41, 3.42, 0.86, 1.0), Vector4(222, 3.42, 0.9, 1.15), Vector4(133, 7.16, 0.78, 0.8), Vector4(305, 7.2, 0.76, 0.75)]:
		var angle := deg_to_rad(spot.x)
		places.append(Transform3D(Basis.from_euler(Vector3(0.1, spot.x, 0.0)).scaled(Vector3.ONE * spot.w), _way(angle) * spot.z + Vector3.UP * spot.y))
	_scatter(_fern, places, Vector3.UP * 5.0, 2, 0.1)


func _add_solids() -> void:
	for storey: int in STOREYS.size():
		_add_round(self, TRUNK[storey].x, 4.0 if storey < 2 else 3.0, STOREYS[storey] + (2.0 if storey < 2 else 1.5))
	for root: Vector4 in GreatTreeShape.BUTTRESSES:
		for step: int in 2: # Tall by the trunk and low at the tip.
			var away := lerpf(0.72, root.y, [0.18, 0.52][step])
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.24, [0.85, 0.34][step], (root.y - 0.72) * 0.45)
			var node := CollisionShape3D.new()
			node.shape = shape
			node.rotation.y = deg_to_rad(root.x)
			node.position = _way(node.rotation.y) * away + Vector3.UP * shape.size.y / 2.0
			add_child(node)


func _add_round(body: CollisionObject3D, radius: float, height: float, middle: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position.y = middle
	body.add_child(node)


## A band around the trunk at head height, usable from any side.
func _add_listening(storey: int) -> void:
	var made := PropStation.new()
	made.name = "Listen%d" % storey
	made.prompt = "Listen"
	made.hint = "Listening"
	made.field_of_view = 62.0
	made.view = Marker3D.new()
	made.add_child(made.view)
	_add_round(made, TRUNK[storey].y, 0.75, STOREYS[storey] + 1.5)
	add_child(made)
	made.used.connect(func(player: Player) -> void: _lean_in(made, storey, player))
	made.began.connect(_listen.bind(made, storey))
	made.finished.connect(_stop_listening)


## Puts the ear to the bark on the side where the player stands.
func _lean_in(ear: PropStation, storey: int, player: Player) -> void:
	var from := to_local(player.global_position)
	var angle := atan2(from.x, from.z)
	var out := _way(angle)
	var height := STOREYS[storey] + 1.52
	var clear := 0.0 # Past any fold of the trunk that stands out beside the face.
	for step: int in 9:
		clear = maxf(clear, GreatTreeShape.skin(angle + (step - 4) * 0.13, height).dot(out))
	var eye := out * (clear + 0.13) + Vector3.UP * height
	var ahead := out.cross(Vector3.UP) + Vector3.UP * 0.4 - out * 0.35
	ear.view.transform = Transform3D(Basis.looking_at(ahead, (Vector3.UP - out * 0.35).normalized()), eye)


func _listen(ear: PropStation, storey: int) -> void:
	listened += 1
	_pulse.position = Vector3.UP * (STOREYS[storey] + 1.5)
	_pulse.pitch_scale = [1.0, 1.06, 1.12][storey]
	_pulse.play()
	_fade_to(0.0, 2.5)
	if not _heard.has(storey):
		_heard.append(storey)
		Captions.say(self, HEARD[storey])
	if listened % DING_EVERY == 0:
		var this_time := listened
		await get_tree().create_timer(6.0, false).timeout
		if ear.in_use() and listened == this_time:
			sound("elevator_ding", Vector3.UP * (STOREYS[storey] + 1.0), -24.0, 0.82)


func _stop_listening() -> void:
	if is_inside_tree():
		_fade_to(-40.0, 0.8)
		_fade.tween_callback(_pulse.stop)


func _fade_to(volume_db: float, seconds: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_pulse, ^"volume_db", volume_db, seconds)


func _reach_in(player: Player) -> void:
	sound("greenhouse_tree_bark", _hollow.position, -4.0, 0.8)
	if taken >= KEEPSAKES.COUNT:
		Captions.say(self, "Empty. It has been swept.")
	elif taken_on == _garden.visits:
		Captions.say(self, "Dry leaves. Nothing else today.")
	else:
		Hands.of(player).take(KEEPSAKES.make(self, taken))
		taken += 1
		taken_on = _garden.visits
