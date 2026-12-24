extends Prop
## The slate. Wipe it and somebody's next drawing goes up. After a lecture, the
## attendance is on it, and nobody saw it written.

const DRAWINGS: Array[String] = ["eyelid", "year", "house"]
const FOLDER := "res://art/textures/hospital_theater/chalk_"

var drawing := 0
var is_blank := false
var is_attendance := false

var _material: ShaderMaterial
var _wipe: Interactable
var _chalk: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_material = ShaderMaterial.new()
	_material.shader = load("res://game/props/hospital/theater_chalk.gdshader") as Shader
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.2, 0.8)
	sheet.material = _material
	var slate := part(sheet, Vector3(0, 1.153, 0.0505))
	slate.rotation.x = deg_to_rad(-6.0)
	_wipe = handle("Wipe the slate", Vector3(0.24, 0.16, 0.14), Vector3(0.38, 0.75, 0.1), func(_by: Player) -> void: _change(true))
	_chalk = handle("Take the chalk", Vector3(1.0, 0.72, 0.1), Vector3(-0.05, 1.18, 0.06), func(_by: Player) -> void: _change(not is_blank))
	_show()
	FloorManager.when_complete(func() -> void:
		var house := HospitalTheater.of(self)
		var hospital := Hospital.of(self)
		if house != null and hospital != null:
			house.lecture_changed.connect(func() -> void:
				if house.step == "asleep":
					hospital.when_unseen(self, Vector3(0, 1.15, 0.05), func() -> void:
						is_attendance = true
						is_blank = false
						_show())))


## Wipes, or if it is blank, writes the next one.
func _change(wiping: bool) -> void:
	if _busy or (wiping and is_blank):
		return
	_busy = true
	if wiping:
		sound("hospital_theater_wipe", Vector3(0, 1.15, 0.1), -10.0)
	else:
		if not is_attendance:
			drawing = (drawing + 1) % DRAWINGS.size()
		is_attendance = false
		_set_picture()
		sound("hospital_theater_chalk", Vector3(0, 1.15, 0.1), -9.0)
	is_blank = wiping
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _material.set_shader_parameter(&"shown", t), 1.0 if wiping else 0.0, 0.0 if wiping else 1.0, 1.2 if wiping else 1.7)
	tween.tween_callback(func() -> void:
		_busy = false
		_show())


func _set_picture() -> void:
	_material.set_shader_parameter(&"drawing", load(FOLDER + ("attendance" if is_attendance else DRAWINGS[drawing]) + ".webp"))


func _show() -> void:
	_set_picture()
	_material.set_shader_parameter(&"shown", 0.0 if is_blank else 1.0)
	_chalk.prompt = "Take the chalk" if is_blank else "Wipe the slate"
	_wipe.collision_layer = 0 if is_blank else Interactable.LAYER


func capture() -> Variant:
	return {"drawing": drawing, "blank": is_blank, "attendance": is_attendance}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	drawing = clampi(int(saved.get("drawing", 0)), 0, DRAWINGS.size() - 1)
	is_blank = bool(saved.get("blank", false))
	is_attendance = bool(saved.get("attendance", false))
	_show()
