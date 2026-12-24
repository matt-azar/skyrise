extends Prop
## A blue tin of caviar on ice, with a spoon of mother-of-pearl. Metal would spoil it.

const FULL := 14

var is_open := false
var left := FULL

var _lid: Node3D
var _eggs: MeshInstance3D
var _spoon: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.094, 0))
	lathe([Vector2(0, 0), Vector2(0.0685, 0), Vector2(0.0685, 0.014), Vector2(0.06, 0.017), Vector2(0, 0.018)], Vector3.ZERO, "#1b4f8a r0.25 m0.3", _lid)
	var name_on := words("GRAND CASPIEN\nfor nobody in particular", 0.0125, Vector3(0, 0.0195, 0), Color("e8cf8a"), "deco", _lid)
	name_on.rotation.x = -PI / 2.0
	_eggs = MeshInstance3D.new()
	var mold := RestLarderMold.new()
	for i: int in 150:
		var a := i * 2.39996
		var r := 0.059 * sqrt(i / 150.0)
		mold.add(Shapes.sphere(Vector3.ONE * 0.0105, null, 6), Transform3D(Basis.IDENTITY, Vector3(cos(a) * r, 0.002 * sin(i * 3.3), sin(a) * r)), Color("23262b").lerp(Color("4a4a48"), fposmod(i * 0.37, 1.0)))
	_eggs = part(mold.mesh(RestLarderMold.paint(0.08)), Vector3(0, 0.084, 0))
	_spoon = pivot(Vector3(0.115, 0.058, 0.05))
	_spoon.rotation = Vector3(0, 0.9, 0)
	part(Shapes.sphere(Vector3(0.028, 0.008, 0.038), Blocks.material("#eee6e4 r0.1 m0.2")), Vector3(0, 0.004, 0), _spoon)
	tube([Vector3(0, 0.005, 0.016), Vector3(0, 0.009, 0.05), Vector3(0, 0.006, 0.1)], 0.0035, "#eee6e4 r0.1 m0.2", _spoon)
	_handle = handle("", Vector3(0.3, 0.14, 0.24), Vector3(0.02, 0.08, 0), func(_player: Player) -> void: use())
	_show()
	Blocks.light_from_probes(self)


func use() -> void:
	if not is_open:
		is_open = true
		sound("restaurant_larder_steel", Vector3(0, 0.1, 0), -14.0, 1.3)
	elif left > 0:
		left -= 1
		var home := _spoon.position
		var tween := create_tween()
		tween.tween_property(_spoon, "position", Vector3(0, 0.1, 0), 0.2)
		tween.tween_property(_spoon, "position", Vector3(0, 0.3, 0.25), 0.3)
		tween.tween_property(_spoon, "position", home, 0.35)
		sound("restaurant_larder_eggs", Vector3(0, 0.1, 0), -10.0)
		Captions.say(self, ["Salt, then butter, then the sea floor.", "Each one goes off like a very small bell.", "It costs more than the spoon. The spoon costs more than the chair.", "You are not the inspector. But you could be."][left % 4])
	else:
		is_open = false
		left = FULL
		Captions.say(self, "You scrape the tin, and close it. It feels heavy again.")
	_show()


func _show() -> void:
	_lid.position = Vector3(-0.125, 0.052, 0.06) if is_open else Vector3(0, 0.094, 0)
	_eggs.visible = is_open and left > 0
	_eggs.position.y = 0.05 + 0.034 * left / float(FULL)
	_handle.prompt = "Open the tin" if not is_open else "Taste it with the pearl spoon" if left > 0 else "Scrape the tin"


func capture() -> Dictionary:
	return {"open": is_open, "left": left}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	left = clampi(int(state.get("left", FULL)), 0, FULL)
	_show()
