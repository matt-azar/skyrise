class_name RomeCaesarAltar
extends Prop
## The household altar: wine to pour and incense to burn, while the coals are alight.

var poured := 0
var burned := 0

var _flame: MeshInstance3D
var _light: OmniLight3D
var _jug: Node3D
var _stream: MeshInstance3D
var _smoke: ShaderMaterial
var _strength := 0.0
var _flare := 0.0
var _busy := false


func _ready() -> void:
	_flame = RomeFlame.add(self, Vector3(0, 1.13, 0), 0.2)
	_light = lamp(Vector3(0, 1.4, 0.1), Color("ffae62"), 0.8, 4.5)
	_jug = pivot(Vector3(-0.27, 1.06, 0.13))
	lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.055, 0.05), Vector2(0.05, 0.1), Vector2(0.02, 0.14), Vector2(0.02, 0.17), Vector2(0.034, 0.19), Vector2(0.026, 0.19), Vector2(0, 0.15)] as Array[Vector2], Vector3.ZERO, "#7a5a30 r0.42 m0.85", _jug)
	tube([Vector3(-0.03, 0.17, 0), Vector3(-0.075, 0.16, 0), Vector3(-0.075, 0.09, 0), Vector3(-0.05, 0.06, 0)] as Array[Vector3], 0.005, "#7a5a30 r0.42 m0.85", _jug)
	_stream = cylinder(0.006, 0.2, Vector3(0, 1.25, 0.02), "#4a0c14 r0.1")
	_stream.visible = false
	var card := QuadMesh.new()
	card.size = Vector2(1.1, 2.3)
	card.center_offset = Vector3(0, 1.15, 0)
	_smoke = RomeCaesarHouse.painted("smoke")
	card.material = _smoke
	var smoke := part(card, Vector3(0, 1.16, 0))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	handle("Pour wine for the gods", Vector3(0.2, 0.26, 0.2), Vector3(-0.27, 1.16, 0.13), func(_player: Player) -> void: _pour())
	handle("Put incense on the coals", Vector3(0.18, 0.14, 0.18), Vector3(0.27, 1.12, 0.13), func(_player: Player) -> void: _burn())
	remember()
	set_process(false)


func _pour() -> void:
	if _busy:
		return
	_busy = true
	poured += 1
	var home := _jug.position
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(_jug, "position", Vector3(-0.13, 1.33, 0.03), 0.5)
	tip.parallel().tween_property(_jug, "rotation:z", deg_to_rad(-104), 0.6)
	await tip.finished
	_stream.visible = true
	sound("rome_caesar_pour", Vector3(0, 1.2, 0), -6.0)
	sound("rome_caesar_hiss", Vector3(0, 1.2, 0), -10.0)
	_flare = 1.0
	set_process(true)
	await get_tree().create_timer(1.3, false).timeout
	_stream.visible = false
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(_jug, "rotation:z", 0.0, 0.4)
	back.parallel().tween_property(_jug, "position", home, 0.55)
	Captions.say(self, "The flame stands up straight." if RomeCaesarHouse.has_heart(self) else "The flame leans away from it.", 3.5)
	RomeCaesarHouse.omen(self, "wine", "The flame stood up." if RomeCaesarHouse.has_heart(self) else "The flame leaned away.")
	await back.finished
	_busy = false


func _burn() -> void:
	burned += 1
	_strength = 1.0
	_flare = maxf(_flare, 0.4)
	sound("rome_caesar_hiss", Vector3(0, 1.2, 0), -14.0, 1.3)
	set_process(true)
	Captions.say(self, "The smoke goes straight up. The gods are home." if RomeCaesarHouse.has_heart(self) else "The smoke goes up, thinks, and turns toward the Capitol.", 4.0)
	RomeCaesarHouse.omen(self, "smoke", "The smoke went straight up." if RomeCaesarHouse.has_heart(self) else "The smoke went to the Capitol.")


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 0.0, delta / 26.0)
	_flare = move_toward(_flare, 0.0, delta / 2.4)
	_smoke.set_shader_parameter(&"amount", smoothstep(0.0, 0.5, _strength))
	_flame.scale = Vector3.ONE * (1.0 + 0.9 * _flare)
	_light.light_energy = 0.8 + 0.9 * _flare
	if _strength <= 0.0 and _flare <= 0.0:
		set_process(false)


func capture() -> Dictionary:
	return {"poured": poured, "burned": burned}


func restore(state: Dictionary) -> void:
	poured = int(state.get("poured", 0))
	burned = int(state.get("burned", 0))
