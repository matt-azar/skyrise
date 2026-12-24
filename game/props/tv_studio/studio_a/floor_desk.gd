extends Prop
## The floor manager's stand: a button for each thing an audience is told to do.
## There is no audience. It claps anyway.

var _busy := false


func _ready() -> void:
	_button(-0.17, "STAND BY", "#c79a3a r0.3", 0, 5.0)
	_button(0.0, "APPLAUSE", "#d06a28 r0.3", 2, 5.5)
	var live := _cap(0.17, "ON AIR", "#a03020 r0.3")
	live.used.connect(func(_player: Player) -> void:
		var net := TvNet.of(self)
		net.go_live(not net.on_air)
		live.prompt = "Go off the air" if net.on_air else "Go on the air")
	live.prompt = "Go off the air" if TvNet.of(self).on_air else "Go on the air"


func _button(x: float, title: String, paint: String, panel: int, seconds: float) -> void:
	var made := _cap(x, title, paint)
	made.prompt = "Cue " + title.to_lower()
	made.used.connect(func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		get_tree().call_group(&"tv_cue_signs", &"cue", panel, seconds)
		fact("tv_cue_" + title.to_snake_case())
		await get_tree().create_timer(seconds, false).timeout
		_busy = false)


func _cap(x: float, title: String, paint: String) -> Interactable:
	# On the sloped top of the stand, near its lower edge.
	var slope := pivot(Vector3(x, 1.055, 0.115))
	slope.rotation.x = deg_to_rad(18)
	cylinder(0.034, 0.012, Vector3(0, 0.006, 0), "#121316 r0.4", slope)
	var cap := cylinder(0.026, 0.026, Vector3(0, 0.02, 0), paint, slope)
	var name_of := words(title, 0.021, Vector3(0, 0.002, -0.05), Color("#d9cfb8"), "bold", slope)
	name_of.rotation.x = -PI / 2.0
	return handle(title, Vector3(0.11, 0.07, 0.09), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		sound("button", Vector3(x, 1.05, 0.1), -8.0)
		var tween := create_tween()
		tween.tween_property(cap, ^"position:y", 0.011, 0.05)
		tween.tween_property(cap, ^"position:y", 0.02, 0.12), slope)
