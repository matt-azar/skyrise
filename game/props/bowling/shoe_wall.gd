class_name BowlingShoeWall
extends Prop
## Rental shoes in numbered cubbies. Yours wait in the cubby you borrowed from.

const COLUMNS := 12
const ROWS := 8
const CUBBY := Vector2(0.361, 0.2225)
const LOW := 0.44 # Where the bottom row stands.
const FRONT := 0.19
const SMALLEST := 5
const SIZES := 9
## Out on loan already, for longer than anyone remembers.
const EMPTY: Array[int] = [7, 18, 30, 31, 52, 66, 81]
const CLAIMED := 44
const COLORS: Array[String] = ["teal", "tangerine", "oxblood"]

## The cubby whose shoes the player has on, or 0.
var wearing := 0
var key_taken := false

var _cubbies: Interactable
var _racks: Array[MultiMeshInstance3D] = []
var _own: MeshInstance3D
var _player: Player


func _ready() -> void:
	remember()
	add_to_group(&"bowling_shoes")
	_cubbies = handle("", Vector3(COLUMNS * CUBBY.x, ROWS * CUBBY.y, 0.36), Vector3(0, LOW + ROWS * CUBBY.y / 2.0, 0.012), func(player: Player) -> void: _use(_pointed(player), player))
	var tags := BowlingAssembly.new()
	for number: int in range(1, COLUMNS * ROWS + 1):
		var at := _place(number) + Vector3(0, -0.0, FRONT)
		tags.rounded(Vector3(0.042, 0.017, 0.003), 0.0014, at + Vector3(0, 0.0, 0.0), "#efe2c6 r0.4")
		tags.text(str(number), 0.017, at + Vector3(0, 0, 0.0022), "#23211f r0.6", "bold")
		await FloorManager.breathe(self)
	part(tags.build(), Vector3.ZERO)
	await FloorManager.breathe(self)
	for i: int in SIZES:
		var pair := BowlingAssembly.new()
		pair.whole(BowlingAssembly.model("shoes", COLORS[i % 3]), Transform3D.IDENTITY)
		for side: float in [-1.0, 1.0]:
			pair.cylinder(0.0125, 0.002, Vector3(side * 0.056, 0.052, 0.0025), "#efe2c6 r0.5", Vector3(90, 0, 0), 12)
			pair.text(str(SMALLEST + i), 0.021, Vector3(side * 0.056, 0.052, 0.0042), "#23211f r0.6", "bold")
		var rack := MultiMeshInstance3D.new()
		rack.multimesh = MultiMesh.new()
		rack.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		rack.multimesh.mesh = pair.build()
		rack.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(rack)
		_racks.append(rack)
		await FloorManager.breathe(self)
	_stock()
	part(BowlingAssembly.model("shoes", "street"), _place(CLAIMED) + Vector3(0, 0.009, FRONT - 0.03))
	var ticket := Document.new()
	ticket.text = "bowling/claim"
	ticket.lying = false
	add_child(ticket)
	ticket.position = _place(CLAIMED) + Vector3(0.118, 0.068, FRONT + 0.018)
	ticket.rotation.z = -0.07
	tube([_place(CLAIMED) + Vector3(0.05, 0.075, FRONT - 0.05), _place(CLAIMED) + Vector3(0.09, 0.135, FRONT + 0.008), _place(CLAIMED) + Vector3(0.12, 0.122, FRONT + 0.016)], 0.0012, "#e8dcc0 r0.9")
	_own = part(BowlingAssembly.model("shoes", "own"), Vector3.ZERO)
	_own.hide()


func capture() -> Variant:
	return {"wearing": wearing, "key": key_taken}


func restore(state: Variant) -> void:
	wearing = int(state.wearing)
	key_taken = bool(state.key)
	_stock()


static func size_of(number: int) -> int:
	return SMALLEST + (number * 5 + number / COLUMNS) % SIZES


## Lends a pair in a size. The foot gauge on the counter calls this.
func lend(size: int, player: Player) -> void:
	if wearing != 0 and size_of(wearing) == size:
		Captions.say(self, "You have those on.")
		return
	for number: int in range(1, COLUMNS * ROWS + 1):
		if size_of(number) == size and _has_shoes(number):
			_wear(number, player)
			return


func _has_shoes(number: int) -> bool:
	return number != CLAIMED and number != wearing and number not in EMPTY


## The middle of a cubby's lower edge. They are numbered from the top left.
func _place(number: int) -> Vector3:
	var column := (number - 1) % COLUMNS
	var row := ROWS - 1 - (number - 1) / COLUMNS
	return Vector3((column - (COLUMNS - 1) / 2.0) * CUBBY.x, LOW + row * CUBBY.y, 0)


