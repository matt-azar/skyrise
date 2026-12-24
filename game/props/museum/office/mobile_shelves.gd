class_name MuseumMobileShelves
extends Prop
## Shelves on rails. There is room for only one aisle, and turning a wheel rolls
## the shelves along to open another. They stop and roll back if anyone is in the
## aisle that is closing.

const DEPTH := 2.9
const TALL := 2.5
const END_WIDE := 0.45
const WIDE := 0.76
const AISLE := 1.15
const SECONDS := 2.6
const LEVELS := 5
const LABELS: Array[String] = ["A  Birds' nests", "B  Primates", "C  In spirit", "D  Unsorted, 1931", "E  Hall of the Present"]
## What can be looked at in each aisle: title, words.
const FINDS: Array[Array] = [
	["the nest", "A weaver's nest, folded flat for the move in 1931. It sprang back on its own."],
	["the hand-drawn label", "\"Handle as though it might wake.\""],
	["the tall jar", "Lamprey, Hudson River, 1908. The level of the spirit is marked in pencil every year. It has not dropped."],
	["the smallest box", "Seven keys, each tagged \"Not this one.\""],
]

## Which gap is open. Gap i is to the right of shelf i.
var aisle := 3

var _movers: Array[AnimatableBody3D] = []
var _wheels: Array[Node3D] = []
var _random := RandomNumberGenerator.new()
var _rolling := false
var _paper: Document


func _ready() -> void:
	remember()
	_random.seed = 1931
	for i: int in 5:
		var fixed := i == 0 or i == 4
		var body: CollisionObject3D = self
		var holder := pivot(Vector3.ZERO)
		if not fixed:
			var mover := AnimatableBody3D.new()
			mover.sync_to_physics = false
			add_child(mover)
			_movers.append(mover)
			holder.queue_free()
			holder = mover
			body = mover
		var wide := END_WIDE if fixed else WIDE
		var middle := Vector3.ZERO
		if fixed:
			middle.x = _place(i, aisle)
			holder.position = middle
		await _make_shelf(holder, i, wide)
		# The side with things to look at gives way a little, so a look lands on them.
		var give := 0.2 if i < 4 else 0.0
		Blocks.add_shape(body, "Solid%d" % i, Vector3(wide - give, TALL, DEPTH),
				(middle if fixed else Vector3.ZERO) + Vector3(-give / 2.0, TALL / 2.0, 0))
		await FloorManager.breathe(self)
	_settle()


func capture() -> int:
	return aisle


func restore(state: Variant) -> void:
	aisle = clampi(int(state), 0, 3)
	_settle()


func is_rolling() -> bool:
	return _rolling


## Opens the gap beside a shelf, the way its wheel would.
func crank(shelf: int) -> void:
	if not _rolling:
		roll_to(shelf - 1 if shelf <= aisle else shelf)


func roll_to(gap: int) -> void:
	if _rolling or gap == aisle or gap < 0 or gap > 3:
		return
	if _someone_inside(aisle, aisle):
		Captions.say(self, "The wheel won't turn while you stand in the aisle.")
		return
	_rolling = true
	var before := aisle
	var rolling := loop("loop_museum_off_shelves", Vector3(0, 0.3, DEPTH / 2.0), -6.0)
	rolling.play()
	var part := 0.0
	var way := 1.0
	while part < 1.0 and (way > 0.0 or part > 0.0):
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if way > 0.0 and _someone_inside(before, gap):
			way = -1.0
			Captions.say(self, "Something is in the way. The shelves roll back.")
		part = clampf(part + way * get_physics_process_delta_time() / SECONDS, 0.0, 1.0)
		var eased := smoothstep(0.0, 1.0, part)
		for i: int in _movers.size():
			var from := _place(i + 1, before)
			var to := _place(i + 1, gap)
			_movers[i].position.x = lerpf(from, to, eased)
			_wheels[i].rotation.z = -_movers[i].position.x * 14.0
	rolling.queue_free()
	if part >= 1.0:
		aisle = gap
		sound("museum_off_thud", Vector3(_place(gap, gap), 0.4, 0), -8.0)
	_rolling = false
	_settle()


