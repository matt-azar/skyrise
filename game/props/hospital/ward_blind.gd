class_name HospitalWardBlind
extends Prop
## A window's roller blind. One window also has a smear on it, which Mr. Lindgren in
## bed 8, a window washer, can see from where he lies. The origin is on the floor at
## the wall's face, in the middle of the window.

const TOP := 2.82
const WIDE := 2.06
const LONG := 1.86
const RUBS := 3
const STOPS: Array[float] = [0.12, 0.55, 1.0]

@export var smear := false

var pulled := 0
var rubs := 0

var _cloth: MeshInstance3D
var _bar: Node3D
var _handle: Interactable
var _spot: MeshInstance3D
var _paint: StandardMaterial3D
var _wipe: Interactable


func _ready() -> void:
	remember()
	part(HotelParts.shared("hospital_ward_roller", func() -> Array:
		return [HotelParts.turned(HotelParts.cylinder(0.05, WIDE, 0, TOP - WIDE / 2.0, 0.045, "#e2d8bc r0.9"), Vector3(0, 0, 90)),
				HotelParts.box(0.02, 0.09, 0.08, -WIDE / 2.0 - 0.01, TOP - 0.045, 0.04, "#b9bcbc r0.28 m0.85"), HotelParts.box(0.02, 0.09, 0.08, WIDE / 2.0 + 0.01, TOP - 0.045, 0.04, "#b9bcbc r0.28 m0.85")]), Vector3.ZERO)
	_cloth = part(HotelParts.shared("hospital_ward_blind", func() -> Array: return [HotelParts.box(WIDE - 0.05, 1.0, 0.003, 0, -1.0, 0, "#e2d8bc r0.9")]), Vector3(0, TOP, 0.062))
	_bar = pivot(Vector3(0, 0, 0.062))
	part(HotelParts.shared("hospital_ward_blind_bar", func() -> Array:
		return [HotelParts.box(WIDE - 0.04, 0.026, 0.012, 0, 0, 0, "#17307f r0.4", 0.004), HotelParts.tube([Vector3(0, 0, 0), Vector3(0, -0.1, 0)] as Array[Vector3], 0.002, "#ddd3ba r1"),
				HotelParts.tube([Vector3(0.016, -0.115, 0), Vector3(0, -0.1, 0), Vector3(-0.016, -0.115, 0), Vector3(0, -0.132, 0), Vector3(0.016, -0.115, 0)] as Array[Vector3], 0.003, "#ddd3ba r1")]), Vector3.ZERO, _bar)
	_handle = handle("", Vector3(0.6, 0.2, 0.14), Vector3(0, 0, 0.0), func(_player: Player) -> void:
		var from := STOPS[pulled]
		pulled = (pulled + 1) % STOPS.size()
		sound("radio_blinds", Vector3(0, 2, 0.1), -14.0, 1.2 if pulled == 0 else 1.0)
		create_tween().tween_method(_pose, from, STOPS[pulled], 0.7 if pulled > 0 else 0.45).set_trans(Tween.TRANS_SINE)
		_show(), _bar)
	if smear:
		_make_smear()
	Blocks.light_from_probes(self)
	_pose(STOPS[pulled])
	_show()


func capture() -> Variant:
	return {"pulled": pulled, "rubs": rubs}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	pulled = clampi(int(saved.get("pulled", 0)), 0, STOPS.size() - 1)
	rubs = int(saved.get("rubs", 0))
	_pose(STOPS[pulled])
	_show()


func _pose(amount: float) -> void:
	_cloth.scale.y = LONG * amount
	_bar.position.y = TOP - LONG * amount - 0.02


func _show() -> void:
	_handle.prompt = ["Pull down the blind", "Pull the blind all the way", "Let the blind up"][pulled]
	if smear:
		_paint.albedo_color.a = 0.5 * maxf(0.0, 1.0 - rubs / float(RUBS))
		_spot.visible = rubs < RUBS
		HotelParts.allow(_wipe, rubs < RUBS)


## A thumb, once, and somebody's sleeve.
func _make_smear() -> void:
	var picture := Image.create(128, 96, false, Image.FORMAT_RGBA8)
	var grain := FastNoiseLite.new()
	grain.seed = 8
	grain.frequency = 0.06
	for y: int in 96:
		for x: int in 128:
			var at := Vector2(x / 128.0 - 0.5, y / 96.0 - 0.5)
			at.y += at.x * at.x * 1.1 - 0.12
			var strokes := 0.6 + 0.4 * grain.get_noise_2d(x * 0.35, y * 4.0)
			var body := exp(-pow(at.x / 0.27, 4.0) - pow(at.y / 0.16, 2.0))
			picture.set_pixel(x, y, Color(1, 1, 1, clampf(body * strokes * 1.3, 0.0, 1.0)))
	_paint = StandardMaterial3D.new()
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.albedo_color = Color(0.86, 0.9, 1.0, 0.5)
	_paint.albedo_texture = ImageTexture.create_from_image(picture)
	_spot = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.42)
	quad.material = _paint
	_spot.mesh = quad
	_spot.position = Vector3(0.18, 1.56, -0.1)
	add_child(_spot)
	_wipe = handle("Wipe the smear", Vector3(0.7, 0.5, 0.05), Vector3(0.18, 1.56, 0.02), func(_player: Player) -> void:
		rubs += 1
		sound("aquarium_squeak", Vector3(0.2, 1.5, 0), -16.0, 0.9 + rubs * 0.12)
		if rubs >= RUBS:
			var ward := HospitalWard.of(self)
			if ward != null:
				ward.did(8)
		var from := _paint.albedo_color.a
		_show()
		var left := _paint.albedo_color.a
		_paint.albedo_color.a = from
		_spot.show()
		var fading := create_tween()
		fading.tween_property(_paint, ^"albedo_color:a", left, 0.5)
		fading.tween_callback(_show))
	FloorManager.when_complete(func() -> void:
		var ward := HospitalWard.of(self)
		if ward != null:
			ward.round_began.connect(func() -> void:
				rubs = 0
				_show()))
