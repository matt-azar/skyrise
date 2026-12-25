extends Prop
## Six frames. The shop's own samples hang in them until somebody brings
## something better. What is hung here stays.

const Photos := preload("res://game/props/mall/west16/photos.gd")
const SAMPLES: Array[int] = [9, 11, 6, 1, 4, 10]
const PAPER := Vector2(0.6, 0.45)
const STEP := 0.84

var hung: Array = [null, null, null, null, null, null] # What the player hung, as a look.

var _sheets: Array[ShaderMaterial] = []
var _handles: Array[Interactable] = []
var _check := 0.0


func _ready() -> void:
	remember()
	for i: int in SAMPLES.size():
		var quad := QuadMesh.new()
		quad.size = PAPER
		var sheet := Photos.paper()
		quad.material = sheet
		_sheets.append(sheet)
		part(quad, Vector3(_x(i), 1.75, 0.03))
		_handles.append(handle("", Vector3(PAPER.x + 0.06, PAPER.y + 0.06, 0.08), Vector3(_x(i), 1.75, 0.03), _on_frame.bind(i)))
	_show()


func capture() -> Variant:
	return hung


func restore(state: Variant) -> void:
	hung = state
	_show()


func _on_frame(player: Player, i: int) -> void:
	var held := Hands.of(player).item
	if held != null and held.id == Photos.HELD:
		var print_: Dictionary = held.data["print"]
		Photos.store(print_.image, "wall_%d" % i)
		hung[i] = Photos.look_of(print_)
		Hands.of(player).discard()
		sound("mall_tape_clunk", Vector3(_x(i), 1.75, 0.05), -8.0, 1.2)
		_show()
	elif hung[i] != null:
		var image := Photos.stored("wall_%d" % i)
		if image != null:
			Hands.of(player).take(Photos.held(Photos.with_look(image, hung[i])))
		hung[i] = null
		sound("page", Vector3(_x(i), 1.75, 0.05), -8.0)
		_show()
	else:
		Captions.say(self, "A sample print. You can hang your own here.")


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.3
	var carrying := Hands.has(self, Photos.HELD)
	for i: int in _handles.size():
		_handles[i].prompt = "Hang your picture here" if carrying else ("Take it down" if hung[i] != null else "Look at the picture")


func _show() -> void:
	for i: int in _sheets.size():
		var image: Image = Photos.stored("wall_%d" % i) if hung[i] != null else null
		if image == null:
			hung[i] = null
			Photos.put_stock(_sheets[i], SAMPLES[i])
		else:
			Photos.put_on(_sheets[i], Photos.with_look(image, hung[i]))


func _x(i: int) -> float:
	return (i - (SAMPLES.size() - 1) / 2.0) * STEP