## The middle of a shelf when a gap is open.
func _place(shelf: int, gap: int) -> float:
	var whole := 2.0 * END_WIDE + 3.0 * WIDE + AISLE
	if shelf == 0:
		return (END_WIDE - whole) / 2.0
	if shelf == 4:
		return (whole - END_WIDE) / 2.0
	return -whole / 2.0 + END_WIDE + WIDE * (shelf - 0.5) + (AISLE if shelf > gap else 0.0)


func _settle() -> void:
	for i: int in _movers.size():
		_movers[i].position.x = _place(i + 1, aisle)
		_wheels[i].rotation.z = -_movers[i].position.x * 14.0


## Whether the player is anywhere the moving shelves will sweep.
func _someone_inside(gap: int, other: int) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := to_local(player.global_position)
	if absf(at.z) > DEPTH / 2.0 + 0.32 or absf(at.y) > 2.5:
		return false
	var low := mini(gap, other)
	var high := maxi(gap, other)
	var west := _place(low, gap)
	var east := _place(high + 1, gap)
	return at.x > west and at.x < east


func _make_shelf(holder: Node3D, index: int, wide: float) -> void:
	var batch := MuseumStores.Batch.new()
	var steel := "#3c5246 r0.45 m0.2"
	for end: float in [-1.0, 1.0]:
		batch.box(Vector3(wide, TALL - 0.06, 0.03), Vector3(0, TALL / 2.0 + 0.03, end * (DEPTH / 2.0 - 0.015)), steel)
	batch.box(Vector3(0.02, TALL - 0.1, DEPTH - 0.06), Vector3(-wide / 2.0 + 0.01 if index == 0 else (wide / 2.0 - 0.01 if index == 4 else 0.0), TALL / 2.0 + 0.03, 0), steel)
	batch.box(Vector3(wide, 0.1, DEPTH - 0.06), Vector3(0, 0.05, 0), "#26332c r0.5")
	for level: int in LEVELS + 1:
		batch.box(Vector3(wide - 0.02, 0.02, DEPTH - 0.06), Vector3(0, 0.12 + level * 0.472, 0), steel)
	for divider: float in [-0.48, 0.48]:
		batch.box(Vector3(wide - 0.03, TALL - 0.16, 0.015), Vector3(0, TALL / 2.0, divider), steel)
	# Label on the end, and what is on the shelves.
	batch.box(Vector3(minf(wide - 0.08, 0.42), 0.13, 0.006), Vector3(0, 1.78, DEPTH / 2.0 + 0.002), "museum_brass")
	batch.box(Vector3(minf(wide - 0.1, 0.4), 0.11, 0.006), Vector3(0, 1.78, DEPTH / 2.0 + 0.004), "#e9e0c8 r0.8")
	var sides: Array[float] = []
	if index > 0:
		sides.append(-1.0)
	if index < 4:
		sides.append(1.0)
	for side: float in sides:
		for level: int in LEVELS:
			_fill(batch, side, 0.13 + level * 0.472, wide, index)
			await FloorManager.breathe(self)
	batch.done(holder)
	await FloorManager.breathe(self)
	var label := words(LABELS[index].replace("  ", "\n"), 0.034, Vector3(0, 1.78, DEPTH / 2.0 + 0.009), Color("2a2622"), "typed", holder)
	label.line_spacing = -8.0
	if index < 4:
		_add_find(holder, index, wide)
	if index in [1, 2, 3]:
		_make_wheel(holder, index)


