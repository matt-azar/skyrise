extends LullBackProp
## A window covering that opens: a green roller blind, or a pair of curtains. The origin is on
## the floor at the wall, facing the room.

@export_enum("blind", "curtains") var kind := "blind"
@export var width := 1.8
@export var bottom := 0.3
@export var top := 3.32
@export var cloth := "jazz_velvet_loose"
@export var shut := true

var _open: LullBackOpener
var _sheet: Node3D
var _halves: Array[Node3D] = []


func _ready() -> void:
	remember()
	var drop := top - bottom
	if kind == "blind":
		var roll := cylinder(0.034, width, Vector3(0, top, 0.07), "#d6cba6 r0.9")
		roll.rotation.z = PI / 2.0
		_sheet = pivot(Vector3(0, top, 0.075))
		box(Vector3(width - 0.03, 1.0, 0.002), Vector3(0, -0.5, 0), "#3f5a48 r0.9", _sheet)
		var pull := pivot(Vector3(0, -1.0, 0), _sheet)
		_halves.append(pull)
		box(Vector3(width - 0.03, 0.03, 0.012), Vector3.ZERO, "#8a5f3a r0.6", pull)
		tube([Vector3(0, 0, 0.004), Vector3(0, -0.11, 0.004)], 0.002, "#e6dabd r0.9", pull)
		ball(0.012, Vector3(0, -0.12, 0.004), "#e6dabd r0.6", pull)
	else:
		tube([Vector3(-width / 2.0 - 0.1, top, 0.1), Vector3(width / 2.0 + 0.1, top, 0.1)], 0.014, "#b8924e r0.32 m0.9")
		for side: float in [-1.0, 1.0]:
			ball(0.026, Vector3(side * (width / 2.0 + 0.11), top, 0.1), "#b8924e r0.32 m0.9")
			var half := pivot(Vector3(side * width / 4.0, top - 0.02, 0.1))
			part(BarMesh.shared("lull back drape %s %s" % [cloth, drop], func() -> Mesh:
				return LullBackCloth.drape(drop, 6, 0.035, Blocks.material(cloth))), Vector3.ZERO, half)
			_halves.append(half)
	_open = opener("Raise the blind" if kind == "blind" else "Open the curtains", "Pull down the blind" if kind == "blind" else "Close the curtains",
			Vector3(width * 0.9, 1.5, 0.08), Vector3(0, 1.5, 0.1), self, func(t: float) -> void:
			if kind == "blind":
				var long := lerpf(drop, 0.34, t)
				_sheet.scale.y = long
				_halves[0].scale.y = 1.0 / long
			else:
				for i: int in 2:
					var side := i * 2.0 - 1.0
					var wide := lerpf(width / 2.0 + 0.04, 0.24, t)
					_halves[i].scale.x = wide
					_halves[i].position.x = side * (lerpf(width / 4.0, width / 2.0 + 0.02 - 0.1, t)), ["hotel_curtain", "hotel_curtain"], 0.8)
	_open.turn(not shut, true)


func capture() -> Variant:
	return _open.is_open


func restore(state: Variant) -> void:
	_open.turn(bool(state), true)
