extends ActivityStation
## A book on a shelf. It opens in the reader's hands, keeps its place, and can
## be carried off and read anywhere.

signal taken(gone: bool)

const Spread := preload("res://game/props/mall/east16/spread.gd")
const HINT := "[A] [D]  Turn pages     [F]  Take it along     [Esc]  Put it back"
const HINT_IN_HAND := "[A] [D]  Turn pages     [Esc]  Close it"
const HINT_CHOICE := "[1] [2]  Decide     [A] [D]  Peek     [Esc]  Close it"
const COLORS: Dictionary[String, String] = {"moby": "#1d3f5a", "walden": "#355c3a", "dickinson": "#5a4a7a", "whitman": "#4a6a2c", "wallpaper": "#c8a030", "quiet": "#b84830", "errand": "#c8442c", "mole": "#23305c", "toast": "#c88a20", "elevators": "#1f8a86", "alice": "#b04058", "boat": "#2388a4"}

var text := ""
var title := ""
var place := 0
## True while someone has it with them.
var away := false
var spread: Spread

var _color := "#6a3a62"


func _init() -> void:
	super()
	event_name = &"item_read"


func set_up(new_text: String, new_title: String, size: Vector3, high := false) -> void:
	text = new_text
	title = new_title
	_color = COLORS.get(text.get_slice("/", 1), _color)
	prompt = "Read " + title
	Blocks.add_shape(self, "Shape", size, Vector3.ZERO)
	if high: # Too high to reach, and the ladder asks for it by itself.
		collision_layer = 0


func pages() -> Dictionary:
	return Document.find(text)


func use(by: Player) -> void:
	if not away:
		super(by)
	elif Hands.has(self, _held_id()):
		Hands.of(by).discard()
		_set_away(false)
		Sounds.play(self, "mall_book_slide", Vector3.ZERO, -8.0)
	else:
		Captions.say(self, "A gap the width of %s." % title)


func read_in_hand(by: Player) -> void:
	super.use(by)


func _held_id() -> String:
	return "book:" + text.get_slice("/", 1)


func _begin() -> void:
	var data := pages()
	Sounds.play(self, "mall_book_slide", Vector3.ZERO, -10.0, 1.1)
	if not away:
		taken.emit(true)
	spread = Spread.new()
	spread.top_level = true
	add_child(spread)
	spread.open(data, place, _color)
	var far := 0.215 * 0.62 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	var held := player.camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -far))
	var from := global_transform if not away else held.translated_local(Vector3(0.1, -0.25, 0.1))
	var open := spread
	open.global_transform = from
	open.create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part: float) -> void:
		open.global_transform = from.orthonormalized().interpolate_with(held, part), 0.0, 1.0, 0.32)
	_say_hint()


func _finish() -> void:
	place = spread.place
	if place == spread.last():
		place = 0
	spread.queue_free()
	spread = null
	Sounds.play(self, "mall_book_shut", Vector3.ZERO, -10.0)
	if not away:
		taken.emit(false)


func _station_input(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	var ways := spread.choices()
	if picked >= 0 and picked < ways.size():
		spread.turn_to(ways[picked])
		_turned()
	elif event.is_action_pressed(&"right") or (event.is_action_pressed(&"interact") and ways.is_empty()):
		if spread.turn_to(spread.place + 1):
			_turned()
		elif event.is_action_pressed(&"interact"):
			leave()
	elif event.is_action_pressed(&"left"):
		spread.turn_to(spread.place - 1)
		_say_hint()
	elif event.is_action_pressed(Hands.USE) and not away:
		var by := player
		_set_away(true)
		leave()
		_give(by)


func _turned() -> void:
	_say_hint()
	if spread.place == spread.last():
		Facts.announce(&"book_finished", text.get_slice("/", 1), {})


func _say_hint() -> void:
	hint = HINT_CHOICE if not spread.choices().is_empty() else HINT_IN_HAND if away else HINT
	if player != null:
		player.hint_changed.emit(hint)


func _set_away(now: bool) -> void:
	away = now
	taken.emit(now)
	prompt = "Put back %s" % title if now else "Read " + title


func _give(by: Player) -> void:
	var held := Held.new(_held_id(), title, Vector3(0.15, 0.03, 0.21))
	var cover := MeshInstance3D.new()
	cover.mesh = Blocks.rounded_mesh(Vector3(0.15, 0.03, 0.21), 0.004, _color)
	cover.position.y = 0.015
	held.add_child(cover)
	var paper := MeshInstance3D.new()
	paper.mesh = Blocks.box_mesh(Vector3(0.148, 0.022, 0.212), "#e4d8bc r0.9")
	paper.position = Vector3(0.004, 0.015, 0)
	held.add_child(paper)
	var name_on_it := Label3D.new()
	name_on_it.text = title
	name_on_it.font = Lettering.font("deco")
	name_on_it.font_size = 48
	name_on_it.pixel_size = 0.00042
	name_on_it.width = 300
	name_on_it.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_on_it.outline_size = 0
	name_on_it.modulate = Color("f4ead8")
	name_on_it.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.0308, 0))
	held.add_child(name_on_it)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, -0.25, 0)), Vector3(0.22, -0.26, -0.5))
	held.verb = "Read"
	held.on_use = read_in_hand
	Hands.of(by).take(held)
