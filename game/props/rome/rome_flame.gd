class_name RomeFlame
extends Prop
## A torch, a lamp or a taper on this floor. The holder is made of boxes in the data;
## this adds the fire. One within reach can be put out and lit again.
##
## Other scripts can put a bare flame anywhere with `RomeFlame.add(parent, at, height)`.

## Where the wick is.
@export var at := Vector3(0, 0.1, 0)
@export var height := 0.09
@export var lit := true
## The player can light it and put it out. Leave false for torches high on a wall.
@export var usable := true
## Its own light, on top of the baked one. 0 for none: every one costs.
@export var energy := 0.35
@export var reach := 2.6
@export var hold := Vector3(0.16, 0.22, 0.16)

var _fire: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable

static var _shader: ShaderMaterial


static func add(to: Node3D, where: Vector3, tall: float) -> MeshInstance3D:
	if _shader == null:
		_shader = ShaderMaterial.new()
		_shader.shader = load("res://game/props/rome/rome_flame.gdshader") as Shader
	var card := QuadMesh.new()
	card.size = Vector2(tall * 0.62, tall)
	card.center_offset = Vector3(0, tall / 2.0, 0)
	card.material = _shader
	var node := MeshInstance3D.new()
	node.name = "Flame"
	node.mesh = card
	node.position = where
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 30.0
	to.add_child(node)
	return node


func _exit_tree() -> void:
	_shader = null


func _ready() -> void:
	_fire = add(self, at, height)
	if energy > 0.0:
		_light = lamp(at + Vector3.UP * height, Color("ffb066"), energy, reach)
	if usable:
		_handle = handle("", hold, at, func(_player: Player) -> void:
			sound("rome_light" if not lit else "rome_snuff", at, -8.0)
			burn(not lit))
		remember()
	burn(lit)


func burn(now: bool) -> void:
	lit = now
	_fire.visible = now
	if _light != null:
		_light.visible = now
	if _handle != null:
		_handle.prompt = "Put out the flame" if now else "Light it"


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	burn(bool(state.get("lit", lit)))
