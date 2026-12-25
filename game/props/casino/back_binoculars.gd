extends Prop
## Binoculars hung on the catwalk's rail. Carried to a mirror, they bring it twice as near.

const HOOK := Vector3(0, 0.78, 0.075)

var _pair: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	var strap := tube([Vector3(-0.06, 0.8, 0.06), Vector3(-0.03, 0.93, 0.03), Vector3(0.03, 0.93, 0.03), Vector3(0.06, 0.8, 0.06)], 0.004, "#3a2418 r0.7")
	_pair = part(_mesh(), HOOK)
	_pair.rotation = Vector3(PI / 2.0, 0, 0)
	_handle = handle("Take the binoculars", Vector3(0.24, 0.3, 0.16), Vector3(0, 0.8, 0.07), func(player: Player) -> void:
		if _pair.visible:
			Hands.of(player).take(_held())
			_pair.hide()
			sound("casino_back_receiver", HOOK, -12.0, 0.8)
		elif Hands.has(self, "casino_binoculars"):
			Hands.of(player).discard()
			_pair.show()
			sound("casino_back_receiver", HOOK, -10.0, 0.7)
		else:
			_pair.show() # Wherever they were left, somebody has brought them back.
			Captions.say(self, "The binoculars are back on the rail.", 2.5)
		strap.visible = _pair.visible
		_handle.prompt = "Take the binoculars" if _pair.visible else "Hang up the binoculars")


func _held() -> Held:
	var held := Held.new(&"casino_binoculars", "Binoculars", Vector3(0.15, 0.06, 0.14))
	var mesh := MeshInstance3D.new()
	mesh.mesh = _mesh()
	mesh.position.y = 0.03
	held.add_child(mesh)
	held.verb = "Look"
	held.on_use = func(_player: Player) -> void:
		Captions.say(held, "Use these at one of the mirrors to see twice as close.", 3.5)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.13, -0.24, -0.42))
	return held


func _mesh() -> ArrayMesh:
	var art := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		art.lathe([Vector2(0.018, 0), Vector2(0.02, 0.012), Vector2(0.017, 0.016), Vector2(0.02, 0.05), Vector2(0.03, 0.085), Vector2(0.033, 0.135), Vector2(0.03, 0.135), Vector2(0.026, 0.128), Vector2(0, 0.128)], Vector3(side * 0.036, 0, 0.065), "#1b1b1d r0.55", Vector3(-90, 0, 0), 18)
		art.cylinder(0.0325, 0.006, Vector3(side * 0.036, 0, -0.064), "#d9a441 r0.35 m0.6", Vector3(90, 0, 0), 18)
	art.box(Vector3(0.05, 0.012, 0.05), Vector3(0, 0.004, 0.015), "#1b1b1d r0.55")
	art.cylinder(0.01, 0.024, Vector3(0, 0.014, 0.03), "#d9a441 r0.35 m0.6", Vector3(90, 0, 0), 12)
	return art.build()
