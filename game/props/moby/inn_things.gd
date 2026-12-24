class_name MobyInnThings
extends Prop
## Shapes put about the inn from the floor's data, to look along or to touch.
##
## `things` have a "model", "at", "turn" and maybe a "tint", "scale" or the "cell"
## of an engraving. With `stops` it is looked along from place to place, each
## with an "eye", a "focus" and something to "say". Otherwise `say` holds
## remarks, one for each use.

@export var things: Array = []
@export var stops: Array = []
@export var say: Array = []
@export var look := ""
## Size and middle of the space to point at.
@export var hit: Array = []
## How long a rail of pegs to hang the things from.
@export var rail := 0.0

var stop := 0

var _station: PropStation
var _tween: Tween


func _ready() -> void:
	for thing: Dictionary in things:
		var node := MobyInnParts.add(self, thing.model, _vector(thing.at), null, thing.get("tint", "#ffffff"))
		node.rotation_degrees = _vector(thing.turn)
		node.scale = Vector3.ONE * float(thing.get("scale", 1.0))
		if thing.has("cell"):
			node.material_override = MobyInnParts.engraved(int(thing.cell))
		if rail > 0.0:
			var peg := cylinder(0.011, 0.1, _vector(thing.at) + Vector3(0, 0.02, 0.03), "#4a3524 r0.75")
			peg.rotation.x = PI / 2.0 - 0.25
	if rail > 0.0:
		box(Vector3(rail, 0.09, 0.022), Vector3(0, 1.85, 0.011), "moby_beam_loose")
	if hit.is_empty():
		return
	if stops.is_empty():
		handle(look, _vector(hit[0]), _vector(hit[1]), _on_touched)
		return
	_station = station(look, "[A] [D]  Look along      [Esc]  Step back", _vector(hit[0]), _vector(hit[1]), _vector(stops[0].eye), _vector(stops[0].focus))
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void: _go(0, true))
	_station.finished.connect(func() -> void: Captions.hush(self))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right") or event.is_action_pressed(&"interact"):
			_go(stop + 1)
		elif event.is_action_pressed(&"left"):
			_go(stop - 1))


func _go(to: int, instant := false) -> void:
	stop = posmod(to, stops.size())
	var at: Dictionary = stops[stop]
	var eye := _vector(at.eye)
	var there := Transform3D(Basis.looking_at(_vector(at.focus) - eye), eye - _station.position)
	if _tween != null:
		_tween.kill()
	if instant:
		_station.view.transform = there
	else:
		var from := _station.view.transform
		_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_tween.tween_method(func(part: float) -> void: _station.view.transform = from.interpolate_with(there, part), 0.0, 1.0, 0.6)
	Captions.say(self, String(at.say))


func _on_touched(_player: Player) -> void:
	Captions.say(self, String(say[stop % say.size()]))
	stop += 1
	sound("hotel_sheets", _vector(hit[1]), -14.0, 0.8)


static func _vector(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])
