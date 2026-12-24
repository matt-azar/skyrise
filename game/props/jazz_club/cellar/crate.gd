class_name LullCellarCrate
extends Prop
## A crate marked THREAD. Under the lid there is thread. Under the thread there isn't.

const SIZE := Vector3(0.78, 0.42, 0.52)

@export var top := 0.0 ## How high the crate stands.

var stage := 0 ## Shut, open, or the tray of thread lifted out.

var _lid: Node3D
var _tray: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var y := top
	var pine := "#a5845a r0.85"
	var worn := "#967549 r0.88"
	var weld := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			weld.box(Vector3(SIZE.x, 0.13, 0.018), Vector3(0, y + 0.075 + i * 0.137, side * (SIZE.z / 2.0 - 0.009)), pine if i % 2 == 0 else worn)
			weld.box(Vector3(0.018, 0.13, SIZE.z - 0.036), Vector3(side * (SIZE.x / 2.0 - 0.009), y + 0.075 + i * 0.137, 0), worn if i % 2 == 0 else pine)
		for x: float in [-1.0, 1.0]:
			weld.box(Vector3(0.06, SIZE.y, 0.014), Vector3(x * (SIZE.x / 2.0 - 0.03), y + SIZE.y / 2.0, side * (SIZE.z / 2.0 + 0.006)), pine)
	weld.box(Vector3(SIZE.x - 0.03, 0.014, SIZE.z - 0.03), Vector3(0, y + 0.012, 0), "#5a452c r0.95")
	weld.text("THREAD", 0.13, Vector3(0, y + 0.225, SIZE.z / 2.0 + 0.0012), "#241c16 r0.9", "sign")
	weld.text("WHITE · 40 COUNT · KEEP UPRIGHT", 0.028, Vector3(0, y + 0.115, SIZE.z / 2.0 + 0.0012), "#241c16 r0.9", "sign")
	for i: int in 12: # Bottles in straw, necks up.
		var at := Vector3(-0.275 + (i % 4) * 0.183, y + 0.02, -0.15 + (i / 4) * 0.15)
		weld.lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.038, 0.16), Vector2(0.014, 0.21), Vector2(0.0135, 0.27), Vector2(0.017, 0.272), Vector2(0.016, 0.285), Vector2(0, 0.286)], at, ["#2a4a34 r0.1", "#5a3a1a r0.1", "#39513e r0.1"][i % 3], Vector3.ZERO, 12)
		weld.cylinder(0.0145, 0.02, at + Vector3(0, 0.288, 0), ["#8a2f24 r0.4", "#b8924e r0.4", "#1c2440 r0.4"][i % 3], Vector3.ZERO, 10)
	weld.box(Vector3(SIZE.x - 0.05, 0.1, SIZE.z - 0.05), Vector3(0, y + 0.07, 0), "#b49a5e r1")
	part(weld.build(), Vector3.ZERO)
	Blocks.add_shape(self, "CrateShape", SIZE, Vector3(0, y + SIZE.y / 2.0, 0))
	_tray = pivot(Vector3(0, y + 0.335, 0))
	var spools := BowlingAssembly.new()
	spools.box(Vector3(SIZE.x - 0.05, 0.008, SIZE.z - 0.05), Vector3(0, 0, 0), "#8a7048 r0.9")
	for i: int in 40:
		var at := Vector3(-0.324 + (i % 8) * 0.0925, 0.004, -0.19 + (i / 8) * 0.095)
		var color: String = ["#efe9da r0.9", "#e6dfca r0.9", "#f4efe2 r0.9", "#18203f r0.9", "#b8432c r0.9"][0 if i % 11 else 3 + i % 2]
		spools.cylinder(0.034, 0.008, at + Vector3(0, 0.004, 0), "#b08a5c r0.7", Vector3.ZERO, 12)
		spools.cylinder(0.029, 0.044, at + Vector3(0, 0.03, 0), color, Vector3.ZERO, 12)
		spools.cylinder(0.034, 0.008, at + Vector3(0, 0.056, 0), "#b08a5c r0.7", Vector3.ZERO, 12)
		spools.cylinder(0.008, 0.001, at + Vector3(0, 0.0606, 0), "#2a1a10 r1", Vector3.ZERO, 8)
	part(spools.build(), Vector3.ZERO, _tray)
	_lid = pivot(Vector3(0, y + SIZE.y, -SIZE.z / 2.0))
	var lid := BowlingAssembly.new()
	for i: int in 4:
		lid.box(Vector3(SIZE.x + 0.02, 0.016, 0.127), Vector3(0, 0.008, 0.066 + i * 0.1305), worn if i % 2 == 0 else pine)
	for x: float in [-0.28, 0.28]:
		lid.box(Vector3(0.06, 0.014, SIZE.z - 0.02), Vector3(x, 0.022, SIZE.z / 2.0), pine)
	part(lid.build(), Vector3.ZERO, _lid)
	_handle = handle("", Vector3(SIZE.x, SIZE.y + 0.1, SIZE.z + 0.06), Vector3(0, y + SIZE.y / 2.0 + 0.04, 0), func(_by: Player) -> void: _use())
	_show(true)


func _use() -> void:
	stage = (stage + 1) % 3
	sound("jazz_cellar_lid", Vector3(0, top + SIZE.y, 0), -8.0, [0.85, 1.0, 1.15][stage])
	if stage == 1:
		Captions.say(self, "Thread. White, mostly. Exactly what it says.")
	elif stage == 2:
		sound("hotel_clink", Vector3(0, top + 0.3, 0), -12.0)
		Captions.say(self, "Twelve bottles, packed in straw. Also forty count, in a way.")
	_show()


func _show(instant := false) -> void:
	_handle.prompt = ["Lift the lid", "Lift out the thread", "Close the crate"][stage]
	var time := 0.01 if instant else 0.5
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lid, ^"rotation:x", -1.65 if stage > 0 else 0.0, time).set_delay(0.0 if stage > 0 or instant else 0.45)
	tween.tween_property(_tray, ^"position", Vector3(0, top + 0.335, 0) if stage < 2 else Vector3(0.0, top + 0.62, -0.33), time)
	tween.tween_property(_tray, ^"rotation:x", 0.0 if stage < 2 else 1.1, time)


func capture() -> Variant:
	return stage


func restore(state: Variant) -> void:
	stage = clampi(int(state), 0, 2)
	_show(true)
