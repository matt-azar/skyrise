class_name CasinoShowMirror
extends Prop
## A make-up mirror with bulbs around it. It paints a room behind the player without drawing
## one, and shows the headdress they have on but nobody under it.
##
## The origin is the middle of the glass, facing +Z.

const SCRAWLS: Array[String] = ["Knock 'em dead", "XXX", "Smile, D.", "11:52 — BREATHE", ""]

@export var wide := 0.95
@export var high := 0.72
@export var lit := true
@export var scrawl := -1 ## A line already on the glass.
@export var room := Vector3(4.6, 1.45, 4.6)

var _bulbs: CasinoBulbs
var _paint: ShaderMaterial
var _words: Label3D


func _ready() -> void:
	add_to_group(&"casino_show_wardrobe")
	remember()
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/casino/show_mirror.gdshader")
	_paint.set_shader_parameter(&"size", Vector2(wide, high))
	_paint.set_shader_parameter(&"half_room", room)
	var glass := QuadMesh.new()
	glass.size = Vector2(wide, high)
	glass.material = _paint
	part(glass, Vector3(0, 0, 0.003))
	var half := Vector2(wide / 2.0 + 0.045, high / 2.0 + 0.045)
	rounded(Vector3(wide + 0.16, high + 0.16, 0.03), 0.012, Vector3(0, 0, -0.016), "#ecdcb6 r0.45")
	_bulbs = CasinoBulbs.along(self, PackedVector3Array([Vector3(-half.x, -half.y, 0.02), Vector3(-half.x, half.y, 0.02), Vector3(half.x, half.y, 0.02), Vector3(half.x, -half.y, 0.02)]), 0.135, Color("ffdca4"), 0.0, 0.026)
	_words = words("", 0.075, Vector3(0.02, high * 0.24, 0.006), Color("c8203a"), "script")
	_words.rotation.z = 0.07
	handle("", Vector3(wide * 0.6, high * 0.7, 0.03), Vector3(0, 0, 0.02), func(_player: Player) -> void: write()).name = "Write"
	handle("Switch the bulbs", Vector3(0.12, 0.12, 0.05), Vector3(half.x + 0.02, -half.y + 0.05, 0.03), func(_player: Player) -> void:
		lit = not lit
		sound("click", Vector3(half.x, -half.y, 0), -10.0)
		_show())
	FloorManager.when_complete(refresh)
	_show()


## The next thing in lipstick.
func write() -> void:
	scrawl = (scrawl + 1) % SCRAWLS.size()
	sound("casino_show_powder" if SCRAWLS[scrawl].is_empty() else "hotel_scribble", Vector3.ZERO, -14.0, 0.8)
	_show()


func refresh() -> void:
	var hat := CasinoShowLook.worn(self)
	_paint.set_shader_parameter(&"worn", 1.0 if hat >= 0 else 0.0)
	if hat >= 0:
		_paint.set_shader_parameter(&"feather", Color(String(CasinoShowLook.HATS[hat][1])))
		_paint.set_shader_parameter(&"feather_tip", Color(String(CasinoShowLook.HATS[hat][2])))


func capture() -> Dictionary:
	return {"lit": lit, "scrawl": scrawl}


func restore(state: Dictionary) -> void:
	lit = bool(state.get("lit", lit))
	scrawl = clampi(int(state.get("scrawl", scrawl)), -1, SCRAWLS.size() - 1)
	_show()


func _show() -> void:
	_bulbs.dim(1.0 if lit else 0.0)
	_paint.set_shader_parameter(&"bulbs", 1.0 if lit else 0.0)
	_words.text = SCRAWLS[scrawl] if scrawl >= 0 else ""
	(get_node(^"Write") as Interactable).prompt = "Wipe the mirror" if scrawl >= 0 and SCRAWLS[(scrawl + 1) % SCRAWLS.size()].is_empty() else "Write on the mirror in lipstick"
