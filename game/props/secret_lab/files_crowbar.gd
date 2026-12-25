class_name LabFilesCrowbar
extends Prop
## A crowbar on its hook. There is always one more in the drawer behind it.

const ID := &"lab_files_crowbar"

var _is_here := true
var _bar: Node3D
var _use: Interactable


func _ready() -> void:
	remember()
	_bar = _model()
	_bar.position = Vector3(0, -0.08, 0.05)
	_bar.rotation = Vector3(0, PI / 2, 0)
	add_child(_bar)
	words("CROWBAR", 0.022, Vector3(0, 0.026, 0.009), Color("26282a"), "sign")
	_use = handle("Take the crowbar", Vector3(0.2, 0.66, 0.14), Vector3(0, -0.06, 0.05), func(player: Player) -> void:
		if Hands.has(self, ID):
			Hands.of(player).discard()
			_is_here = true
		elif _is_here:
			_is_here = false
			var held := Held.new(ID, "Crowbar", Vector3(0.05, 0.06, 0.56))
			var body := _model()
			body.rotation = Vector3(PI / 2, 0, 0)
			body.position = Vector3(0, 0.03, 0)
			held.add_child(body)
			held.pose = Transform3D(Basis.from_euler(Vector3(0.75, -0.25, 0.1)), Vector3(0.24, -0.26, -0.42))
			Hands.of(player).take(held)
		else: # It is wherever it was left. Another is hung up.
			_is_here = true
		sound("lab_files_crowbar", Vector3.ZERO, -10.0, randf_range(0.95, 1.05))
		_show())
	_show()


func capture() -> Variant:
	return true # The hook is never empty when somebody comes back.


func _model() -> Node3D:
	return (load("res://art/models/crowbar_01/crowbar_01.gltf") as PackedScene).instantiate() as Node3D


func restore(_state: Variant) -> void:
	_is_here = true
	_show()


func _show() -> void:
	_bar.visible = _is_here
	_use.prompt = "Take the crowbar" if _is_here else "Hang it up"

