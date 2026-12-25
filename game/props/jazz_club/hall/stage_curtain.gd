class_name LullHallCurtain
extends Prop
## The main curtain, just behind the proscenium. The rope beside the stage draws it.

const GROUP := &"jazz_hall_curtain"
const SECONDS := 2.8
const GATHERED := 0.5

@export var wide := 7.0
@export var high := 3.7

var is_open := true

var _sides: Array[MeshInstance3D] = []
var _part := 1.0
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var cloth := LullHallCloth.sheet(high, 16, 0.06)
	for i: int in 2:
		_sides.append(part(cloth if i == 0 else LullHallDrapes.turned(cloth), Vector3((-0.5 if i == 0 else 0.5) * wide, high, 0)))
	# A short heading that never moves, in swags.
	for i: int in 7:
		var x := (i - 3) * wide / 7.0
		for k: int in 4:
			var path: Array[Vector3] = []
			for step: int in 9:
				var along := step / 8.0 * 2.0 - 1.0
				path.append(Vector3(x + along * wide / 14.0, high - 0.02 - (1.0 - along * along) * (0.1 + k * 0.1), 0.11 + 0.02 * k))
			tube(path, 0.055, "jazz_hall_velvet_loose" if k < 3 else "#c77a55 r0.45 m0.6")
	_show(1.0)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_show(1.0 if is_open else 0.0)


func pull() -> void:
	is_open = not is_open
	sound("hotel_curtain", Vector3(0, 2.4, 0), -3.0, 0.8)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_show, _part, 1.0 if is_open else 0.0, SECONDS)
	var club := Lull.of(self)
	if club != null:
		club.tell(&"curtain", {"open": is_open})


## 1 is open, 0 is drawn across.
func _show(open: float) -> void:
	_part = open
	for side: MeshInstance3D in _sides:
		side.scale.x = lerpf(wide / 2.0 + 0.05, GATHERED, open)
		side.scale.z = lerpf(1.0, 1.5, open)
