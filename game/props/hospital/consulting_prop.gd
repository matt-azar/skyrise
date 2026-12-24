class_name HospitalConsultingProp
extends Prop
## What Dr. Farrow's things have in common: his voice, the visitor's chart, and
## waiting that ends when the visitor leaves.

const VOICE := &"hospital_consulting_voice" ## Whoever speaks for him has `say(line)`.
const INK := "#2a2622 r0.8"
const PLASTER := "#e6d8bd r0.75"
const BIRCH := "#c39a66 r0.5" # The wood's own texture would swim on things that move.
const STEEL := "#b9bcbc r0.28 m0.85"
const BRASS := "#b58a3e r0.32 m0.85"
const COBALT := "#17307f r0.22"
const ENAMEL := "#ece9de r0.22"
const OXBLOOD := "#5a1a14 r0.45"
const PAPER := "#ece4cc r0.9"

## Changes whenever something starts or ends, so that whatever waited knows.
var _round := 0


func say(line: String) -> void:
	get_tree().call_group(VOICE, &"speak", "hospital_consulting/" + line)


func hush() -> void:
	get_tree().call_group(VOICE, &"hush")


## Waits, and says whether the same visitor is still at it.
func still_here(seconds: float) -> bool:
	var mine := _round
	await get_tree().create_timer(seconds, false).timeout
	return is_inside_tree() and mine == _round


func write_on_chart(test: String, result: String) -> void:
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.record(test, result)
		hospital.tell(&"tested", {"test": test})


## Something kept for the whole room, such as the doctor's glasses.
func recall(key: String, fallback: Variant = null) -> Variant:
	var hospital := Hospital.of(self)
	return hospital.memory.get("consulting_" + key, fallback) if hospital != null else fallback


func keep(key: String, value: Variant) -> void:
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.memory["consulting_" + key] = value


## A drawer that slides out toward +Z. `at` is the middle of its front. What `inside`
## adds to a pivot on the drawer's floor is seen when it is out, and `told` is said.
func drawer(size: Vector3, at: Vector3, paint: String, told: String, inside := Callable()) -> Node3D:
	var tray := pivot(at)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(size.x, size.y, 0.02), 0.006, Vector3.ZERO, paint)
	made.rounded(Vector3(minf(size.x * 0.4, 0.13), 0.014, 0.022), 0.006, Vector3(0, 0, 0.022), STEEL)
	made.box(Vector3(size.x - 0.03, 0.01, size.z), Vector3(0, -size.y / 2.0 + 0.012, -size.z / 2.0), BIRCH)
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.01, size.y - 0.04, size.z), Vector3(side * (size.x / 2.0 - 0.02), -0.012, -size.z / 2.0), BIRCH)
	part(made.build(), Vector3.ZERO, tray)
	var things := pivot(Vector3(0, -size.y / 2.0 + 0.018, -size.z / 2.0), tray)
	if inside.is_valid():
		inside.call(things)
	things.hide() # Nothing in a shut drawer is drawn.
	var state := {"out": false}
	var pull := Interactable.new()
	pull.prompt = "Open the drawer"
	pull.position = Vector3(0, 0, 0.02)
	tray.add_child(pull)
	Blocks.add_shape(pull, "Shape", Vector3(size.x, size.y, 0.06), Vector3.ZERO)
	pull.used.connect(func(_player: Player) -> void:
		state.out = not state.out
		pull.prompt = "Close the drawer" if state.out else "Open the drawer"
		sound("drawer_open" if state.out else "drawer_close", at, -12.0, randf_range(0.95, 1.05))
		things.show()
		var slide := create_tween()
		slide.tween_property(tray, ^"position:z", at.z + (size.z * 0.62 if state.out else 0.0), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		slide.tween_callback(func() -> void: things.visible = state.out)
		if state.out and not told.is_empty():
			Captions.say(self, told))
	return tray
