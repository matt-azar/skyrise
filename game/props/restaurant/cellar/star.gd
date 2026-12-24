class_name RestCellarStar
extends Prop
## The Guide's two stars on a plaque, and a frame kept ready for the third.

const PLACES: Array[Vector3] = [Vector3(-0.24, 0, 0.022), Vector3(0, 0, 0.022), Vector3(0.24, 0, 0.022)]

var _third: Node3D
var _outline: Node3D


func _ready() -> void:
	for i: int in 3:
		var root := pivot(PLACES[i])
		var points := PackedVector2Array()
		for corner: int in 10:
			points.append(Vector2.UP.rotated(corner * PI / 5.0 + PI) * (0.082 if corner % 2 == 0 else 0.036))
		part(Shapes.prism(points, 0.016, Blocks.material("#d0a24a r0.22 m0.9")), Vector3.ZERO, root)
		if i == 2:
			_third = root
	_third.visible = false
	_outline = pivot(PLACES[2] - Vector3(0, 0, 0.008))
	for corner: int in 10: # Where it will go, in pencil.
		var a := Vector2.UP.rotated(corner * PI / 5.0 + PI) * (0.082 if corner % 2 == 0 else 0.036)
		var b := Vector2.UP.rotated((corner + 1) * PI / 5.0 + PI) * (0.036 if corner % 2 == 0 else 0.082)
		var from := a.lerp(b, 0.2)
		var to := a.lerp(b, 0.8)
		tube([Vector3(from.x, from.y, 0), Vector3(to.x, to.y, 0)] as Array[Vector3], 0.0016, "#d9ceb0 r0.9", _outline)
	handle("Look at the stars", Vector3(0.8, 0.36, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		if _third.visible:
			sound("hotel_silver", PLACES[2], -14.0, 1.4)
			Captions.say(self, "Three. The last one is a little warm.")
		else:
			Captions.say(self, "Two stars, polished daily, and a space. The space is polished, too."))
	var home := Personne.of(self)
	if home != null:
		home.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"star":
				_hang())
		FloorManager.when_complete(_hang)


func _hang() -> void:
	var home := Personne.of(self)
	if home != null and home.has_star():
		home.when_unseen(self, PLACES[2], func() -> void:
			_third.visible = true
			_outline.visible = false)


func has_third() -> bool:
	return _third.visible
