class_name HauntedMourningVeil
extends HauntedSleep
## A widow's veil to try on. Through it everything looks a long time ago.

var _on := false
var _cloth: Node3D
var _use: Interactable
var _worn: CanvasLayer


func _ready() -> void:
	_cloth = pivot(Vector3.ZERO)
	part(draped(Vector2(0.2, 0.16), 0.05, 0.05, 0.012, cloth("#141216 r0.95"), 2.0, 16), Vector3(0, 0.055, 0), _cloth)
	lathe([Vector2(0.05, 0.0), Vector2(0.085, 0.004), Vector2(0.08, 0.03), Vector2(0.0, 0.05)] as Array[Vector2], Vector3(0, 0.03, -0.02), "haunted_velvet_black", _cloth)
	fuse(_cloth)
	_use = handle("Put on the veil", Vector3(0.3, 0.12, 0.26), Vector3(0, 0.06, 0), func(_player: Player) -> void: wear(not _on))


func wear(now: bool) -> void:
	_on = now
	_cloth.visible = not now
	_use.prompt = "Take off the veil" if now else "Put on the veil"
	sound("hotel_sheet", Vector3.ZERO, -18.0, 1.5)
	if _worn == null:
		_worn = CanvasLayer.new()
		_worn.layer = 0
		var net := TextureRect.new()
		net.texture = load(DRAWN + "net.png") as Texture2D
		net.stretch_mode = TextureRect.STRETCH_TILE
		net.set_anchors_preset(Control.PRESET_FULL_RECT)
		net.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_worn.add_child(net)
		add_child(_worn)
	_worn.visible = now
	if now:
		Captions.say(self, "Black net. The room looks as if you were remembering it.")
