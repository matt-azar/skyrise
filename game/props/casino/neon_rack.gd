class_name CasinoNeonRack
extends Prop
## Hob's shelf: glass he meant to use again, and transformers that still work.

const O_AT := Vector3(-0.42, 1.52, 0.02)
const IRON_AT := Vector3(0.3, 0.98, 0.0)

var _o: CasinoNeonPiece
var _o_handle: Interactable


static func spare_o() -> Dictionary:
	return {"kind": "pattern", "id": "letter_o", "angles": [45, 45, 45, 45, 45, 45, 45], "glass": "clear", "gas": "neon"}


func _ready() -> void:
	_o = CasinoNeonPiece.new(spare_o())
	_o.position = O_AT
	_o.rotation.x = -0.12
	add_child(_o)
	_o.power(0.0)
	words("O, for the old sign.\nWhen I get to it. H.P.", 0.032, O_AT + Vector3(0, -0.245, 0.17), Color("2a2018"), "hand")
	_o_handle = handle("Take the spare O", Vector3(0.44, 0.44, 0.2), O_AT, func(player: Player) -> void:
		Hands.of(player).take(CasinoNeonPiece.held(spare_o()))
		sound("casino_neon_glass", O_AT)
		_have(false))
	handle("Take a transformer", Vector3(0.8, 0.36, 0.34), IRON_AT + Vector3(0, 0.16, 0), func(player: Player) -> void:
		if Hands.has(self, CasinoNeonOldSign.SPARE):
			Hands.of(player).discard()
			sound("casino_neon_heave", IRON_AT)
			return
		var item := Held.new(StringName(CasinoNeonOldSign.SPARE), "Transformer", Vector3(0.34, 0.36, 0.2))
		item.mass = 12.0
		var body := MeshInstance3D.new()
		body.mesh = Blocks.rounded_mesh(Vector3(0.34, 0.32, 0.2), 0.02, "#30363c r0.5 m0.3")
		body.position.y = 0.16
		item.add_child(body)
		for x: float in [-0.11, 0.11]:
			var knob := MeshInstance3D.new()
			knob.mesh = Blocks.cylinder_mesh(Vector3(0.05, 0.07, 0.05), "#d9d2c0 r0.3")
			knob.position = Vector3(x, 0.35, 0)
			item.add_child(knob)
		item.pose = Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.12, -0.52, -0.62))
		Hands.of(player).take(item)
		sound("casino_neon_heave", IRON_AT)
		Captions.say(self, "Heavier than it looks. They all are.", 3.0))


func _have(now: bool) -> void:
	_o.visible = now
	_o_handle.enabled = now
	_o_handle.collision_layer = Interactable.LAYER if now else 0
	if not now: # There is another behind it, once nobody is looking.
		get_tree().create_timer(40.0, false).timeout.connect(_have.bind(true))
