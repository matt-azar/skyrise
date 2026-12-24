extends Prop
## A pillar with a small brass easel, where the Halfmoon Pocket is kept.

const EASEL := Vector3(0, 0.985, 0.012)

var _shown: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	var kit := ModelKit.new()
	kit.box(Vector3(0.09, 0.006, 0.05), EASEL + Vector3(0, -0.006, 0.012), "#c9a45a", 0.002, Vector3(-18, 0, 0), ModelKit.Look.METAL)
	kit.box(Vector3(0.09, 0.012, 0.004), EASEL + Vector3(0, 0.005, 0.036), "#c9a45a", 0.0015, Vector3(-18, 0, 0), ModelKit.Look.METAL)
	kit.box(Vector3(0.03, 0.12, 0.004), EASEL + Vector3(0, 0.05, -0.026), "#c9a45a", 0.0015, Vector3(-18, 0, 0), ModelKit.Look.METAL)
	kit.rod(0.004, 0.13, EASEL + Vector3(0, 0.035, -0.055), "#c9a45a", Vector3(24, 0, 0), ModelKit.Look.METAL, -1.0, 8)
	kit.box(Vector3(0.15, 0.036, 0.003), Vector3(0, 0.88, 0.1665), "#c9a45a", 0.001, Vector3.ZERO, ModelKit.Look.METAL)
	kit.finish(self)
	words("PLEASE PLAY", 0.02, Vector3(0, 0.88, 0.1685), Color("2a1c08"), "sign").visibility_range_end = 9.0
	kit = ModelKit.new()
	kit.place = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-18)), EASEL + Vector3(0, 0.0, 0.016))
	PocketHeld.build(kit)
	_shown = kit.finish(self)
	_handle = handle("", Vector3(0.12, 0.2, 0.14), EASEL + Vector3(0, 0.075, 0), _use)
	lamp(Vector3(0, 1.5, 0.3), Color("ffd9a0"), 0.8, 1.2)
	_show(Hands.has(self, "halfmoon_pocket"))


func _use(player: Player) -> void:
	if _shown.visible:
		Hands.of(player).take(PocketHeld.new())
		sound("museum_small_tap", EASEL, -8.0, 1.2)
		_show(true)
	elif Hands.has(self, "halfmoon_pocket"):
		Hands.of(player).discard()
		sound("museum_small_tap", EASEL, -8.0, 0.9)
		_show(false)
	else:
		Captions.say(self, "The Pocket goes here.")


func _show(gone: bool) -> void:
	_shown.visible = not gone
	_handle.prompt = "Put back the Halfmoon Pocket" if gone else "Take the Halfmoon Pocket"