## The cubby in the middle of the player's view, or 0.
func _pointed(player: Player) -> int:
	var eye := global_transform.affine_inverse() * player.camera.global_transform
	var way := -eye.basis.z
	if way.z > -0.05:
		return 0
	var at := eye.origin + way * ((FRONT - eye.origin.z) / way.z)
	var column := floori(at.x / CUBBY.x + COLUMNS / 2.0)
	var row := floori((at.y - LOW) / CUBBY.y)
	if column < 0 or column >= COLUMNS or row < 0 or row >= ROWS:
		return 0
	return (ROWS - 1 - row) * COLUMNS + column + 1


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player != null and _player.target == _cubbies:
		_cubbies.prompt = _prompt(_pointed(_player))


func _prompt(number: int) -> String:
	if number == 0:
		return "Rental shoes"
	if number == wearing:
		return "Take your own shoes back"
	if number == CLAIMED:
		return "Somebody's shoes" if key_taken else "Look inside the left shoe"
	if number in EMPTY:
		return "No. %d. Out on loan" % number
	return ("Try size %d instead" if wearing != 0 else "Borrow size %d") % size_of(number)


func _use(number: int, player: Player) -> void:
	if number == 0:
		return
	if number == wearing:
		_give_back(player)
	elif number == CLAIMED:
		_look_inside(player)
	elif number in EMPTY:
		Captions.say(self, "Nothing in there but the outline of a pair in the dust.")
	else:
		_wear(number, player)


func _wear(number: int, player: Player) -> void:
	var swapping := wearing != 0
	wearing = number
	_stock()
	Sounds.play(player, "bowling_shoes", Vector3(0, 0.1, 0), -8.0)
	Facts.put("bowling.shoes", size_of(number))
	Captions.say(self, "Size %d. Your own shoes %s cubby %d." % [size_of(number), "move to" if swapping else "are in", number])


func _give_back(player: Player) -> void:
	wearing = 0
	_stock()
	Sounds.play(player, "bowling_shoes", Vector3(0, 0.1, 0), -8.0, 0.92)
	Facts.put("bowling.shoes", 0)
	Captions.say(self, "Your own shoes. They have been polished.")


func _look_inside(player: Player) -> void:
	if key_taken:
		Captions.say(self, "Ladies' seven. Resoled, more than once.")
		return
	key_taken = true
	var key := Held.new(&"bowling_key:11", "Locker key", Vector3(0.09, 0.012, 0.05))
	key.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.5, 0)), Vector3(0.12, -0.12, -0.34))
	var shape := BowlingAssembly.new()
	shape.prism(PackedVector2Array([Vector2(-0.03, -0.012), Vector2(0.024, -0.012), Vector2(0.034, 0), Vector2(0.024, 0.012), Vector2(-0.03, 0.012)]), 0.004, Vector3(0.012, 0.003, 0), "#d4622a r0.35", Vector3(-90, 0, 0))
	shape.text("11", 0.022, Vector3(0.012, 0.0055, 0.0), "#efe2c6 r0.5", "bold", Vector3(-90, 0, 0))
	shape.box(Vector3(0.036, 0.0022, 0.006), Vector3(-0.034, 0.003, 0), "#b08a3c r0.28 m1")
	for i: int in 3:
		shape.box(Vector3(0.004, 0.0022, 0.004 + 0.002 * (i % 2)), Vector3(-0.05 + i * 0.008, 0.003, 0.004), "#b08a3c r0.28 m1")
	part(shape.build(), Vector3.ZERO, key)
	Hands.of(player).take(key)
	Sounds.play(player.camera, "bowling_key", Vector3(0, -0.1, -0.3), -10.0)
	Captions.say(self, "A key, on a tag. Number 11.")


## Puts every pair that is in where it belongs.
func _stock() -> void:
	for i: int in SIZES:
		var spots: Array[Transform3D] = []
		for number: int in range(1, COLUMNS * ROWS + 1):
			if size_of(number) == SMALLEST + i and _has_shoes(number):
				var untidy := sin(number * 12.9) * 0.05
				var scale := Vector3.ONE * (0.87 + 0.018 * i)
				spots.append(Transform3D(Basis(Vector3.UP, untidy).scaled(scale), _place(number) + Vector3(sin(number * 7.1) * 0.02, 0.013, FRONT - 0.022 - absf(untidy) * 0.2)))
		_racks[i].multimesh.instance_count = spots.size()
		for j: int in spots.size():
			_racks[i].multimesh.set_instance_transform(j, spots[j])
	if _own != null:
		_own.visible = wearing != 0
		if wearing != 0:
			_own.position = _place(wearing) + Vector3(0, 0.013, FRONT - 0.025)
	_listen()


## Slick soles are heard over every step.
func _listen() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player == null:
		return
	if wearing != 0 and not player.stepped.is_connected(_on_stepped):
		player.stepped.connect(_on_stepped.bind(player))
	elif wearing == 0 and player.stepped.is_connected(_on_stepped):
		player.stepped.disconnect(_on_stepped)


func _on_stepped(_speed: float, player: Player) -> void:
	Sounds.play(player, "bowling_sole", Vector3.ZERO, -22.0, randf_range(0.9, 1.1))
