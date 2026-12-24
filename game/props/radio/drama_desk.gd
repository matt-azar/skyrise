extends Prop
## The director's little desk: the button for the APPLAUSE sign and the switch
## that puts the play on the air.

var _button: Node3D
var _toggle: Node3D
var _state: Label3D
var _switch: Interactable


func _enter_tree() -> void:
	add_to_group(&"radio_drama_desk")


func _ready() -> void:
	# The top slopes toward the player.
	var top := pivot(Vector3(0, 1.055, 0.02))
	top.rotation.x = 0.32
	_button = pivot(Vector3(-0.17, 0.014, 0.0), top)
	var dome: Array[Vector2] = [Vector2(0.036, 0), Vector2(0.036, 0.012), Vector2(0.026, 0.024), Vector2(0, 0.028)]
	lathe(dome, Vector3.ZERO, "#e07a2a r0.3 g0.5", _button)
	_print("APPLAUSE", Vector3(-0.17, 0.0125, 0.075), top)
	handle("Light the APPLAUSE sign", Vector3(0.18, 0.12, 0.2), Vector3(-0.17, 0.05, 0.02), func(_player: Player) -> void:
		var tween := create_tween()
		tween.tween_property(_button, "position:y", 0.004, 0.05)
		tween.tween_property(_button, "position:y", 0.014, 0.12)
		sound("button", Vector3(-0.17, 1.06, 0), -8.0)
		get_tree().call_group(&"radio_applause_sign", &"ask"), top)
	_toggle = pivot(Vector3(0.15, 0.02, 0.0), top)
	cylinder(0.008, 0.06, Vector3(0, 0.03, 0), "chrome", _toggle)
	ball(0.014, Vector3(0, 0.062, 0), "#1a1614 r0.3", _toggle)
	_print("ON AIR", Vector3(0.15, 0.0125, -0.075), top)
	_print("REHEARSAL", Vector3(0.15, 0.0125, 0.075), top)
	_switch = handle("", Vector3(0.18, 0.14, 0.2), Vector3(0.15, 0.05, 0.0), func(_player: Player) -> void:
		var stage := DramaStage.on(self)
		if stage != null:
			sound("click", Vector3(0.15, 1.08, 0), -6.0)
			stage.set_on_air(not stage.on_air), top)
	_state = words("", 0.034, Vector3(0, 0.915, 0.171), Color("ffb04a"), "sign")
	show_switch(false)


func show_switch(on_air: bool) -> void:
	_toggle.rotation.x = -0.5 if on_air else 0.5
	_switch.prompt = "Switch to rehearsal" if on_air else "Switch to on the air"
	_state.text = "PLAYS GO OUT ON THE AIR" if on_air else "REHEARSAL ONLY"
	_state.modulate = Color("ff5a36") if on_air else Color("ffb04a")


func _print(text: String, at: Vector3, top: Node3D) -> void:
	words(text, 0.021, at, Color("e8dcc0"), "sign", top).rotation.x = -PI / 2.0
