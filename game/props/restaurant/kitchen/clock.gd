extends Prop
## The kitchen clock. It is five minutes to eight, and the hand would like to go on, but
## nobody has come. When the whole menu has been served it strikes.

var _hour: Node3D
var _minute: Node3D
var _time := 0.0


func _ready() -> void:
	part(RestKitchen.join([[RestKitchen.turned([0.24, 0, 0.26, 0.01, 0.26, 0.05, 0.235, 0.065, 0.225, 0.05, 0.22, 0.03, 0, 0.03], RestKitchen.DARK, 40), RestKitchen.turn(Vector3(90, 0, 0))], [Blocks.cylinder_mesh(Vector3(0.45, 0.004, 0.45), "#f3ecd8 r0.5"), RestKitchen.turn(Vector3(90, 0, 0), Vector3(0, 0, 0.032))]]), Vector3.ZERO)
	for i: int in 12:
		var way := Vector3(sin(i * TAU / 12.0), cos(i * TAU / 12.0), 0)
		words(["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"][i], 0.042, way * 0.178 + Vector3(0, 0, 0.036), Color("1d1a18"), "serif_bold").rotation.z = -i * TAU / 12.0
	words("PERSONNE", 0.026, Vector3(0, 0.075, 0.036), Color("14565c"), "deco")
	_hour = pivot(Vector3(0, 0, 0.041))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.007, -0.025), Vector2(0.007, -0.025), Vector2(0.006, 0.07), Vector2(0.016, 0.09), Vector2(0, 0.12), Vector2(-0.016, 0.09), Vector2(-0.006, 0.07)]), 0.003, Blocks.material(RestKitchen.IRON)), Vector3.ZERO, _hour)
	_minute = pivot(Vector3(0, 0, 0.046))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.006, -0.035), Vector2(0.006, -0.035), Vector2(0.003, 0.2), Vector2(-0.003, 0.2)]), 0.003, Blocks.material(RestKitchen.IRON)), Vector3.ZERO, _minute)
	ball(0.012, Vector3(0, 0, 0.048), RestKitchen.BRASS)
	FloorManager.when_complete(func() -> void:
		var restaurant := Personne.of(self)
		if restaurant != null:
			restaurant.restored.connect(_show.bind(0.0))
			restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
				if what == &"star":
					sound("hotel_strike", Vector3.ZERO, -6.0)
					_show(0.0))
		_show(0.0))
	RestKitchen.rest_when_far(self, 9.0)
	Blocks.light_from_probes(self)
	_show(0.0)


func _show(push: float) -> void:
	var restaurant := Personne.of(self)
	var late := restaurant != null and restaurant.is_restored and restaurant.has_star()
	var minutes := 480.0 if late else 475.0 + push
	_hour.rotation.z = -TAU * minutes / 720.0
	_minute.rotation.z = -TAU * minutes / 60.0


func _process(delta: float) -> void:
	var before := int(_time)
	_time += delta
	if int(_time) != before:
		sound("clock_tick", Vector3.ZERO, -26.0)
	var beat := fmod(_time, 1.0) # It leans forward on every second, and thinks better of it.
	_show(0.35 * exp(-beat * 7.0) * sin(beat * 26.0))
