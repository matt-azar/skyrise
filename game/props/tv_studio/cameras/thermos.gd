extends Prop
## Somebody's thermos, still hot. It pours into its own cup.

var _cup: Node3D
var _flask: Node3D
var _pour: Interactable
var _full := false


func _ready() -> void:
	_flask = pivot(Vector3(-0.06, 0, 0))
	lathe([Vector2(0, 0), Vector2(0.044, 0), Vector2(0.046, 0.004), Vector2(0.046, 0.2), Vector2(0.034, 0.225), Vector2(0.03, 0.25), Vector2(0, 0.25)], Vector3.ZERO, "#14213d r0.25", _flask)
	for i: int in 3:
		lathe([Vector2(0.0462, 0), Vector2(0.0468, 0.001), Vector2(0.0468, 0.009), Vector2(0.0462, 0.01)], Vector3(0, 0.09 + i * 0.014, 0), ["#c9652a r0.6", "#c79a3a r0.6", "#2f6f73 r0.6"][i], _flask)
	cylinder(0.031, 0.02, Vector3(0, 0.255, 0), "#d9cfb8 r0.4", _flask)
	_cup = pivot(Vector3(0.06, 0, 0.02))
	_dress_cup(_cup)
	_pour = handle("Pour some tea", Vector3(0.26, 0.3, 0.16), Vector3(0, 0.14, 0.01), _use)


func _dress_cup(parent: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.038, 0.055), Vector2(0.036, 0.055), Vector2(0.029, 0.004), Vector2(0, 0.004)], Vector3.ZERO, "#d9cfb8 r0.4", parent)


func _use(player: Player) -> void:
	if not _cup.visible:
		var item := Hands.of(player).item
		if item != null and item.id == &"tea_cup":
			Hands.of(player).discard()
			_cup.show()
			_pour.prompt = "Pour some tea"
		else:
			Captions.say(self, "The cup is around here somewhere.")
		return
	if not _full:
		_full = true
		_pour.enabled = false
		sound("tv_pour", Vector3(0, 0.1, 0), -14.0)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_flask, "position", Vector3(-0.115, 0.075, 0.02), 0.35)
		tween.parallel().tween_property(_flask, "rotation:z", -1.15, 0.35)
		tween.tween_interval(1.0)
		tween.tween_property(_flask, "rotation:z", 0.0, 0.35)
		tween.parallel().tween_property(_flask, "position", Vector3(-0.06, 0, 0), 0.35)
		tween.tween_callback(func() -> void:
			_pour.enabled = true
			_pour.prompt = "Take the cup")
		return
	_full = false
	_cup.hide()
	_pour.prompt = "Put the cup back"
	var cup := Held.new(&"tea_cup", "Cup of tea", Vector3(0.08, 0.06, 0.08))
	_dress_cup(cup)
	var tea := cylinder(0.034, 0.002, Vector3(0, 0.046, 0), "#7a4a1c r0.15", cup)
	cup.verb = "Drink"
	cup.pose.origin = Vector3(0.2, -0.24, -0.45)
	cup.on_use = func(by: Player) -> void:
		if not tea.visible:
			return
		sound("slurp", Vector3.ZERO, -12.0, 0.9)
		tea.hide()
		cup.verb = ""
		cup.title = "Cup"
		Hands.of(by).describe()
		Captions.say(by, "Still too hot. It was poured a minute ago, or it was poured a long time ago.")
	Hands.of(player).take(cup)
