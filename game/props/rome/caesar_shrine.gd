class_name RomeCaesarShrine
extends Prop
## The kitchen's shrine. The two household gods are veiled like everyone else. Food left for
## them is gone when nobody has been looking.

var fed := false
var meals := 0

var _cakes: Node3D


func _ready() -> void:
	_cakes = pivot(Vector3(0, 1.235, 0.13))
	cylinder(0.05, 0.008, Vector3(0, 0.004, 0), "#7a5a30 r0.42 m0.85", _cakes)
	for i: int in 3:
		cylinder(0.018, 0.014, Vector3(cos(i * 2.1) * 0.022, 0.015, sin(i * 2.1) * 0.022), "#c79a58 r0.9", _cakes)
	handle("Leave honey cakes for the household gods", Vector3(0.62, 0.42, 0.24), Vector3(0, 1.42, 0.14), func(_player: Player) -> void: feed())
	remember()
	_show()


func feed() -> void:
	if fed:
		Captions.say(self, "They have some. They eat when nobody looks.", 3.0)
		return
	fed = true
	meals += 1
	sound("rome_caesar_tile", Vector3(0, 1.3, 0.1), -14.0, 1.3)
	Captions.say(self, "Three cakes. Two gods. They will have to discuss it.", 3.4)
	_show()
	_wait()


func _wait() -> void:
	var rome := Rome.of(self)
	if rome == null:
		return
	await get_tree().create_timer(3.0, false).timeout
	if is_inside_tree():
		rome.when_unseen(self, Vector3(0, 1.3, 0.1), func() -> void:
			fed = false
			_show())


func _show() -> void:
	_cakes.visible = fed


func capture() -> Dictionary:
	return {"fed": fed, "meals": meals}


func restore(state: Dictionary) -> void:
	fed = bool(state.get("fed", false))
	meals = int(state.get("meals", 0))
	_show()
	if fed:
		_wait()
