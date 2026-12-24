class_name RestFoyerPlaque
extends Prop
## The Guide's brass plaque. It has two stars and the holes for a third. When every course
## has been served, the third is there the next time anybody looks, with a letter under it
## that is addressed to nobody.

const BRASS := "#8a6c34 r0.4 m0.85"
const STAR_AT := Vector3(0, 1.68, -0.16)
const LETTER := Vector3(0.33, 0.862, 0.03)

var has_third := false

var _third: Node3D
var _letter: Document


func _ready() -> void:
	remember()
	var ink := Color("2c2010")
	words("The Guide", 0.075, Vector3(0, 1.965, -0.161), ink, "script")
	words("1900", 0.03, Vector3(0, 1.88, -0.161), ink, "deco")
	words("PERSONNE", 0.062, Vector3(0, 1.815, -0.161), ink, "deco")
	words("Worth crossing the sea for.\nWorth staying up for.", 0.031, Vector3(0, 1.505, -0.161), ink, "serif_italic").line_spacing = -8.0
	words("Our inspectors are always anonymous.", 0.02, Vector3(0, 1.38, -0.161), ink, "serif_italic")
	for i: int in 3:
		var at := STAR_AT + Vector3((i - 1) * 0.16, 0, 0)
		if i < 2:
			_star(self, at)
		else:
			part(Shapes.prism(_outline(0.064), 0.003, Blocks.material("#6a5126 r0.7 m0.6")), at + Vector3(0, 0, -0.002)) # Paler brass, where dust was kept off.
			for side: float in [-1.0, 1.0]:
				cylinder(0.004, 0.003, at + Vector3(0, side * 0.022, 0.0005), "#14100a r1").rotation.x = PI / 2.0
			_third = pivot(at)
			_star(_third, Vector3.ZERO)
	_letter = Document.new()
	_letter.text = "restaurant_foyer/star_letter"
	_letter.position = LETTER
	_letter.rotation.y = 0.14
	add_child(_letter)
	handle("Look at the plaque", Vector3(0.6, 0.78, 0.04), Vector3(0, 1.67, -0.16), func(_player: Player) -> void: _look())
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"star":
				_wait_until_unseen())
		restaurant.restored.connect(func() -> void:
			if restaurant.has_star() and not has_third:
				_wait_until_unseen())
	_show()
	Blocks.light_from_probes(self)


func _star(parent: Node3D, at: Vector3) -> void:
	var node := part(Shapes.prism(_outline(0.066), 0.012, Blocks.material("#f0c04a r0.2 m0.8 g0.12")), at + Vector3(0, 0, 0.005), parent)
	node.name = "Star"
	ball(0.011, at + Vector3(0, 0, 0.011), "#fff0b8 r0.2 m0.4", parent)


static func _outline(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		var angle := PI / 2.0 + i * PI / 5.0
		points.append(Vector2(cos(angle), sin(angle)) * radius * (1.0 if i % 2 == 0 else 0.45))
	return points


func capture() -> Variant:
	return has_third


func restore(state: Variant) -> void:
	has_third = bool(state)
	_show()


func _wait_until_unseen() -> void:
	Personne.of(self).when_unseen(self, STAR_AT, func() -> void:
		has_third = true
		_show())


func _show() -> void:
	_third.visible = has_third
	_letter.visible = has_third
	HotelPaper.allow(_letter, has_third)


func _look() -> void:
	sound("hotel_wipe", STAR_AT, -14.0)
	Captions.say(self, "Three stars. The third is still a little warm." if has_third else "Two stars, and two small holes where a third would go. Somebody polishes those as well.", 5.0)
