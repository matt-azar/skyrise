class_name LibStacksTrap
extends Prop
## A mousetrap baited with a very small book. A touch sets it off.

var sprung := false

var _bail: Node3D
var _hold: Interactable


func _ready() -> void:
	remember()
	var wire := "lib_brass_loose"
	tube([Vector3(-0.02, 0.012, 0), Vector3(0.02, 0.012, 0)], 0.004, "lib_iron_loose")
	_bail = pivot(Vector3(0, 0.012, 0))
	tube([Vector3(-0.022, 0, 0), Vector3(-0.022, 0.002, 0.042), Vector3(0.022, 0.002, 0.042), Vector3(0.022, 0, 0)], 0.0012, wire, _bail)
	var book := pivot(Vector3(0, 0.009, -0.028))
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.018, 0.005, 0.022), 0.0, "#e4d9bd r0.95"), Vector3(0, 0.004, 0)],
		[Ironwork.box(Vector3(0.02, 0.0012, 0.024), 0.0, "#6e2a22 r0.7"), Vector3(0, 0.0008, 0)],
		[Ironwork.box(Vector3(0.02, 0.0012, 0.024), 0.0, "#6e2a22 r0.7"), Vector3(0, 0.0072, 0)],
		[Ironwork.box(Vector3(0.0012, 0.0075, 0.024), 0.0, "#6e2a22 r0.7"), Vector3(-0.0098, 0.004, 0)],
		[Ironwork.box(Vector3(0.01, 0.0003, 0.003), 0.0, "#c39a4a r0.4 m0.7"), Vector3(0, 0.008, -0.004)],
	]), Vector3.ZERO, book).rotation.y = 0.2
	_hold = handle("", Vector3(0.14, 0.12, 0.16), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		if sprung:
			sound("lib_stacks_wind", Vector3.ZERO, -16.0, 1.5)
			_show(false)
		else:
			sound("lib_stacks_snap", Vector3.ZERO, -4.0)
			_show(true)
			Captions.say(self, "It bites the air. The book is about cheese, and somebody has eaten chapter two."))
	_show(sprung)


func _show(now: bool) -> void:
	sprung = now
	_bail.rotation.x = -PI + 0.1 if now else 0.0
	_hold.prompt = "Set the trap again" if now else "Touch the tiny book"


func capture() -> Variant:
	return sprung


func restore(state: Variant) -> void:
	_show(bool(state))
