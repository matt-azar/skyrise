class_name LullCameraFinishing
extends Prop
## The finishing table: a guillotine that trims a print, bottles that change its color, and
## a small press that sets it in one of the club's folders. The still parts of the
## table are the prop's boxes. The front is +Z.

const TOP := 0.78
const BOARD := Vector3(-0.5, TOP + 0.024, 0.0)
const BATH := Vector3(0.0, TOP + 0.016, 0.02)
const PRESS := Vector3(0.52, TOP, 0.0)
const TONES: Array[String] = ["Plain black again.", "Sepia. It looks older already.", "Blue. Suits the room."]

var _blade: Node3D
var _lever: Node3D
var _plate: Node3D
var _lying: Node3D
var _busy := false
var _album: LullCameraAlbum


func _ready() -> void:
	var board := pivot(BOARD)
	rounded(Vector3(0.36, 0.022, 0.32), 0.004, Vector3(0, -0.012, 0), LullCameraKit.OAK, board)
	for i: int in 11:
		box(Vector3(0.0008, 0.0006, 0.3), Vector3(-0.15 + i * 0.03, -0.0004, 0), "#3a2a1c r0.8", board)
		if i < 10:
			box(Vector3(0.34, 0.0006, 0.0008), Vector3(0, -0.0004, -0.14 + i * 0.03), "#3a2a1c r0.8", board)
	rounded(Vector3(0.36, 0.012, 0.014), 0.002, Vector3(0, 0.004, -0.152), "#b8924e r0.32 m0.9", board)
	box(Vector3(0.004, 0.02, 0.32), Vector3(0.18, -0.008, 0), LullCameraKit.STEEL, board)
	LullCameraKit.merge(board)
	_blade = pivot(BOARD + Vector3(0.186, 0.004, -0.15))
	part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.3, 0.0), Vector2(0.33, 0.02), Vector2(0.32, 0.036), Vector2(0.16, 0.03), Vector2(0, 0.036)]), 0.003, Blocks.material(LullCameraKit.STEEL)), Vector3.ZERO, _blade).rotation.y = -PI / 2.0
	cylinder(0.011, 0.11, Vector3(0, 0.03, 0.37), "#1b1a1d r0.35", _blade).rotation.x = PI / 2.0
	_blade.rotation.x = -0.75
	# Three little bottles and a saucer for toning.
	var bottles := pivot(BATH)
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.125, 0.024), Vector2(0.13, 0.024), Vector2(0.065, -0.006), Vector2(0, -0.006)], Vector3(0, -0.01, 0.05), "#e9ece8 r0.3", bottles)
	for i: int in 3:
		var at := Vector3((i - 1) * 0.075, -0.016, -0.15)
		lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.028, 0.004), Vector2(0.028, 0.06), Vector2(0.012, 0.078), Vector2(0.012, 0.09), Vector2(0, 0.09)], at, ["#1d1a1c r0.1", "#6b3a16 r0.1", "#1d3a5e r0.1"][i], bottles)
		cylinder(0.0145, 0.018, at + Vector3(0, 0.097, 0), "#1b1613 r0.5", bottles)
		box(Vector3(0.036, 0.03, 0.001), at + Vector3(0, 0.034, 0.0282), "#e6dabd r0.9", bottles)
		words(["BLACK", "SEPIA", "BLUE"][i], 0.0085, at + Vector3(0, 0.034, 0.0292), Color("#1b1613"), "typed", bottles)
	LullCameraKit.merge(bottles)
	# The folder press: a base, an arch, and a lever that brings a heated plate down.
	var frame := pivot(PRESS)
	rounded(Vector3(0.36, 0.035, 0.32), 0.008, Vector3(0, 0.0175, 0), "#1b1a1d r0.35", frame)
	box(Vector3(0.31, 0.004, 0.265), Vector3(0, 0.037, 0.0), "#8a4330 r0.8", frame)
	tube([Vector3(0, 0.02, -0.15), Vector3(0, 0.2, -0.16), Vector3(0, 0.27, -0.11), Vector3(0, 0.275, 0.0)], 0.022, "#1b1a1d r0.35", frame)
	cylinder(0.034, 0.07, Vector3(0, 0.265, 0.0), "#1b1a1d r0.35", frame)
	LullCameraKit.merge(frame)
	_plate = pivot(PRESS + Vector3(0, 0.2, 0))
	rounded(Vector3(0.3, 0.02, 0.25), 0.005, Vector3.ZERO, "#c77a55 r0.3 m0.9", _plate)
	cylinder(0.012, 0.12, Vector3(0, 0.06, 0), LullCameraKit.NICKEL, _plate)
	_lever = pivot(PRESS + Vector3(0.0, 0.285, 0.0))
	tube([Vector3(0, 0, 0), Vector3(0.1, 0.03, 0.0), Vector3(0.24, 0.1, 0.0)], 0.008, LullCameraKit.NICKEL, _lever)
	ball(0.022, Vector3(0.25, 0.105, 0), "#8a2a20 r0.3", _lever)
	# A stack of folders waiting beside it.
	for i: int in 9:
		rounded(Vector3(LullCameraPhoto.FOLDER.y, 0.0045, LullCameraPhoto.FOLDER.x), 0.0014, Vector3(0.24 + 0.002 * sin(i * 2.0), TOP + 0.003 + i * 0.005, -0.17 + 0.003 * cos(i * 3.0)), LullCameraPhoto.CARD).rotation.y = 0.02 * sin(i * 1.7)
	_lying = pivot(Vector3.ZERO)
	handle("Trim a print", Vector3(0.42, 0.26, 0.4), BOARD + Vector3(0, 0.1, 0), func(by: Player) -> void: _work(by, trim))
	handle("Tone a print", Vector3(0.28, 0.2, 0.36), BATH + Vector3(0, 0.07, -0.02), func(by: Player) -> void: _work(by, tone))
	handle("Set a print in a folder", Vector3(0.42, 0.36, 0.4), PRESS + Vector3(0, 0.18, 0), func(by: Player) -> void: _work(by, mount))
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			_album = LullCameraAlbum.of(self))


