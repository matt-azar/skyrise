extends GreenhouseBed
## An iron rack with a grow lamp over each shelf. The dial on its side sets the
## color of both, and the plants remember what they grew under.

const LAMP := &"lamp"
const SHELVES: Array[float] = [0.7, 1.32]
const COLORS: Dictionary[String, Color] = {"white": Color("fff0d8"), "red": Color("ff4058"), "blue": Color("5a78ff"), "off": Color("20242a")}
const WORDS: Dictionary[String, String] = {"white": "white", "red": "red", "blue": "blue", "off": "off"}
const DIAL := Vector3(0.86, 1.2, 0.17)

var _lights: Array[OmniLight3D] = []
var _tubes: StandardMaterial3D
var _knob: Node3D
var _dial: Interactable
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	_tubes = StandardMaterial3D.new()
	_tubes.emission_enabled = true
	_tubes.roughness = 0.3
	var earth := Blocks.rounded_mesh(Vector3(0.272, 0.03, 0.262), 0.01, "#2a1f18 r0.95")
	for shelf: float in SHELVES:
		for i: int in 4:
			add_plot(Vector3(-0.54 + i * 0.36, shelf + 0.075, 0.0), earth, Vector3(0.3, 0.38, 0.3))
		for side: float in [-1.0, 1.0]:
			var strip := part(Shapes.tube(PackedVector3Array([Vector3(-0.68, 0, 0), Vector3(0.68, 0, 0)]), 0.013, _tubes, 8), Vector3(0, shelf + 0.52, side * 0.07))
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lights.append(lamp(Vector3(0, shelf + 0.44, 0.05), Color.WHITE, 0.9, 1.7))
	_knob = pivot(DIAL)
	var turned := pivot(Vector3.ZERO, _knob)
	turned.rotation.x = PI / 2.0
	cylinder(0.03, 0.022, Vector3(0, 0.011, 0), "#22382f r0.5 m0.4", turned)
	cylinder(0.022, 0.012, Vector3(0, 0.028, 0), "#b8924a r0.3 m0.9", turned)
	box(Vector3(0.005, 0.026, 0.004), Vector3(0, 0.012, 0.036), "#ece6d2 r0.35", _knob)
	for i: int in 4:
		var way := Vector3(sin(_turn(i)), cos(_turn(i)), 0)
		var form := GreenhouseBotany.FORMS[i]
		ball(0.0065, DIAL + way * 0.05, "#%s r0.3%s" % [COLORS[form].to_html(false), "" if form == "off" else " g0.6"])
	_hum = loop("loop_greenhouse_lamps", Vector3(0, 1.2, 0), -26.0, 5.0)
	_dial = handle("", Vector3(0.16, 0.16, 0.1), DIAL + Vector3(0, 0, 0.03), func(_player: Player) -> void: turn_dial())
	begin()
	_garden.changed.connect(func(key: StringName) -> void:
		if key == LAMP:
			_shine())
	_shine()


func light() -> String:
	var set_to := String(Garden.of(self).value(LAMP, "white"))
	return set_to if set_to in GreenhouseBotany.FORMS else "white"


func turn_dial() -> void:
	catch_up() # What grew until now grew under the old light.
	var next := (GreenhouseBotany.FORMS.find(light()) + 1) % GreenhouseBotany.FORMS.size()
	sound("greenhouse_dial", DIAL, -6.0)
	_garden.put(LAMP, GreenhouseBotany.FORMS[next])


func _turn(place: int) -> float:
	return deg_to_rad(-60.0 + place * 40.0)


func _shine() -> void:
	var now := light()
	var on := now != "off"
	_tubes.albedo_color = COLORS[now] if on else Color("c8ccc8")
	_tubes.emission = COLORS[now]
	_tubes.emission_energy_multiplier = 2.6 if on else 0.0
	for lit: OmniLight3D in _lights:
		lit.visible = on
		lit.light_color = COLORS[now]
	var next := GreenhouseBotany.FORMS[(GreenhouseBotany.FORMS.find(now) + 1) % 4]
	_dial.prompt = "Lamps: %s. Turn to %s" % [WORDS[now], WORDS[next]]
	create_tween().tween_property(_knob, "rotation:z", -_turn(GreenhouseBotany.FORMS.find(now)), 0.15)
	if on and is_inside_tree():
		_hum.play()
	else:
		_hum.stop()
	# A plant with no finished stage yet takes its looks from the lamp.
	for plot: GreenhousePlot in plots:
		plot.show_state()
