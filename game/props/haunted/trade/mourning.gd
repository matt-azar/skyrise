class_name HauntedMourning
extends HauntedProp
## A hat and veil to borrow from the dress form. The world is dimmer from inside.

const VEIL := "res://game/props/haunted/trade/veil.gdshader"

var is_worn := false

var _hat: Node3D
var _handle: Interactable
var _over: CanvasLayer


func _ready() -> void:
	_hat = pivot(Vector3(0, 1.66, 0))
	lathe([Vector2(0, 0.03), Vector2(0.1, 0.02), Vector2(0.21, -0.01), Vector2(0.24, 0.0), Vector2(0.12, 0.05), Vector2(0.115, 0.13), Vector2(0.09, 0.15), Vector2(0, 0.155)], Vector3.ZERO, "haunted_velvet_black", _hat)
	for i: int in 5:
		ball(0.035, Vector3(0.1 * sin(i * 0.5), 0.07 + (i % 2) * 0.02, 0.1 * cos(i * 0.5)), "#1a0f16 r0.8", _hat)
	lathe([Vector2(0.235, 0.0), Vector2(0.22, -0.12), Vector2(0.23, -0.27), Vector2(0.24, -0.27), Vector2(0.23, -0.12), Vector2(0.24, 0.0)], Vector3.ZERO, "#0a090b r1 a0.45", _hat)
	HauntedJoin.merge(_hat)
	_handle = handle("Borrow the hat and veil", Vector3(0.52, 0.5, 0.52), Vector3(0, 1.6, 0), func(_by: Player) -> void: wear(not is_worn))


func wear(now: bool) -> void:
	is_worn = now
	_hat.visible = not now
	_handle.prompt = "Put the hat back" if now else "Borrow the hat and veil"
	sound("curtain", Vector3(0, 1.6, 0), -14.0, 1.3)
	if not now:
		if _over != null:
			_over.queue_free()
			_over = null
		return
	_over = CanvasLayer.new()
	_over.layer = -1 # Under the game's own words.
	var net := ColorRect.new()
	net.set_anchors_preset(Control.PRESET_FULL_RECT)
	net.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load(VEIL) as Shader
	net.material = material
	_over.add_child(net)
	add_child(_over)
	Captions.say(self, "It suits you. That is what it is for.")
