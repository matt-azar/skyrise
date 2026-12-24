extends Prop
## Three curtains with a prize behind each. The prizes trade places whenever a
## curtain closes.

const PRIZES: Array[String] = ["fondue", "armchair", "plant", "pedestal", "luggage", "telephone"]
const BAY := 1.8 # From the middle of one curtain to the next.
const HALF := 0.81
const TALL := 2.46
const FRONT := 0.6
const GATHERED := 0.17
const TINTS: Array[String] = ["#c9652a r0.6", "#c79a3a r0.6", "#2f6f73 r0.6"]

var _behind: Array[String] = ["fondue", "armchair", "plant"]
var _open: Array[bool] = [false, false, false]
var _halves: Array[MeshInstance3D] = []
var _across: Array[Interactable] = []
var _buttons: Array[Interactable] = []
var _rooms: Array[Node3D] = []
var _walls: Array[CollisionShape3D] = []
var _voice: Voice


func _ready() -> void:
	QuizSet.join(self, &"quiz_doors")
	remember()
	_voice = Voice.add_to(self, Vector3(0, 1.2, 0.8))
	for i: int in 3:
		var x := (i - 1) * BAY
		for side: float in [-1.0, 1.0]:
			var half := part(_folds(TINTS[i], side), Vector3(x + side * HALF, 0.02, FRONT))
			_halves.append(half)
		var wall := CollisionShape3D.new()
		wall.shape = BoxShape3D.new()
		(wall.shape as BoxShape3D).size = Vector3(HALF * 2.0, TALL, 0.1)
		wall.position = Vector3(x, TALL / 2.0, FRONT)
		add_child(wall)
		_walls.append(wall)
		var number := words(str(i + 1), 0.36, Vector3(x, 2.72, 0.79), QuizSet.CREAM, "bold")
		number.outline_size = 8
		number.outline_modulate = QuizSet.ORANGE
		_across.append(handle("Open curtain " + _word(i), Vector3(HALF * 2.0, 2.1, 0.14), Vector3(x, 1.1, FRONT + 0.05), func(_player: Player) -> void: open(i)))
		cylinder(0.036, 0.03, Vector3(x + BAY / 2.0 - (0.0 if i < 2 else 0.02), 1.12, 0.765), "#ffae3c g1.2").rotation.x = PI / 2.0
		_buttons.append(handle("", Vector3(0.18, 0.3, 0.08), Vector3(x + BAY / 2.0, 1.12, 0.77), _press.bind(i)))
		_rooms.append(pivot(Vector3(x, 0.02, -0.12)))
	for x: float in [-2.7, -0.9, 0.9, 2.7]:
		QuizSet.bulbs(self, QuizSet.along([Vector3(x, 0.15, 0.775), Vector3(x, 0.95, 0.775)] as Array[Vector3], 0.13), Color("#ffd9a0"), 0.055)
		QuizSet.bulbs(self, QuizSet.along([Vector3(x, 1.3, 0.775), Vector3(x, 2.45, 0.775)] as Array[Vector3], 0.13), Color("#ffd9a0"), 0.055)
	QuizSet.bulbs(self, QuizSet.along([Vector3(-2.72, 3.0, 0.8), Vector3(2.75, 3.0, 0.8)] as Array[Vector3], 0.16), Color("#ffd9a0"), 0.065)
	for i: int in 3:
		_furnish(i)
		_show(i, true)


func capture() -> Variant:
	return {"open": _open, "behind": _behind}


func restore(state: Variant) -> void:
	for i: int in 3:
		_open[i] = bool(state.open[i])
		if String(state.behind[i]) in PRIZES:
			_behind[i] = String(state.behind[i])
		_furnish(i)
		_show(i, true)


func is_open(which: int) -> bool:
	return _open[which]


func prize(which: int) -> String:
	return _behind[which]


## Draws a curtain back and returns what is behind it.
func open(which: int) -> String:
	if not _open[which]:
		_open[which] = true
		_show(which)
	return _behind[which]


## Closes one curtain and changes the prize, unless somebody is in there.
func close(which: int) -> bool:
	if not _open[which]:
		return true
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		var at := to_local(player.global_position)
		var sitting := player.seat != null and is_ancestor_of(player.seat)
		if sitting or (absf(at.x - (which - 1) * BAY) < 1.1 and at.z < FRONT + 0.4 and at.z > -1.0 and absf(at.y) < 2.0):
			Captions.say(self, "There is somebody in there.")
			return false
	_open[which] = false
	_show(which)
	var others := PRIZES.filter(func(id: String) -> bool: return not id in _behind)
	_behind[which] = others.pick_random()
	get_tree().create_timer(0.8, false).timeout.connect(_furnish.bind(which))
	return true


func close_all() -> void:
	for i: int in 3:
		close(i)


func _press(_player: Player, which: int) -> void:
	sound("button", _buttons[which].position, -8.0)
	if _open[which]:
		close(which)
	else:
		open(which)


func _word(which: int) -> String:
	return ["one", "two", "three"][which]


