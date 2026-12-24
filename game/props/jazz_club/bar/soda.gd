class_name LullBarSoda
extends LullBarMixing
## The soda fountain that stands where the bar did while the club is hiding: syrups, phosphate, ice cream, and nothing
## a Sergeant could object to.


func _belongs(hiding: bool) -> bool:
	return hiding


func _set_out_own() -> void:
	pass


func _set_out_tools() -> void:
	var at := -0.53
	for id: String in _garnishes():
		if id == "cherry":
			_add_thing(id, "Cherry", _make_dish(Vector3(at, 0.012, 0.05), id), 0.05, 2)
		else:
			_add_thing(id, String(_garnish_names()[id]).capitalize(), _tub(Vector3(at, 0.012, 0.05), id), 0.08, 2)
		at += 0.108
	_add_thing("spoon", "Stir", _make_spoon(), 0.24, 2)
	_set_out_glasses([0.2, 0.33, 0.45])


## A nickel tub, with ice cream in it or whipped cream.
func _tub(at: Vector3, id: String) -> Node3D:
	var stand := pivot(at)
	lathe([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.046, 0.004), Vector2(0.048, 0.062), Vector2(0.051, 0.065), Vector2(0.048, 0.067), Vector2(0.045, 0.06), Vector2(0, 0.055)], Vector3.ZERO, "#c9ccd0 r0.24 m1", stand)
	var color: String = {"scoop_vanilla": "#f4e6bc r0.7", "scoop_chocolate": "#6a4028 r0.7", "scoop_strawberry": "#eeaeb0 r0.7", "whip": "#fbf7ec r0.75"}[id]
	lathe([Vector2(0.045, 0.056), Vector2(0.038, 0.066), Vector2(0.026, 0.069), Vector2(0.02, 0.062), Vector2(0.008, 0.066), Vector2(0, 0.071)], Vector3.ZERO, color, stand)
	for i: int in 2:
		ball(0.021, Vector3(cos(i * 2.2 + 0.4) * 0.018, 0.066, sin(i * 2.2 + 0.4) * 0.018), color, stand)
	BarMesh.merge(stand)
	return stand


func _bottles() -> Array:
	return LullBarDrinks.data().fountain_bottles


func _recipes() -> Array:
	return LullBarDrinks.data().fountain_recipes


func _glasses() -> Dictionary:
	return LullBarDrinks.data().fountain_glasses


func _garnish_names() -> Dictionary:
	return LullBarDrinks.data().toppings


func _judge(made: Dictionary) -> Dictionary:
	return LullBarDrinks.judge(made, true)


func _card_text() -> String:
	return "jazz_bar/fountain"


func _first() -> String:
	return "fountain"


func _make_station() -> PropStation:
	var made := super()
	made.prompt = "Make a soda"
	return made


func _describe() -> void:
	super()
	if station_view.in_use() and _glass == null and _vessel.total() <= 0.0 and String(_things[_chosen].id) == "fountain":
		station_view.say_hint("Set out a glass first.      [A] [D] [W] [S]  Choose      [Space]  Set out      [Esc]  Step away")


## A soda is built in its own glass, so the mixing glass stays out of the way.
func _clear_mix() -> void:
	super()
	_vessel.hide()