func _work(by: Player, action: Callable) -> void:
	if _busy or _album == null:
		return
	var print_ := _album.in_hand()
	if print_.is_empty():
		Captions.say(self, "Bring a print. They dry on the line in the darkroom." if action != tone else "Black, sepia and blue. For a print that is dry.")
		return
	if bool(print_.wet):
		Captions.say(self, "Still wet. Peg it on the line first.")
		return
	action.call(by, print_)


func trim(by: Player, print_: Dictionary) -> void:
	if bool(print_.folder) or bool(print_.trimmed):
		Captions.say(self, "It is trimmed already.")
		return
	_put_down(by, print_, BOARD + Vector3(0.02, 0.002, 0.02))
	for i: int in 2:
		var tween := create_tween()
		tween.tween_property(_blade, ^"rotation:x", 0.02, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(_blade, ^"rotation:x", -0.75, 0.4).set_trans(Tween.TRANS_SINE)
		sound("jazz_camera_trim", BOARD, -6.0, 1.0 + i * 0.05)
		await tween.finished
		if i == 0:
			create_tween().tween_property(_lying, ^"rotation:y", PI, 0.3).set_trans(Tween.TRANS_SINE)
			await get_tree().create_timer(0.32, false).timeout
	print_["trimmed"] = true
	_pick_up(by, print_, "Square, with a clean white edge.")


func tone(by: Player, print_: Dictionary) -> void:
	if bool(print_.folder):
		Captions.say(self, "Take it out of its folder first. The press does that too.")
		return
	_put_down(by, print_, BATH + Vector3(0, 0.03, 0.05))
	sound("hotel_slosh", BATH, -14.0, 1.4)
	await get_tree().create_timer(0.9, false).timeout
	print_["tone"] = (int(print_.get("tone", 0)) + 1) % 3
	_pick_up(by, print_, TONES[int(print_.tone)])


func mount(by: Player, print_: Dictionary) -> void:
	if bool(print_.folder):
		print_["folder"] = false
		sound("page", PRESS, -8.0)
		_pick_up(by, print_, "Out of its folder.")
		return
	if not bool(print_.trimmed):
		Captions.say(self, "It has to be trimmed to fit.")
		return
	_put_down(by, print_, PRESS + Vector3(0, 0.043, 0))
	var tween := create_tween()
	tween.tween_property(_lever, ^"rotation:z", -0.55, 0.4).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_plate, ^"position:y", PRESS.y + 0.058, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: sound("jazz_camera_press", PRESS, -8.0))
	tween.tween_interval(0.5)
	tween.tween_property(_lever, ^"rotation:z", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_plate, ^"position:y", PRESS.y + 0.2, 0.45).set_trans(Tween.TRANS_SINE)
	await tween.finished
	print_["folder"] = true
	_pick_up(by, print_, "One dollar, folder included.")


func _put_down(by: Player, print_: Dictionary, at: Vector3) -> void:
	_busy = true
	_album.take_from(by, "table")
	_lying.position = at
	_lying.rotation = Vector3.ZERO
	var paper := LullCameraPhoto.sheet(_album, print_)
	paper.rotation.x = -PI / 2.0
	_lying.add_child(paper)
	sound("page", at, -12.0)


func _pick_up(by: Player, print_: Dictionary, line: String) -> void:
	for old: Node in _lying.get_children():
		old.queue_free()
	_busy = false
	if not is_instance_valid(by) or not is_inside_tree():
		return
	if Hands.of(by).item != null and _album.in_hand().is_empty(): # They picked something else up meanwhile.
		_album.move(print_, "basket")
		Captions.say(self, "Your print is in the basket.")
		return
	if not _album.in_hand().is_empty():
		Hands.of(by).discard()
	_album.give(by, print_)
	Captions.say(self, line)