func _show(which: int, instant := false) -> void:
	var is_wide: bool = _open[which]
	_across[which].enabled = not is_wide
	_across[which].collision_layer = 0 if is_wide else Interactable.LAYER
	_buttons[which].prompt = ("Close curtain " if is_wide else "Open curtain ") + _word(which)
	_walls[which].set_deferred(&"disabled", is_wide)
	var to := GATHERED if is_wide else 1.0
	if instant:
		_halves[which * 2].scale.x = to
		_halves[which * 2 + 1].scale.x = to
		return
	sound("tv_quiz_curtain", Vector3((which - 1) * BAY, 1.4, FRONT), -6.0)
	var draw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for half: int in 2:
		draw.tween_property(_halves[which * 2 + half], "scale:x", to, 1.0)


## Half a curtain, hanging in folds from its outer edge.
func _folds(material: String, side: float) -> ArrayMesh:
	const STEPS := 72
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	var before := Vector3.ZERO
	var before_way := Vector3.ZERO
	for i: int in STEPS + 1:
		var along := float(i) / STEPS
		var turn := along * TAU * 8.0
		var at := Vector3(-side * along * (HALF + 0.02), 0, sin(turn) * 0.035 + sin(turn * 0.37) * 0.012)
		var way := Vector3(side * cos(turn) * 1.4, 0, 1).normalized()
		if i > 0:
			for facing: float in [1.0, -1.0]:
				var corners: Array[Vector3] = [before, at, at + Vector3.UP * TALL, before + Vector3.UP * TALL]
				var ways: Array[Vector3] = [before_way * facing, way * facing, way * facing, before_way * facing]
				Shapes._quad(tool, corners, ways)
		before = at
		before_way = way
	return tool.commit()


## Puts the prize in its place.
func _furnish(which: int) -> void:
	var stage := _rooms[which]
	for old: Node in stage.get_children():
		old.queue_free()
	match _behind[which]:
		"fondue":
			_pedestal(stage, 0.8)
			_fondue(pivot(Vector3(0, 0.8, 0), stage))
		"armchair":
			var chair := (load("res://game/props/armchair.tscn") as PackedScene).instantiate() as Node3D
			stage.add_child(chair)
			chair.position.z = -0.08
			for node: Node in chair.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				for i: int in mesh.mesh.get_surface_count():
					var cloth := mesh.mesh.surface_get_material(i) as StandardMaterial3D
					if cloth.resource_name.ends_with("pillow"): # New covers. The wood stays as it was.
						cloth = cloth.duplicate()
						cloth.albedo_texture = null
						cloth.albedo_color = QuizSet.MUSTARD
						mesh.set_surface_override_material(i, cloth)
		"plant":
			_pedestal(stage, 0.45)
			var plant := (load("res://game/props/small_plant.tscn") as PackedScene).instantiate() as Node3D
			plant.position.y = 0.45
			stage.add_child(plant)
			handle("Admire the plant", Vector3(0.6, 0.8, 0.6), Vector3(0, 0.8, 0), func(_player: Player) -> void:
				Captions.say(self, "The soil is damp. Somebody has been in."), stage)
		"pedestal":
			_pedestal(stage, 0.95)
			cylinder(0.17, 0.02, Vector3(0, 0.955, 0), "#7a2430 r0.95", stage)
			handle("Look closely", Vector3(0.5, 0.6, 0.5), Vector3(0, 1.0, 0), func(_player: Player) -> void:
				Captions.say(self, ["There is nothing on it, and it has been dusted around.", "The velvet has a dent in it. It is still warm."].pick_random()), stage)
		"luggage":
			_luggage(stage)
		"telephone":
			_pedestal(stage, 0.8)
			_telephone(pivot(Vector3(0, 0.8, 0), stage))
	Blocks.light_from_probes(stage)


func _pedestal(parent: Node3D, height: float) -> void:
	lathe([Vector2(0.01, 0), Vector2(0.3, 0), Vector2(0.3, 0.05), Vector2(0.24, 0.09), Vector2(0.21, 0.14), Vector2(0.21, height - 0.12), Vector2(0.27, height - 0.05), Vector2(0.27, height), Vector2(0.01, height)], Vector3.ZERO, "#e2d8c2 r0.3", parent)
	for y: float in [0.05, height - 0.05]:
		lathe([Vector2(0.27, y - 0.012), Vector2(0.305 if y < 0.1 else 0.28, y - 0.012), Vector2(0.305 if y < 0.1 else 0.28, y + 0.012), Vector2(0.27, y + 0.012)], Vector3.ZERO, "#b08a45 r0.3 m1", parent)


