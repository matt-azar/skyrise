class_name RestSalonCandelabrum
extends Prop
## Five candles on a gilt stem, which is in the data. They light and go out one by one.

const GROUP := &"rest_salon_candles"
const WICKS: Array[Vector3] = [Vector3(0, 0.6, 0), Vector3(-0.2, 0.52, 0), Vector3(0.2, 0.52, 0), Vector3(0, 0.52, -0.2), Vector3(0, 0.52, 0.2)]
const FLAME := "res://game/props/rome/rome_flame.gdshader"

@export var lit := true

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var fire := ShaderMaterial.new()
	fire.shader = load(FLAME) as Shader
	for i: int in WICKS.size():
		var card := QuadMesh.new()
		card.size = Vector2(0.034, 0.055)
		card.center_offset = Vector3(0, 0.0275, 0)
		card.material = fire
		var flame := MeshInstance3D.new()
		flame.mesh = card
		flame.position = WICKS[i] - Vector3.UP * 0.004
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(flame)
		_flames.append(flame)
	_light = lamp(Vector3(0, 0.72, 0), Color("ffb870"), 0.55, 3.4)
	_handle = handle("", Vector3(0.42, 0.36, 0.42), Vector3(0, 0.42, 0), func(_player: Player) -> void: burn(not lit))
	_show(lit)


func burn(now: bool) -> void:
	if lit == now:
		return
	lit = now
	_prompt()
	sound("hotel_match" if now else "hotel_snuff", WICKS[0], -12.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if now:
		_tween.tween_interval(0.35)
	for i: int in _flames.size():
		_tween.tween_callback(func() -> void:
			_flames[i].visible = now
			var burning := _flames.filter(func(flame: MeshInstance3D) -> bool: return flame.visible).size()
			_light.light_energy = 0.55 * burning / _flames.size()
			_light.visible = burning > 0)
		_tween.tween_interval(0.16)


func _show(now: bool) -> void:
	lit = now
	if _tween != null:
		_tween.kill()
	for flame: MeshInstance3D in _flames:
		flame.visible = now
	_light.visible = now
	_light.light_energy = 0.55
	_prompt()


func _prompt() -> void:
	_handle.prompt = "Snuff the candles" if lit else "Light the candles"


func capture() -> Variant:
	return {"lit": lit}


func restore(state: Variant) -> void:
	_show(bool((state as Dictionary).get("lit", lit)))
