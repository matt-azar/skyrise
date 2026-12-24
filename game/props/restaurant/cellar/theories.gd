class_name RestCellarTheories
extends Prop
## The staff's chart of who the inspector may be. Six theories, six portraits, all blank.

const CARD := Vector2(0.25, 0.33)

var _middle: Label3D


func _ready() -> void:
	var theories: Array = RestCellarThings.data().theories
	for i: int in theories.size():
		var facts: Dictionary = theories[i]
		var at := Vector3((i % 3 - 1) * 0.41, 0.245 if i < 3 else -0.245, 0.018)
		var card := pivot(at)
		card.rotation.z = 0.05 * sin(i * 2.3)
		box(Vector3(CARD.x, CARD.y, 0.002), Vector3.ZERO, ["#f0e6cc r0.9", "#e8dcc0 r0.9", "#f3ecd9 r0.9"][i % 3], card)
		var oval: Array[Vector3] = [] # The frame of a portrait with nobody in it.
		for step: int in 21:
			oval.append(Vector3(cos(step * TAU / 20.0) * 0.075, 0.04 + sin(step * TAU / 20.0) * 0.095, 0.002))
		tube(oval, 0.0018, "#3a322a r0.9", card)
		words(facts.who, 0.034, Vector3(0, -0.085, 0.002), Color("25356b"), "hand", card)
		words(facts.note, 0.027, Vector3(0, -0.12, 0.002), Color("3a2a22"), "hand", card)
		ball(0.008, Vector3(0, CARD.y / 2.0 - 0.015, 0.006), "#8e1f3a r0.3", card)
		var pin := at + Vector3(0, CARD.y / 2.0 - 0.015, 0.012)
		tube([pin, pin.lerp(Vector3(0, 0, 0.034), 0.5) + Vector3(0, -0.012, 0.004), Vector3(0, 0, 0.034)] as Array[Vector3], 0.0016, "#a02028 r0.9")
		handle("Look at %s's theory" % facts.who, Vector3(CARD.x, CARD.y, 0.05), at, func(_player: Player) -> void:
			sound("page", at, -18.0, 1.2)
			Captions.say(self, facts.say, 5.0))
	box(Vector3(0.24, 0.085, 0.003), Vector3(0, 0, 0.036), "#f3ecd9 r0.9")
	_middle = words("Who is he?", 0.044, Vector3(0, 0, 0.0385), Color("8e1f3a"), "hand")
	FloorManager.when_complete(_show)
	var home := Personne.of(self)
	if home != null:
		home.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"star":
				_show())


func _show() -> void:
	var home := Personne.of(self)
	if home != null and home.has_star():
		home.when_unseen(self, Vector3(0, 0, 0.05), func() -> void: _middle.text = "Never mind.")
