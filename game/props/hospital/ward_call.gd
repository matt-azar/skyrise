extends Prop
## The lamp over a bed: a little cobalt dome that lights when its button is pressed.
## Under the star lantern the ten of them glow faintly.

const DOME := Vector3(0, 0.07, 0.03)

@export var bed := 1

var is_lit := false

var _glow: MeshInstance3D
var _paint: StandardMaterial3D
var _starry := 0.0


func _ready() -> void:
	_paint = StandardMaterial3D.new()
	_paint.albedo_color = Color("2a56e0")
	_paint.roughness = 0.15
	_paint.emission_enabled = true
	_paint.emission = Color("4f86ff")
	_paint.emission_energy_multiplier = 0.0
	_glow = part(HotelParts.shared("hospital_ward_dome", func() -> Array:
		return [HotelParts.turned(HotelParts.lathe([Vector2(0.036, 0), Vector2(0.035, 0.018), Vector2(0.024, 0.036), Vector2(0, 0.043)] as Array[Vector2], 0, 0, 0, "#17307f r0.1"), Vector3(90, 0, 0))]), DOME)
	_glow.material_override = _paint
	FloorManager.when_complete(func() -> void:
		var ward := HospitalWard.of(self)
		if ward == null:
			return
		ward.called.connect(func(which: int, on: bool) -> void:
			if which == bed:
				is_lit = on
				if on:
					sound("hospital_ward_call", DOME, -14.0)
				_show())
		ward.starry.connect(func(amount: float) -> void:
			_starry = amount
			_show()))


func _show() -> void:
	_paint.emission_energy_multiplier = 3.0 if is_lit else _starry * 0.5
