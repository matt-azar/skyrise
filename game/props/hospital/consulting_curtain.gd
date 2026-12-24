extends HospitalConsultingProp
## A linen curtain on a rail hung from the ceiling. Drawn, it covers the whole rail. The
## origin is the middle of the rail, and the cloth gathers at -X.

@export var long := 2.0
@export var drawn := false

const DROP := 1.86
const CLOTH := "#e9e5d8 r0.95"

var _cloth: MeshInstance3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	var rail := BowlingAssembly.new()
	rail.cylinder(0.012, long, Vector3.ZERO, STEEL, Vector3(0, 0, 90), 12)
	for i: int in 2 + int(long > 1.8):
		var x := lerpf(-long / 2.0 + 0.04, long / 2.0 - 0.04, i / float(1 + int(long > 1.8)))
		rail.cylinder(0.008, 1.3, Vector3(x, 0.65, 0), STEEL, Vector3.ZERO, 10)
		rail.cylinder(0.035, 0.012, Vector3(x, 1.292, 0), STEEL, Vector3.ZERO, 16)
	part(rail.build(), Vector3.ZERO).visibility_range_end = 0.0
	_cloth = part(_pleats(), Vector3(-long / 2.0, 0, 0))
	_cloth.visibility_range_end = 0.0
	_cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # So thin that its own shadow speckles it.
	_handle = handle("", Vector3(0.5, 1.7, 0.16), Vector3.ZERO, func(_player: Player) -> void: draw(not drawn))
	draw(drawn, true)


## The cloth from its gathered end, pleated, with a cobalt stripe and rings.
func _pleats() -> ArrayMesh:
	var made := BowlingAssembly.new()
	var folds := int(long / 0.13)
	for band_: Array in [[0.0, DROP, 0.0035, CLOTH], [DROP - 0.2, 0.06, 0.0055, "#17307f r0.95"], [DROP - 0.11, 0.02, 0.0055, "#17307f r0.95"]]:
		var front := PackedVector2Array()
		var back := PackedVector2Array()
		for i: int in folds * 8 + 1:
			var along := i / float(folds * 8)
			var out := 0.03 * sin(along * folds * TAU) + 0.007 * sin(along * 11.0)
			front.append(Vector2(along * long, out + float(band_[2]) / 2.0))
			back.append(Vector2(along * long, out - float(band_[2]) / 2.0))
		back.reverse()
		front.append_array(back)
		made.prism(front, band_[1], Vector3(0, -0.03 - float(band_[0]) - float(band_[1]) / 2.0, 0), band_[3], Vector3(90, 0, 0))
	for i: int in folds + 1:
		made.cylinder(0.02, 0.004, Vector3(minf(i * long / folds, long - 0.005), -0.012, 0), STEEL, Vector3(0, 0, 90), 14)
	return made.build()


func draw(now: bool, instant := false) -> void:
	drawn = now
	_handle.prompt = "Open the curtain" if now else "Draw the curtain"
	var share := 1.0 if now else 0.2
	_handle.position = Vector3(-long / 2.0 + clampf(long * share - 0.25, 0.2, long - 0.25), -0.95, 0)
	if _tween != null:
		_tween.kill()
	if instant:
		_cloth.scale.x = share
		return
	sound("curtain", Vector3(0, -0.2, 0), -8.0, 1.1)
	_tween = create_tween()
	_tween.tween_property(_cloth, ^"scale:x", share, 0.8).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	draw(bool(state), true)