func _fill(batch: MuseumStores.Batch, side: float, y: float, wide: float, index: int) -> void:
	var deep := (wide if index in [0, 4] else wide / 2.0) - 0.06
	var x := side * (wide / 2.0 - deep / 2.0 - 0.02)
	var z := -DEPTH / 2.0 + 0.12
	var face := side * PI / 2.0
	var low := y < 0.2
	while z < DEPTH / 2.0 - 0.2:
		# One bay in the middle at eye level is kept for the thing to look at.
		if y > 1.0 and y < 1.2 and absf(z) < 0.44:
			z = 0.5
			continue
		var kind := _random.randf()
		if index == 2 and kind < 0.72 and not low:
			var radius := _random.randf_range(0.045, 0.075)
			MuseumStores.jar(batch, radius, _random.randf_range(0.18, 0.36), Vector3(x + side * 0.05, y, z + radius), _random)
			z += radius * 2.0 + 0.03
		elif kind < 0.12:
			z += _random.randf_range(0.1, 0.3)
		else:
			var long := _random.randf_range(0.14, 0.34)
			if z + long > DEPTH / 2.0 - 0.06:
				break
			var color: String = ["#8d8166 r0.9", "#6f6a58 r0.9", "#a3946f r0.9", "#59645a r0.9", "#7c4f3c r0.9"][_random.randi() % 5]
			MuseumStores.archive_box(batch, Vector3(long, _random.randf_range(0.14, 0.36), deep - 0.03),
					Vector3(x, y, z + long / 2.0), color, face)
			z += long + 0.015


func _add_find(holder: Node3D, index: int, wide: float) -> void:
	var x := wide / 2.0 - 0.17
	var at := Vector3(x, 1.074, 0)
	match index:
		0:
			var batch := MuseumStores.Batch.new()
			for i: int in 7:
				var ring := PackedVector3Array()
				for step: int in 15:
					var angle := TAU * step / 14.0
					var out := 0.075 + i * 0.006 + _random.randf_range(-0.008, 0.008)
					ring.append(Vector3(cos(angle) * out, 0.012 + i * 0.012 + _random.randf_range(-0.004, 0.004), sin(angle) * out))
				batch.add(Shapes.tube(ring, 0.009, null, 5), Transform3D(Basis.IDENTITY, at), "#7a6242 r0.95" if i % 2 == 0 else "#937a54 r0.95")
			batch.done(holder)
		1:
			MuseumStores.model("museum_off_gorilla", holder, at, 90.0)
			MuseumStores.model("museum_off_baboon", holder, at + Vector3(0, 0, 0.27), 80.0)
			box(Vector3(0.002, 0.05, 0.1), at + Vector3(0.14, 0.03, -0.24), "#e9e0c8 r0.8", holder)
		2:
			var batch := MuseumStores.Batch.new()
			MuseumStores.jar(batch, 0.09, 0.4, at, _random)
			batch.done(holder)
		3:
			box(Vector3(0.14, 0.06, 0.1), at + Vector3(0, 0.03, 0), "#7c4f3c r0.8", holder)
			_paper = Document.new()
			_paper.text = "museum_office/pell_note"
			_paper.position = at + Vector3(0.06, 0.005, 0.25)
			_paper.rotation_degrees.y = 90.0
			holder.add_child(_paper)
	var find: Array = FINDS[index]
	var look_at := Vector3(0, 0.05, -0.24) if index == 1 else Vector3(0, 0.1, 0)
	handle("Look at " + String(find[0]), Vector3(0.24, 0.24, 0.24), at + look_at,
			func(_player: Player) -> void: Captions.say(self, find[1]), holder)


func _make_wheel(holder: Node3D, index: int) -> void:
	var hub := Vector3(0, 1.1, DEPTH / 2.0 + 0.06)
	cylinder(0.02, 0.08, hub - Vector3(0, 0, 0.03), "chrome", holder).rotation.x = PI / 2.0
	var wheel := pivot(hub, holder)
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * 0.15)
	tube(rim, 0.012, "chrome", wheel)
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0), sin(TAU * i / 3.0), 0)
		tube([Vector3.ZERO, way * 0.15], 0.009, "chrome", wheel)
		ball(0.021, way * 0.15 + Vector3(0, 0, 0.02), "#1b1a18 r0.3", wheel)
	_wheels.append(wheel)
	handle("Turn the wheel", Vector3(0.4, 0.4, 0.1), hub, func(_player: Player) -> void: crank(index), holder)
