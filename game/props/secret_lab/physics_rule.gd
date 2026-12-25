extends Prop
## A slide rule a yard long, from a classroom. Slide the middle and move the glass.
## C against D multiplies.

const WIDE := 1.1
const SCALE := WIDE / 2048.0
const DECADE := 1920.0 * SCALE
const START := (64.0 - 1024.0) * SCALE # Where 1 is, from the middle.

var slid := 0.0 # Log of the number on D under C's 1, from 0 to 1.
var hair := 0.3010 # Log of the number on D under the hairline.

var _slide: Node3D
var _glass: Node3D
var _station: PropStation
var _told := ""


func _ready() -> void:
	remember()
	var top := pivot(Vector3(0, 0.13, 0))
	top.rotation.x = deg_to_rad(-52.0)
	LabPhysicsKit.panel(self, "rule_top", WIDE, Vector3(0, 0.0435, 0.012), top)
	LabPhysicsKit.panel(self, "rule_bottom", WIDE, Vector3(0, -0.0435, 0.012), top)
	rounded(Vector3(WIDE + 0.03, 0.037, 0.02), 0.004, Vector3(0, 0.0435, 0.001), "#d9cfae r0.5", top)
	rounded(Vector3(WIDE + 0.03, 0.037, 0.02), 0.004, Vector3(0, -0.0435, 0.001), "#d9cfae r0.5", top)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.022, 0.128, 0.026), 0.003, Vector3(side * (WIDE / 2.0 + 0.014), 0, 0.001), "#b9bcbd r0.3 m0.9", top)
	_slide = pivot(Vector3.ZERO, top)
	rounded(Vector3(WIDE, 0.05, 0.016), 0.002, Vector3.ZERO, "#e4dabb r0.5", _slide)
	LabPhysicsKit.panel(self, "rule_slide", WIDE, Vector3(0, 0, 0.0095), _slide)
	_glass = pivot(Vector3(0, 0, 0.018), top)
	for y: float in [-0.07, 0.07]:
		rounded(Vector3(0.075, 0.012, 0.012), 0.003, Vector3(0, y, -0.002), "#b9bcbd r0.3 m0.9", _glass)
	box(Vector3(0.0009, 0.132, 0.0006), Vector3.ZERO, "#c0281e r0.5", _glass)
	box(Vector3(0.07, 0.13, 0.001), Vector3(0, 0, -0.001), "#dfe8e6 r0.05 a0.12", _glass)
	_station = station("Use the slide rule", "[A] [D]  Slide      [W] [S]  Move the glass      Hold [Space]  Slowly      [Esc]  Step back",
			Vector3(WIDE, 0.2, 0.2), Vector3(0, 0.1, 0.02), Vector3(0, 0.42, 0.32), Vector3(0, 0.13, 0.0))
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_show()
	set_process(false)


func capture() -> Variant:
	return {"slid": snappedf(slid, 0.0001), "hair": snappedf(hair, 0.0001)}


func restore(state: Variant) -> void:
	slid = clampf(float((state as Dictionary).get("slid", 0.0)), 0.0, 1.0)
	hair = clampf(float((state as Dictionary).get("hair", 0.3)), 0.0, 1.0)
	_show()


## The sum it shows now, or "" where C runs out past the glass.
func reading() -> String:
	if hair < slid - 0.0001:
		return "D  %.2f" % pow(10.0, hair)
	return "%.2f  x  %.2f  =  %.2f" % [pow(10.0, slid), pow(10.0, hair - slid), pow(10.0, hair)]


func _process(delta: float) -> void:
	var stick := _station.stick() * delta * (0.03 if _station.is_held() else 0.22)
	if stick != Vector2.ZERO:
		var before := floori(slid * 40.0) + floori(hair * 40.0)
		slid = clampf(slid + stick.x, 0.0, 1.0)
		hair = clampf(hair - stick.y, 0.0, 1.0)
		if floori(slid * 40.0) + floori(hair * 40.0) != before:
			sound("lab_physics_slide", Vector3(0, 0.15, 0), -22.0, 1.5)
		_show()
	elif reading() != _told: # Read out once it is still.
		_told = reading()
		Captions.say(self, _told, 6.0)


func _show() -> void:
	_slide.position.x = slid * DECADE
	_glass.position.x = START + hair * DECADE
