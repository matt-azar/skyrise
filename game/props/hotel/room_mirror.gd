class_name HotelBathMirror
extends Prop
## A round bathroom mirror that fogs up in steam. Words written on it with a
## finger show only then. The origin is the middle of the glass, facing +Z.

const CLEAR_ABOVE := 0.35 # Fog worth wiping.

@export var writing := ""
@export var radius := 0.3

var _fog := 0.0
var _steamy := false
var _glass: StandardMaterial3D
var _words: Label3D
var _wipe: Interactable
var _tween: Tween


func _ready() -> void:
	add_to_group(HotelBath.MIRRORS)
	_glass = StandardMaterial3D.new()
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.roughness = 1.0
	_glass.albedo_color = Color(0.74, 0.77, 0.77, 0.0)
	var pane := part(HotelParts.shared("mirror_fog", func() -> Array:
		return [HotelParts.turned(HotelParts.cylinder(2.0, 0.002, 0, 0, 0, "hotel_china"), Vector3(90, 0, 0))]), Vector3(0, 0, 0.026))
	pane.scale = Vector3(radius, radius, 1)
	pane.material_override = _glass
	if not writing.is_empty():
		_words = words(writing, 0.085, Vector3(0, 0, 0.03), Color(0.16, 0.19, 0.2, 0.0), "hand")
		_words.width = radius * 1.7 / _words.pixel_size
		_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wipe = handle("Wipe the mirror", Vector3(radius * 1.8, radius * 1.8, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		sound("hotel_wipe", Vector3.ZERO, -12.0)
		_fog_to(0.0, 0.5)
		if _steamy:
			_tween.tween_callback(_fog_to.bind(1.0, 25.0)).set_delay(3.0))
	_set_fog(0.0)


## Told by the tub when its steam starts or stops.
func steam(now: bool) -> void:
	if now == _steamy:
		return
	_steamy = now
	_fog_to(1.0 if now else 0.0, 14.0 if now else 45.0)


func _fog_to(to: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_fog, _fog, to, seconds)


func _set_fog(amount: float) -> void:
	_fog = amount
	_glass.albedo_color.a = amount * 0.88
	if _words != null:
		_words.modulate.a = amount * 0.85
		_words.visible = amount > 0.02
	if _wipe.enabled != (amount > CLEAR_ABOVE):
		HotelParts.allow(_wipe, amount > CLEAR_ABOVE)
