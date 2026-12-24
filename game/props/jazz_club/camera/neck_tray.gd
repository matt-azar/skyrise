class_name LullCameraTray
extends Prop
## The tray Birdie wears round her neck to sell pictures at the tables: folders, spare
## bulbs and a dish for coins. Carried through the hall, it sells by itself when nobody
## is looking down at it. The origin is on the wall hook it hangs from.

const FOLDERS := 8
const PATIENCE := 12.0

var sold := 0
var away := false

var _hung: Node3D
var _handle: Interactable
var _held: Held
var _looks := false
var _since := 0.0


func _ready() -> void:
	remember()
	LullCameraKit.rod(self, [Vector3(0, 0, 0), Vector3(0, 0, 0.05), Vector3(0, 0.02, 0.06)], 0.005, "#b8924e r0.32 m0.9")
	_hung = pivot(Vector3(0, -0.42, 0.035))
	_hung.rotation.x = PI / 2.0
	_handle = handle("Take the tray", Vector3(0.5, 0.75, 0.16), Vector3(0, -0.33, 0.08), _take)
	_show()
	set_process(false)


func capture() -> Variant:
	return sold


func restore(state: Variant) -> void:
	sold = int(state)
	_show()


func _tray(home: Node3D) -> void:
	for old: Node in home.get_children():
		old.queue_free()
	var box_ := pivot(Vector3.ZERO, home)
	LullCameraKit.block(box_, Vector3(0.46, 0.008, 0.32), Vector3(0, 0.004, 0), "#18203f r0.6")
	for s: float in [-1.0, 1.0]:
		LullCameraKit.block(box_, Vector3(0.46, 0.05, 0.008), Vector3(0, 0.025, s * 0.16), "#c77a55 r0.35 m0.7")
		LullCameraKit.block(box_, Vector3(0.008, 0.05, 0.32), Vector3(s * 0.228, 0.025, 0), "#c77a55 r0.35 m0.7")
	LullCameraKit.block(box_, Vector3(0.006, 0.04, 0.31), Vector3(0.09, 0.02, 0), "#e6dabd r0.7")
	LullCameraKit.rod(box_, [Vector3(-0.225, 0.045, 0.0), Vector3(-0.2, 0.12, 0.2), Vector3(-0.08, 0.16, 0.42), Vector3(0.08, 0.16, 0.42), Vector3(0.2, 0.12, 0.2), Vector3(0.225, 0.045, 0.0)], 0.006, "#8a4330 r0.6")
	for i: int in maxi(FOLDERS - sold % (FOLDERS + 1), 0):
		LullCameraKit.block(box_, Vector3(0.245, 0.0045, 0.29), Vector3(-0.07 + sin(i * 2.0) * 0.003, 0.011 + i * 0.005, 0), LullCameraPhoto.CARD, 0.0014).rotation.y = sin(i * 1.3) * 0.02
	for i: int in 6:
		LullCameraKit.add(box_, Shapes.sphere(Vector3(0.026, 0.038, 0.026), Blocks.material("#e8eef4 r0.1"), 10), Vector3(0.125 + (i % 3) * 0.034, 0.03, -0.12 + (i / 3) * 0.036))
	LullCameraKit.add(box_, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.046, 0.018), Vector2(0.043, 0.018), Vector2(0.028, 0.004), Vector2(0, 0.004)]), Blocks.material("#c9c8c4 r0.25 m1")), Vector3(0.16, 0.008, 0.08))
	for i: int in mini(sold, 14):
		LullCameraKit.add(box_, Blocks.cylinder_mesh(Vector3(0.024, 0.0018, 0.024), "#d8d6d0 r0.3 m1"), Vector3(0.16 + sin(i * 2.4) * 0.014, 0.0135 + i * 0.0014, 0.08 + cos(i * 2.4) * 0.014), Vector3(sin(i) * 0.1, 0, cos(i) * 0.1))
	LullCameraKit.merge(box_)
	var crest := pivot(Vector3(0, 0.0255, 0.1645), home)
	LullCameraKit.words(crest, "PICTURES  $1", 0.026, Vector3.ZERO, Color("#18203f"), "deco")
	if sold % (FOLDERS + 1) < FOLDERS:
		var top := pivot(Vector3(-0.07, 0.0145 + (FOLDERS - sold % (FOLDERS + 1) - 1) * 0.005, 0), home)
		top.rotation.x = -PI / 2.0
		LullCameraPhoto.add_crest(top, 1.0)


func _show() -> void:
	_hung.visible = not away
	_tray(_hung)


func _take(by: Player) -> void:
	if away:
		if is_instance_valid(_held) and Hands.of(by).item == _held:
			Hands.of(by).discard()
			_return()
		return
	_held = Held.new(&"lull_neck_tray", "Picture tray", Vector3(0.46, 0.06, 0.32))
	_tray(_held)
	_held.pose = _low()
	_held.verb = "Look it over"
	_held.on_use = _look
	_held.tree_exited.connect(func() -> void: _check.call_deferred())
	away = true
	_looks = false
	_show()
	_handle.prompt = "Hang the tray up"
	Hands.of(by).take(_held)
	set_process(true)
	Captions.say(self, "Work the tables. Pictures are a dollar.")


func _low() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0.08, 0, 0)), Vector3(0, -0.5, -0.4))


func _look(by: Player) -> void:
	_looks = not _looks
	if _looks and _since > PATIENCE:
		_since = 0.0
		sold += 1
		_tray(_held)
		Sounds.play(by, "jazz_camera_coin", Vector3(0, 1.1, 0), -12.0)
	_held.pose = Transform3D(Basis.from_euler(Vector3(0.75, 0, 0)), Vector3(0, -0.24, -0.42)) if _looks else _low()
	_held.create_tween().tween_property(_held, ^"transform", _held.pose, 0.25).set_trans(Tween.TRANS_SINE)
	_held.verb = "Look up" if _looks else "Look it over"
	Hands.of(by).describe()


## Time counts only in the hall, with the player's eyes elsewhere.
func _process(delta: float) -> void:
	var club := Lull.of(self)
	if club != null and not _looks and club.player_place() == "hall":
		_since += delta


func _check() -> void:
	if is_inside_tree() and (not is_instance_valid(_held) or _held.is_queued_for_deletion()):
		_return()


func _return() -> void:
	away = false
	set_process(false)
	_handle.prompt = "Take the tray"
	_show()
