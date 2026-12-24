extends Prop
## A drum of smoked paper and a needle that feels every step in the room.
##
## After the player has stood still beside it for a while, it writes down
## somebody else's steps, coming nearer. Then they stop too.

const ACROSS := 1024 # Dots round the drum.
const ALONG := 200 # Dots along the drum.
const TURN_SECONDS := 48.0
const RADIUS := 0.15
const LENGTH := 0.52
const CONTACT := 0.47 # How far up the drum the needle touches, in radians.
const LINE_GAP := 6.0 # Dots the needle moves along for each turn.
const STIFF := 900.0 # The needle's spring, about 5 swings a second.
const DAMPING := 9.0
const LISTENING := 9.0 # How near a still player must be for the other steps.
const STILL_SECONDS := 32.0

var swing := 0.0
## Counts the other steps, for tests.
var strange_steps := 0

var _speed := 0.0
var _turned := 0.0 # Whole turns since the paper was changed.
var _picture: Image
var _paper: ImageTexture
var _drum: Node3D
var _needle: Node3D
var _still := 0.0
var _next_strange := -1.0
var _fresh := 0.0
var _was := 0.0
var _player: Player
var _changed := false


func _ready() -> void:
	_picture = Image.create(ACROSS, ALONG, false, Image.FORMAT_L8)
	_paper = ImageTexture.create_from_image(_picture)
	_change_paper()
	_drum = pivot(Vector3(0, 1.12, 0))
	var look := StandardMaterial3D.new()
	look.albedo_texture = _paper
	look.roughness = 0.85
	look.emission_enabled = true
	look.emission_texture = _paper
	look.emission_energy_multiplier = 0.25
	part(_drum_mesh(look), Vector3.ZERO, _drum)
	for side: float in [-1.0, 1.0]:
		var cap := cylinder(RADIUS + 0.004, 0.012, Vector3(side * (LENGTH / 2.0 + 0.006), 0, 0), "museum_brass", _drum)
		cap.rotation.z = PI / 2.0
		for i: int in 3:
			box(Vector3(0.004, 0.24, 0.02), Vector3(side * (LENGTH / 2.0 + 0.014), 0, 0), "#7a5a28 r0.4 m1", _drum).rotation.x = i * PI / 3.0
	_needle = pivot(Vector3(0, 1.45, 0.02))
	tube([Vector3(0, 0, 0), Vector3(0, -0.01, 0.14), Vector3(0, -0.16, 0.165), Vector3(0, -0.262, 0.118)], 0.004, "museum_brass", _needle)
	ball(0.022, Vector3.ZERO, "museum_brass", _needle)
	lamp(Vector3(0, 1.95, 0.45), Color("ffe6bc"), 0.8, 1.6)
	handle("Change the paper", Vector3(0.7, 0.42, 0.36), Vector3(0, 1.14, 0.05), func(_by: Player) -> void:
		sound("page", Vector3(0, 1.1, 0))
		_change_paper()
		Captions.say(self, "A fresh sheet of smoked paper."))
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player != null:
		_player.stepped.connect(_on_stepped)


## Shakes the ground here. 1 is a firm step right beside the drum.
func shake(strength: float) -> void:
	_speed += strength * 46.0 * (1.0 if randf() < 0.5 else -1.0)


func _on_stepped(speed: float) -> void:
	if not _same_story():
		return
	var away := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z).length()
	shake(speed / 2.6 * 1.15 / (1.0 + away * away * 0.05))
	_still = 0.0
	_next_strange = -1.0
	_fresh = 0.0


func _same_story() -> bool:
	return absf(_player.global_position.y - global_position.y) < 2.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_listen(delta)
	var from := swing
	for i: int in 4:
		_speed += (-STIFF * swing - DAMPING * _speed + randf_range(-26.0, 26.0)) * delta / 4.0
		swing = clampf(swing + _speed * delta / 4.0, -3.2, 3.2)
	_draw_line(from, swing, delta)
	_drum.rotation.x = fposmod(_turned, 1.0) * TAU - CONTACT
	_needle.position.x = _home() / ALONG * LENGTH
	_needle.rotation.z = swing * 6.0 / ALONG * LENGTH / 0.262
	_fresh -= delta
	if _changed and _fresh <= 0.0 and (_player == null or _player.global_position.distance_to(global_position) < 12.0):
		_changed = false
		_fresh = 0.03
		_paper.update(_picture)


## Watches for a player who has stopped, and sends the other steps.
func _listen(delta: float) -> void:
	if _player == null or not _same_story() or _player.global_position.distance_to(global_position) > LISTENING:
		_still = 0.0
		return
	_still += delta
	if _still < STILL_SECONDS:
		strange_steps = 0
		return
	if strange_steps >= 16: # Close enough. Another walk needs another wait.
		if _still > STILL_SECONDS * 8.0:
			_still = 0.0
		return
	_next_strange -= delta
	if _next_strange <= 0.0:
		_next_strange = 0.95 + randf_range(-0.05, 0.05)
		strange_steps += 1
		shake(lerpf(0.05, 1.25, pow(strange_steps / 16.0, 2.0)))


## Where the needle rests along the drum, in dots from its middle.
func _home() -> float:
	return fposmod(_turned * LINE_GAP, ALONG - 60.0) - (ALONG - 60.0) / 2.0


func _draw_line(from: float, to: float, delta: float) -> void:
	var before := _turned
	_turned += delta / TURN_SECONDS
	var x := int(fposmod(_turned, 1.0) * ACROSS) % ACROSS
	var middle := ALONG / 2.0 + _home()
	var low := int(clampf(middle + minf(from, to) * 6.0, 1, ALONG - 2))
	var high := int(clampf(middle + maxf(from, to) * 6.0, 1, ALONG - 2))
	var skipped := maxi(int((_turned - before) * ACROSS), 1)
	for column: int in skipped:
		for y: int in range(low, high + 1):
			_picture.set_pixel(posmod(x - column, ACROSS), y, Color.WHITE)
	if int(before * LINE_GAP / (ALONG - 60.0)) != int(_turned * LINE_GAP / (ALONG - 60.0)):
		_change_paper()
	_changed = true


func _change_paper() -> void:
	var soot := RandomNumberGenerator.new()
	soot.seed = 4
	_picture.fill(Color(0.05, 0.05, 0.05))
	for i: int in 2600:
		_picture.set_pixel(soot.randi() % ACROSS, soot.randi() % ALONG, Color.WHITE * soot.randf_range(0.03, 0.1))
	# The paper already holds a quiet day: the lines before this one.
	_turned = 5.0 + fposmod(_turned, 1.0)
	for line: int in 5:
		var y := ALONG / 2.0 - (ALONG - 60.0) / 2.0 + line * LINE_GAP
		for x: int in ACROSS:
			var shift := roundi(soot.randf_range(-0.7, 0.7))
			_picture.set_pixel(x, int(y + float(x) / ACROSS * LINE_GAP) + shift, Color(0.85, 0.85, 0.85))
	_changed = true


## A tube lying along x whose picture runs round it once.
func _drum_mesh(look: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(look)
	var sides := 48
	for i: int in sides:
		var corners: Array[Array] = []
		for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
			var share := float(i + step.x) / sides
			# Share 0 is under the needle at the front when the drum has not turned.
			var angle := share * TAU
			var way := Vector3(0, sin(angle), cos(angle))
			corners.append([way * RADIUS + Vector3((step.y - 0.5) * LENGTH, 0, 0), way, Vector2(share, step.y)])
		for index: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(corners[index][1])
			tool.set_uv(corners[index][2])
			tool.add_vertex(corners[index][0])
	return tool.commit()
