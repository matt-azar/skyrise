extends Prop
## Bulbs on a wire between two hooks, on one of the switches in Wendell's workshop.
## The first hook is the origin. The switches are kept in Pier.memory["circuits"].

@export var to := Vector3(4, 0, 0)
@export var sag := 0.32
@export var circuit := ""

var _bulbs: PierBulbs
var _tween: Tween


func _ready() -> void:
	var path: Array[Vector3] = []
	for i: int in 13:
		var t := i / 12.0
		path.append(to * t + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	tube(path, 0.006, "#1d1a18 r0.8").visibility_range_end = 15.0
	var places := PackedVector3Array()
	for i: int in path.size() - 1:
		places.append(path[i].lerp(path[i + 1], 0.5) + Vector3.DOWN * 0.035)
	_bulbs = PierBulbs.at(self, places, Color("ffbe6e"), 0.0, 0.03)
	var pier := Pier.of(self)
	if pier == null or circuit.is_empty():
		return
	pier.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"switched" and about.id == circuit:
			_light(bool(about.on)))
	pier.restored.connect(func() -> void: _bulbs.dim(1.0 if is_on(self, circuit) else 0.0))
	_bulbs.dim(1.0 if is_on(self, circuit) else 0.0)


static func is_on(from: Node, id: String) -> bool:
	var pier := Pier.of(from)
	return pier == null or bool((pier.memory.get("circuits", {}) as Dictionary).get(id, true))


## Old filaments: they take a moment, either way.
func _light(on: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if on:
		for level: float in [0.5, 0.1, 0.7]:
			_tween.tween_method(_bulbs.dim, level, level * 0.8, 0.07)
	_tween.tween_method(_bulbs.dim, 0.0 if on else 1.0, 1.0 if on else 0.0, 0.35)
