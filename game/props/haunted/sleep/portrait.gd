class_name HauntedSleepPortrait
extends HauntedSleep
## A portrait in a heavy frame. The origin is its middle, on the wall. One that
## is turned to the wall can be turned round, and turns back when nobody looks.

@export_file("*.jpg") var texture := ""
@export var width := 0.5
@export var height := 0.7
## On the brass plate, and in chalk on the back.
@export var title := ""
@export var lines: PackedStringArray = []
@export var turned := false
## A real mirror in the frame instead of a picture.
@export var mirror := false

var faces_out := true

var _hung: Node3D
var _handle: Interactable
var _looks := 0
var _tween: Tween


func _ready() -> void:
	remember()
	_hung = pivot(Vector3(0, 0, 0.03))
	var frame := pivot(Vector3.ZERO, _hung)
	for row: Array in [[0.03, 0.044, 0.03, "haunted_wood"], [0.008, 0.012, 0.042, "haunted_brass"], [0.055, 0.02, 0.02, "haunted_brass"]]:
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(width + 2.0 * float(row[0]) + float(row[1]), row[1], row[2]), 0.005, Vector3(0, side * (height / 2.0 + float(row[0])), 0), row[3], frame)
			rounded(Vector3(row[1], height + 2.0 * float(row[0]) + float(row[1]), row[2]), 0.005, Vector3(side * (width / 2.0 + float(row[0])), 0, 0), row[3], frame)
	box(Vector3(width, height, 0.006), Vector3(0, 0, -0.008), "#8a7452 r0.95", frame)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.03, height, 0.006), Vector3(side * width * 0.3, 0, -0.013), "#6a5236 r0.9", frame)
	fuse(frame)
	if mirror:
		var glass := HotelBallMirror.new()
		glass.wide = width
		glass.high = height
		glass.reach = 2.2
		glass.position.z = 0.004
		_hung.add_child(glass)
	else:
		drawn(texture, Vector2(width, height), Vector3(0, 0, 0.003), _hung)
	if turned:
		var chalk := words(title, 0.034, Vector3(0, 0.03, -0.018), Color("e8e0cc"), "hand", _hung)
		chalk.rotation.y = PI
		chalk.width = 420
		chalk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		HauntedHouse.behind_back(self, 9.0, Vector3(0, 0, 0.05), func() -> void:
			if faces_out and not is_close(1.4):
				_turn(false, true))
	elif not title.is_empty():
		var wide := maxf(0.16, title.length() * 0.0105 + 0.04)
		box(Vector3(wide, 0.04, 0.006), Vector3(0, -height / 2.0 - 0.115, 0.004), "haunted_brass")
		words(title, 0.021, Vector3(0, -height / 2.0 - 0.115, 0.008), Color("17110a"), "serif")
	_handle = handle("", Vector3(width + 0.1, height + 0.1, 0.06), Vector3(0, 0, 0.05), _on_used)
	_turn(not turned, true)


func capture() -> Variant:
	return faces_out


func restore(state: Variant) -> void:
	_turn(bool(state), true)


func _on_used(_player: Player) -> void:
	if turned and not faces_out:
		_turn(true)
	elif turned and _looks > 1:
		_turn(false)
		_looks = 0
		return
	if not lines.is_empty():
		Captions.say(self, lines[mini(_looks, lines.size() - 1)])
	_looks += 1


func _turn(now: bool, instant := false) -> void:
	faces_out = now
	_handle.prompt = "Look at the portrait" if now else "Turn the portrait round"
	var angle := 0.0 if now else PI
	if instant:
		_hung.rotation.y = angle
		return
	sound("hotel_slide", Vector3.ZERO, -16.0, 0.9)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_hung, "position:z", width / 2.0 + 0.1, 0.25)
	_tween.tween_property(_hung, "rotation:y", angle, 0.6)
	_tween.tween_property(_hung, "position:z", 0.03, 0.25)
