class_name CathedralGlassKiln
extends Prop
## The little kiln. Painted glass goes in dull and comes out bright, and can be taken away.

enum { COLD, LOADED, FIRING, DONE }

const HOLE := Vector3(0, 0.98, 0.36)
const SECONDS := 9.0
const DULL := 0.28

var state := COLD
var is_open := false

var _door: Node3D
var _use: Interactable
var _tray: Node3D
var _piece: MeshInstance3D
var _paint: ShaderMaterial
var _light: OmniLight3D
var _roar: AudioStreamPlayer3D
var _coals: MeshInstance3D


func _ready() -> void:
	remember()
	box(Vector3(0.52, 0.36, 0.02), Vector3(0, 0.98, 0.06), "#1b1512 r1")
	_coals = box(Vector3(0.5, 0.02, 0.3), Vector3(0, 0.815, 0.2), "#ff7a2a g1.6")
	_tray = pivot(Vector3(0, 0.88, 0.2))
	box(Vector3(0.44, 0.02, 0.3), Vector3.ZERO, "#3a3532 r0.8 m0.4", _tray)
	_paint = CathedralGlassThings.shining(CathedralGlassThings.SHOP + "roundel.jpg", DULL)
	_piece = part(CathedralGlassThings.quad(Vector2(0.26, 0.26), _paint), Vector3(0, 0.014, 0), _tray)
	_piece.rotation.x = -PI / 2.0
	_door = pivot(Vector3(-0.29, 0.98, 0.42))
	box(Vector3(0.58, 0.42, 0.05), Vector3(0.29, 0, 0), "#2d2b2a r0.6 m0.6", _door)
	box(Vector3(0.06, 0.05, 0.012), Vector3(0.29, 0.06, 0.03), "#ffab5a g0.9", _door)
	for y: float in [-0.14, 0.14]:
		box(Vector3(0.6, 0.035, 0.065), Vector3(0.29, y, 0), "cathedral_iron", _door)
	tube([Vector3(0.52, -0.07, 0.03), Vector3(0.52, -0.05, 0.075), Vector3(0.52, 0.05, 0.075), Vector3(0.52, 0.07, 0.03)], 0.009, "cathedral_iron", _door)
	_light = lamp(Vector3(0, 1.0, 0.75), Color("ff9a4a"), 0.0, 3.2)
	_light.visible = false
	_roar = loop("loop_cathedral_glass_kiln", HOLE, -8.0, 9.0)
	_use = handle("", Vector3(0.62, 0.46, 0.16), Vector3(0, 0.98, 0.46), _on_used)
	_use.name = "Door"
	_show()


func _on_used(player: Player) -> void:
	match state:
		COLD:
			is_open = true
			state = LOADED
			sound("cathedral_glass_kiln_door", HOLE)
			Captions.say(self, "A painted roundel on a bed of whiting. The paint is only dust yet.", 3.5)
		LOADED:
			is_open = false
			state = FIRING
			sound("cathedral_glass_kiln_door", HOLE, 0.0, 0.85)
			_fire()
		FIRING:
			Captions.say(self, "Not yet. Open it now and it cracks.", 2.5)
		DONE:
			if is_open:
				Hands.of(player).take(_fired())
				state = COLD
				is_open = false
				sound("cathedral_glass_slide", HOLE)
			else:
				is_open = true
				sound("cathedral_glass_kiln_door", HOLE)
				Captions.say(self, "The paint has sunk in. It will outlast the wall it goes in.", 3.5)
	_show()


func _fire() -> void:
	_light.visible = true
	_light.light_energy = 0.0
	create_tween().tween_property(_light, "light_energy", 1.1, 2.0)
	_roar.play()
	await get_tree().create_timer(SECONDS, false).timeout
	if state != FIRING:
		return
	state = DONE
	_roar.stop()
	sound("cathedral_glass_done", HOLE)
	Captions.say(self, "Tick, tick. The kiln is cooling.", 2.5)
	_show()


func _fired() -> Held:
	var made := Held.new(&"glass_roundel", "Painted roundel", Vector3(0.26, 0.26, 0.02))
	var pane := MeshInstance3D.new()
	pane.mesh = CathedralGlassThings.quad(Vector2(0.24, 0.24), CathedralGlassThings.shining(CathedralGlassThings.SHOP + "roundel.jpg", 1.05))
	pane.position.y = 0.12
	made.add_child(pane)
	made.verb = "Hold it up"
	made.pose = Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.2, -0.3, -0.5))
	made.on_use = func(by: Player) -> void:
		var up := made.pose.origin.x > 0.1
		made.pose = Transform3D(Basis.IDENTITY, Vector3(0, -0.12, -0.3)) if up else Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.2, -0.3, -0.5))
		made.transform = made.pose
		made.verb = "Lower it" if up else "Hold it up"
		Hands.of(by).describe()
	return made


func _show() -> void:
	const PROMPTS: Array[String] = ["Open the kiln", "Shut it and fire it", "Wait for the kiln", "Open the kiln"]
	_use.prompt = "Take the roundel" if state == DONE and is_open else PROMPTS[state]
	_tray.visible = is_open or state == LOADED
	_tray.position.z = 0.2 if not is_open else 0.3
	_paint.set_shader_parameter(&"glow", 1.05 if state == DONE else DULL)
	_coals.visible = state == FIRING or state == DONE
	if state != FIRING:
		_light.visible = false
	create_tween().tween_property(_door, "rotation:y", -1.95 if is_open else 0.0, 0.5).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"state": DONE if state == FIRING else state, "open": is_open}


func restore(saved: Dictionary) -> void:
	state = clampi(int(saved.get("state", COLD)), COLD, DONE)
	is_open = bool(saved.get("open", false))
	_show()
