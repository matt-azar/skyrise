class_name DinerJukePlayer
extends Prop
## A portable record player on the counter, for trying a 45 before you buy it. The Stardial keeps its voice down.

const SOUND := DinerJukeRecords.SOUND
const PLATTER := Vector3(-0.045, 0.142, 0.01)
const POST := Vector3(0.125, 0.15, -0.09)

var slot := -1
var flip := 0
var playing := false

var _speaker: AudioStreamPlayer3D
var _disc: Node3D
var _label: MeshInstance3D
var _arm: Node3D
var _use: Interactable


func _ready() -> void:
	remember()
	var still := BowlingAssembly.new()
	still.cylinder(0.082, 0.01, PLATTER - Vector3(0, 0.006, 0), "#3a3a40 r0.8")
	still.cylinder(0.0178, 0.012, PLATTER + Vector3(0, 0.004, 0), "#c4202b r0.3")
	still.cylinder(0.014, 0.03, POST, "chrome")
	still.cylinder(0.013, 0.014, Vector3(0.13, 0.142, 0.11), "#f6ecd2 r0.3")
	still.cylinder(0.013, 0.014, Vector3(0.13, 0.142, 0.07), "#f6ecd2 r0.3")
	part(still.build(), Vector3.ZERO)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.22
	_disc = pivot(PLATTER + Vector3(0, 0.002, 0))
	var flat := pivot(Vector3.ZERO, _disc)
	flat.rotation.x = -PI / 2.0
	part(DinerJukeDisc.mesh(paint, 32, true), Vector3.ZERO, flat)
	_label = part(DinerJukeDisc.label(0.044, 0.0018), Vector3.ZERO, flat)
	box(Vector3(0.05, 0.007, 0.0004), Vector3(0, 0.03, 0.0022), "#f6ecd2 r0.8", flat)
	_arm = pivot(POST + Vector3(0, 0.02, 0))
	var arm := BowlingAssembly.new()
	arm.tube([Vector3(0, 0, -0.02), Vector3(0, 0, 0.1), Vector3(-0.01, -0.006, 0.13)], 0.005, "#f6ecd2 r0.35")
	arm.rounded(Vector3(0.018, 0.012, 0.03), 0.004, Vector3(-0.012, -0.009, 0.14), "#c4202b r0.3")
	part(arm.build(), Vector3.ZERO, _arm)
	_speaker = loop(SOUND + "flip", Vector3(0, 0.08, 0.16), -3.0, 12.0)
	_speaker.stream = null
	_speaker.unit_size = 2.5
	_speaker.attenuation_filter_cutoff_hz = 3000.0
	_speaker.finished.connect(stop)
	_use = handle("Play a record", Vector3(0.38, 0.3, 0.34), Vector3(0, 0.14, 0), _on_used)
	DinerHopNear.watch(self, 2.5, func(player: Player) -> void: _use.prompt = _prompt(Hands.of(player).item))
	set_process(false)
	_show()


func capture() -> Variant:
	return {"slot": slot, "flip": flip}


func restore(state: Variant) -> void:
	slot = int((state as Dictionary).slot)
	flip = int((state as Dictionary).flip)
	_show()


func _prompt(held: Held) -> String:
	if held != null and held.data.has("slot"):
		return "Play %s here" % held.title
	if playing:
		return "Lift the needle"
	return "Play “%s”" % DinerJukeRecords.title(slot * 2 + flip) if slot >= 0 else "It needs a record"


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.data.has("slot"):
		slot = int(hands.item.data.slot)
		flip = 0
		hands.discard()
		play()
	elif playing:
		stop()
	elif slot >= 0:
		play()


func play() -> void:
	playing = true
	_show()
	_quieten(true)
	sound(SOUND + "needle", PLATTER, -8.0)
	_speaker.stream = Sounds.stream(SOUND + String(DinerJukeRecords.side(slot * 2 + flip).id))
	_speaker.play()
	set_process(true)


## The next time it plays the other side.
func stop() -> void:
	if not playing:
		return
	playing = false
	_speaker.stop()
	flip = 1 - flip
	set_process(false)
	_quieten(false)
	_show()


func _exit_tree() -> void:
	_quieten(false)


func _quieten(on: bool) -> void:
	var box := DinerJukeBox.of(self) if is_inside_tree() else null
	if box != null:
		box.quiet = on


func _process(delta: float) -> void:
	_disc.rotation.y -= delta * TAU * 0.75
	_arm.rotation.y = lerpf(-0.53, -0.76, _speaker.get_playback_position() / maxf(_speaker.stream.get_length(), 1.0))


func _show() -> void:
	_disc.visible = slot >= 0
	_arm.rotation.y = -0.53 if playing else 0.05
	if slot >= 0:
		_label.mesh.surface_set_material(0, Blocks.material(String(DinerJukeRecords.side(slot * 2).color) + " r0.5"))