func _fondue(at: Node3D) -> void:
	lathe([Vector2(0.01, 0.0), Vector2(0.17, 0.0), Vector2(0.175, 0.012), Vector2(0.01, 0.014)], Vector3.ZERO, "wood", at)
	lathe([Vector2(0.01, 0.014), Vector2(0.045, 0.014), Vector2(0.045, 0.05), Vector2(0.015, 0.055)], Vector3.ZERO, "#b08a45 r0.3 m1", at)
	ball(0.012, Vector3(0, 0.068, 0), "#ffae3c g2.5", at)
	lathe([Vector2(0.01, 0.105), Vector2(0.09, 0.105), Vector2(0.125, 0.13), Vector2(0.13, 0.19), Vector2(0.12, 0.225), Vector2(0.127, 0.23), Vector2(0.115, 0.232), Vector2(0.11, 0.21), Vector2(0.01, 0.208)], Vector3.ZERO, "#d06a28 r0.25", at)
	cylinder(0.108, 0.004, Vector3(0, 0.211, 0), "#e8c868 r0.35", at)
	for i: int in 3:
		var turn := TAU * i / 3.0
		tube([Vector3(cos(turn) * 0.12, 0.014, sin(turn) * 0.12), Vector3(cos(turn) * 0.1, 0.11, sin(turn) * 0.1)], 0.005, "#b08a45 r0.3 m1", at)
	tube([Vector3(0.12, 0.18, 0), Vector3(0.2, 0.2, 0.0), Vector3(0.27, 0.22, 0.0)], 0.012, "wood", at)
	for i: int in 4:
		var turn := 0.7 + i * 1.3
		var out := Vector3(cos(turn), 0, sin(turn))
		tube([out * 0.05 + Vector3.UP * 0.2, out * 0.21 + Vector3.UP * 0.34], 0.0025, "steel", at)
		tube([out * 0.19 + Vector3.UP * 0.322, out * 0.27 + Vector3.UP * 0.393], 0.007, ["#c9652a r0.6", "#2f6f73 r0.6", "#c79a3a r0.6", "#d9cfb8 r0.75"][i], at)
	handle("Dip a fork", Vector3(0.6, 0.5, 0.6), Vector3(0, 0.25, 0), func(_player: Player) -> void:
		sound("slurp", Vector3.UP, -14.0, 0.8)
		Captions.say(self, ["Gruyere, a little wine. Just right.", "Still hot. There is bread on the fork already.", "It goes down no further than this."].pick_random()), at)


func _luggage(at: Node3D) -> void:
	var y := 0.0
	for size: Vector3 in [Vector3(0.78, 0.24, 0.5), Vector3(0.64, 0.2, 0.42), Vector3(0.44, 0.17, 0.32)]:
		rounded(size, 0.04, Vector3(0, y + size.y / 2.0, 0), "#d06a28 r0.25", at)
		box(Vector3(size.x + 0.006, 0.012, size.z + 0.006), Vector3(0, y + size.y * 0.55, 0), "#b08a45 r0.3 m1", at)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.05, 0.05, 0.012), Vector3(side * size.x * 0.32, y + size.y * 0.55, size.z / 2.0 + 0.004), "#b08a45 r0.3 m1", at)
		tube([Vector3(-0.07, y + size.y * 0.5, size.z / 2.0), Vector3(-0.06, y + size.y * 0.5, size.z / 2.0 + 0.04), Vector3(0.06, y + size.y * 0.5, size.z / 2.0 + 0.04), Vector3(0.07, y + size.y * 0.5, size.z / 2.0)], 0.009, "#14213d r0.25", at)
		y += size.y
	box(Vector3(0.09, 0.002, 0.05), Vector3(0.1, y + 0.002, 0.1), "#e2d8c2 r0.3", at)
	handle("Try a clasp", Vector3(0.8, 0.7, 0.55), Vector3(0, 0.32, 0), func(_player: Player) -> void:
		sound("click", Vector3.UP * 0.5, -8.0, 0.7)
		Captions.say(self, ["Locked, and very full. The tag has your floor on it.", "Locked. Something inside slides to the other end."].pick_random()), at)


func _telephone(at: Node3D) -> void:
	part(Shapes.prism(PackedVector2Array([Vector2(-0.11, 0), Vector2(0.11, 0), Vector2(0.08, 0.1), Vector2(-0.08, 0.1)]), 0.16, Blocks.material("#c03020 r0.25")), Vector3.ZERO, at)
	cylinder(0.05, 0.012, Vector3(0, 0.065, 0.082), "#e2d8c2 r0.3", at).rotation.x = PI / 2.0
	for i: int in 10:
		var turn := i * 0.56 + 0.4
		cylinder(0.007, 0.004, Vector3(cos(turn) * 0.036, 0.065 + sin(turn) * 0.036, 0.09), "#121316 r0.8", at).rotation.x = PI / 2.0
	var receiver := pivot(Vector3(0, 0.125, 0), at)
	rounded(Vector3(0.2, 0.028, 0.035), 0.012, Vector3(0, 0.02, 0), "#c03020 r0.25", receiver)
	for side: float in [-1.0, 1.0]:
		cylinder(0.028, 0.034, Vector3(side * 0.09, 0, 0), "#c03020 r0.25", receiver)
	handle("Answer it", Vector3(0.4, 0.35, 0.35), Vector3(0, 0.12, 0), func(_player: Player) -> void:
		if not _voice.is_speaking():
			sound("click", Vector3.UP, -10.0)
			var lift := create_tween()
			lift.tween_property(receiver, "position:y", 0.24, 0.25)
			lift.tween_interval(4.0)
			lift.tween_property(receiver, "position:y", 0.125, 0.3)
			_voice.speak("tv_quiz/phone"), at)
