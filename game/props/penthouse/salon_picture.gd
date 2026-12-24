extends Prop
## A painting on a wall, hung by its middle. A crooked one can be put straight,
## and hangs crooked again the next time anyone visits.

@export var width := 0.8
@export var height := 1.1
@export_file("*.jpg") var texture := ""
@export var title := ""
@export var framed := true
## Degrees it hangs out of true.
@export var crooked := 0.0

var is_straight := true

var _hung: Node3D
var _handle: Interactable


func _ready() -> void:
	_hung = pivot(Vector3(0, height / 2.0, 0)) # It turns about the nail.
	if framed:
		for frame: Array in [[0.16, 0.035, "pent_walnut"], [0.05, 0.045, "pent_brass"]]:
			rounded(Vector3(width + frame[0], height + frame[0], frame[1]), 0.008,
					Vector3(0, -height / 2.0, float(frame[1]) / 2.0), frame[2], _hung)
	var canvas := QuadMesh.new()
	canvas.size = Vector2(width, height)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(texture) as Texture2D
	paint.roughness = 0.55
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	canvas.material = paint
	part(canvas, Vector3(0, -height / 2.0, 0.047 if framed else 0.026), _hung)
	if not title.is_empty():
		var wide := maxf(0.16, title.length() * 0.0095 + 0.03)
		box(Vector3(wide, 0.035, 0.006), Vector3(0, -height / 2.0 - 0.17, 0.003), "pent_brass")
		words(title, 0.02, Vector3(0, -height / 2.0 - 0.17, 0.008), Color("1c1408"), "serif")
	if crooked != 0.0:
		is_straight = false
		_hung.rotation.z = deg_to_rad(crooked)
		_handle = handle("Straighten the picture", Vector3(width, height, 0.08), Vector3(0, 0, 0.06), _straighten)


func _straighten(_player: Player) -> void:
	if is_straight:
		return
	is_straight = true
	_handle.enabled = false
	sound("click", Vector3.ZERO, -18.0, 0.7)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hung, ^"rotation:z", deg_to_rad(-0.8), 0.7)
	tween.tween_property(_hung, ^"rotation:z", 0.0, 0.35)
