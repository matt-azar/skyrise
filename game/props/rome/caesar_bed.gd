class_name RomeCaesarBed
extends Prop
## The bed. Whoever sleeps in it has Calpurnia's dream: see caesar_fountain.gd.

const TOP := 0.58

var asleep := false

var _bed: WhiteRoomLying
var _lids: CanvasLayer
var _sight: ShaderMaterial
var _fountain: RomeCaesarFountain
var _voice: Voice


func _ready() -> void:
	_bed = WhiteRoomLying.new()
	_bed.name = "Station"
	_bed.prompt = "Lie down"
	_bed.hint = "[Space]  Sleep      [Esc]  Get up"
	_bed.position = Vector3(0, 0.4, 0)
	add_child(_bed)
	Blocks.add_shape(_bed, "Shape", Vector3(1.6, 0.62, 2.1), Vector3.ZERO)
	_bed.view = Marker3D.new()
	_bed.add_child(_bed.view)
	_bed.view.position = Vector3(0.0, 0.78, -0.62)
	_bed.rest = global_basis * Basis.looking_at(Vector3(0.09, -0.055, 1.0))
	_bed.field_of_view = 72.0
	_bed.began.connect(func() -> void: sound("rome_caesar_sheets", Vector3(0, TOP, 0), -6.0))
	_bed.finished.connect(_get_up)
	_bed.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _bed.is_ready_for_more() and not asleep:
			sleep())
	_voice = Voice.add_to(self, Vector3(-1.0, 1.4, 1.5))
	set_process(false)


func sleep() -> void:
	_fountain = get_tree().get_first_node_in_group(&"caesar_fountain") as RomeCaesarFountain
	if _fountain == null:
		return
	asleep = true
	_bed.say_hint("[Mouse]  Look around      [Esc]  Wake")
	_sight = RomeCaesarHouse.painted("sleep")
	var over := ColorRect.new()
	over.material = _sight
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lids = CanvasLayer.new()
	_lids.layer = 0 # Under the captions.
	_lids.add_child(over)
	add_child(_lids)
	_fountain.begin()
	set_process(true)
	_show_eyes()


func _process(_delta: float) -> void:
	_show_eyes()
	if _fountain.seconds >= RomeCaesarFountain.LONG:
		_wake()


func _show_eyes() -> void:
	var eyes := RomeCaesarFountain.eyes(_fountain.seconds)
	_sight.set_shader_parameter(&"night", eyes.x)
	_sight.set_shader_parameter(&"shut", eyes.y)
	_sight.set_shader_parameter(&"clock", _fountain.seconds)
	if _fountain.seconds > 65.6 and _fountain._jets.visible: # Behind closed eyes, it is morning.
		_fountain.show_at(0.0)


## The dream ran to its end.
func _wake() -> void:
	var saw := _fountain.seen.count(true)
	_end()
	var kept := RomeCaesarHouse.memory(self)
	kept["dreams"] = int(kept.get("dreams", 0)) + 1
	kept["saw"] = maxi(saw, int(kept.get("saw", 0)))
	fact("rome_dreamt")
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"caesar", {"did": "dreamt"})
	_bed.say_hint("[Esc]  Get up. The tablet by the bed is for the dream.")
	_voice.speak("rome_caesar/thrice")


func _end() -> void:
	asleep = false
	set_process(false)
	_fountain.stop()
	if _lids != null:
		_lids.queue_free()
		_lids = null


func _get_up() -> void:
	sound("rome_caesar_sheets", Vector3(0, TOP, 0), -8.0, 1.1)
	if asleep:
		_end()
	_bed.hint = "[Space]  Sleep      [Esc]  Get up"


func _exit_tree() -> void:
	if asleep:
		_end()
