extends Prop
## A spring scale from Houston. It still counts in kilograms, and is wrong by a factor of six.

const PAN := Vector3(0, 0.185, 0.03)
const FULL := 2.0 # Kilograms all the way round.

var _rocks: MoonLabRocks
var _needle: Node3D
var _pan: Node3D
var _on := ""
var _shown: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	_pan = pivot(PAN)
	part(MoonLabParts.of("scale", "Pan"), Vector3.ZERO, _pan)
	_needle = pivot(Vector3(0, 0.25, -0.06))
	box(Vector3(0.004, 0.105, 0.0015), Vector3(0, 0.034, 0), "#c22a1a r0.5", _needle)
	cylinder(0.009, 0.004, Vector3.ZERO, "#2a2d2e r0.5", _needle).rotation.x = PI / 2.0
	_handle = handle("Weigh a rock", Vector3(0.32, 0.42, 0.34), Vector3(0, 0.24, 0), _use)
	FloorManager.when_complete(func() -> void:
		_rocks = MoonLabRocks.of(self)
		if _rocks != null:
			_rocks.hands_changed.connect(_describe)
			_rocks.changed.connect(_check))


func _describe() -> void:
	_handle.prompt = "Take the rock off the scale" if not _on.is_empty() else ("Weigh a rock" if _rocks.carried().is_empty() else "Weigh the rock")


func _use(player: Player) -> void:
	if _rocks == null:
		return
	if not _on.is_empty():
		var id := _on
		if _rocks.give(player, id):
			_set_on("")
		return
	var has := _rocks.carried()
	if has.is_empty():
		_swing(0.35)
		sound("clink", PAN, -14.0)
		Captions.say(self, "Bring a rock to weigh.")
		return
	_rocks.take_from(player, has[0])
	_set_on(has[0])
	_rocks.put(has[0], "scale")
	sound("scale_drop", PAN, -10.0)
	var kg := float(_rocks.kinds[_on].kg)
	Captions.say(self, "The scale reads %d grams. The mass is %.1f kilograms." % [roundi(kg * 1000.0 * MoonBase.GRAVITY / 9.81 / 5.0) * 5, kg])


## Someone may tidy it away onto the table.
func _check() -> void:
	if not _on.is_empty() and _rocks.where[_on] != "scale":
		_set_on("")


func _set_on(id: String) -> void:
	_on = id
	if _shown != null:
		_shown.queue_free()
		_shown = null
	if not id.is_empty():
		_shown = _rocks.model(id)
		_shown.scale = Vector3.ONE * 0.85
		_pan.add_child(_shown)
	_swing(0.0 if id.is_empty() else float(_rocks.kinds[id].kg) * MoonBase.GRAVITY / 9.81)
	_describe()


## The needle goes past, comes back and settles. A sixth of the weight, but all of the swing.
func _swing(weight: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var goal := -TAU * weight / FULL
	if _on.is_empty() and weight > 0.0:
		_tween.tween_property(_needle, ^"rotation:z", goal, 0.15)
		goal = 0.0
	_tween.set_parallel().tween_property(_needle, ^"rotation:z", goal, 2.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_pan, ^"position:y", PAN.y - minf(weight, FULL) * 0.02, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
