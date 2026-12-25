class_name DramaPage
extends Control
## The script on the music stand: the list of plays, the running script with
## its cues, and the notice afterwards. Drawn once to a picture on the page.

const SIZE := Vector2i(1080, 760)
const PAPER := Color("ddd0b0")
const INK := Color("2a241d")
const FADED := Color("7d6f58")
const RUST := Color("a03f18")
const TEAL := Color("1f5558")
const PENCIL := Color("2f4a86")
const LEFT := 56.0
const WIDE := 968.0
const TOP := 20.0
const LEGEND_TOP := 632.0
const MARKS: Dictionary[int, String] = {
	DramaShow.Verdict.ON_CUE: "on cue", DramaShow.Verdict.EARLY: "early",
	DramaShow.Verdict.LATE: "late", DramaShow.Verdict.MISSED: "missed",
}

var _scroll: Control
var _column: VBoxContainer
var _rows: Array[Control] = []
var _legend: Control
var _bar: ColorRect
var _bar_row := -1
var _goal := 0.0
var _asides_shown := 0


func _init() -> void:
	size = SIZE
	var paper := ColorRect.new()
	paper.color = PAPER
	paper.size = SIZE
	add_child(paper)
	_scroll = Control.new()
	_scroll.position = Vector2(0, TOP)
	_scroll.size = Vector2(SIZE.x, LEGEND_TOP - TOP - 12.0)
	_scroll.clip_contents = true
	add_child(_scroll)
	_legend = Control.new()
	_legend.position = Vector2(LEFT, LEGEND_TOP)
	add_child(_legend)


## The list of plays. `best` holds the finest notice for each.
func show_menu(data: Dictionary, chosen: int, best: Dictionary, on_air: bool) -> void:
	_clear()
	var plays: Array = data.episodes
	var play: Dictionary = plays[chosen]
	_put(_text("THE HALFLIGHT PLAYERS", "deco", 46, RUST), Vector2(LEFT, 14), WIDE)
	_put(_text("Tonight's script", "serif", 28, INK), Vector2(LEFT, 70), 500)
	for i: int in plays.size():
		var here := i == chosen
		var y := 118.0 + i * 52.0
		if here:
			var stripe := ColorRect.new()
			stripe.color = Color("e6b45a")
			stripe.position = Vector2(LEFT - 14, y - 3)
			stripe.size = Vector2(WIDE + 28, 46)
			_scroll.add_child(stripe)
		_put(_text(plays[i].title, "serif_bold", 32, INK if here else FADED), Vector2(LEFT, y), 760)
		var points := int((best.get(plays[i].id, {}) as Dictionary).get("score", -1))
		if points >= 0:
			_put(_text("%d of 100" % points, "hand", 38, PENCIL), Vector2(LEFT + 790, y - 2), 190)
	_put(_text(play.blurb, "serif", 30, INK), Vector2(LEFT, 288), WIDE)
	var names := PackedStringArray()
	for part: Dictionary in play.cast:
		names.append(String(part.name))
	_put(_text("With  " + ",  ".join(names) + ".", "serif", 27, INK), Vector2(LEFT, 340), WIDE)
	_put(_text("You make the sound effects. The numbers below are on the props in front of you.", "serif_bold", 27, RUST), Vector2(LEFT, 384), WIDE)
	var state := _text("ON THE AIR. The whole floor will hear this." if on_air else "REHEARSAL. This does not go out on the air.", "sign", 27, RUST if on_air else TEAL)
	_put(state, Vector2(LEFT, 452), WIDE)
	_put(_text("[A] [D]  Choose      [Q]  %s      [Space]  Begin" % ("Rehearse instead" if on_air else "Go on the air"), "sign_light", 29, INK), Vector2(LEFT, 520), WIDE)
	_show_legend(play.keys)


## Lays out a whole script, ready to run.
func show_script(episode: Dictionary) -> void:
	_clear()
	_column = VBoxContainer.new()
	_column.position = Vector2(LEFT, 160)
	_column.custom_minimum_size.x = WIDE
	_column.size.x = WIDE
	_column.add_theme_constant_override("separation", 16)
	_scroll.add_child(_column)
	var keys: Dictionary[String, int] = {}
	for key: Dictionary in episode.keys:
		keys[String(key.effect)] = keys.size() + 1
	for item: Dictionary in episode.script:
		var row := _cue_row(item, keys[String(item.cue)]) if item.has("cue") else _line_row(episode, item, false)
		_column.add_child(row)
		_rows.append(row)
	_show_legend(episode.keys)


## Marks the place, the verdicts and whatever was improvised.
func update_script(show: DramaShow) -> void:
	var due := show.due_index()
	for i: int in _rows.size():
		var row := _rows[i]
		row.modulate = Color.WHITE if i == show.index or i == due else (Color(1, 1, 1, 0.45) if i < show.index else Color(1, 1, 1, 0.75))
		var spot := row.get_node_or_null(^"Here") as ColorRect
		if spot != null:
			spot.visible = i == show.index and show.is_running()
		var mark := row.get_node_or_null(^"Mark") as Label
		if mark != null and show.verdicts.has(i):
			mark.text = MARKS[show.verdicts[i]]
			mark.add_theme_color_override("font_color", TEAL if show.verdicts[i] == DramaShow.Verdict.ON_CUE else RUST)
	var told := 0
	for place: int in show.asides:
		told += show.asides[place].size()
	if told > _asides_shown:
		_asides_shown = told
		var added: PackedStringArray = show.asides[show.index]
		var words := added[added.size() - 1]
		var aside := _line_row(show.episode, {"who": words.get_slice("|", 0), "say": words.get_slice("|", 1)}, true)
		_column.add_child(aside)
		_column.move_child(aside, _rows[show.index].get_index() + added.size())
	_bar_row = due
	if _bar != null and is_instance_valid(_bar):
		_bar.queue_free()
		_bar = null
	if due >= 0:
		_bar = ColorRect.new()
		_bar.color = RUST
		_bar.size = Vector2(0, 7)
		_bar.position = Vector2(0, _rows[due].custom_minimum_size.y - 7)
		_rows[due].add_child(_bar)


## Slides the script along, and fills the bar that says when to go.
func run(delta: float, show: DramaShow) -> void:
	if _rows.is_empty():
		return
	var here := clampi(show.index, 0, _rows.size() - 1)
	_goal = 120.0 - _rows[here].position.y
	_column.position.y = lerpf(_column.position.y, _goal, 1.0 - exp(-5.0 * delta))
	if _bar != null and is_instance_valid(_bar):
		var filled := show.nearness()
		_bar.size.x = WIDE * filled
		_bar.color = Color("3a8a4a") if show.seconds_to_cue() <= DramaShow.EAGER else RUST


func show_hold() -> void:
	_clear()
	_put(_text("HOLD.", "deco", 84, RUST, true), Vector2(LEFT, 190), WIDE)
	_put(_text("The play is over. Keep still until the microphones are shut.", "serif", 34, INK, true), Vector2(LEFT, 320), WIDE)


## The notice in tomorrow's paper.
func show_review(data: Dictionary, play: Dictionary, result: Dictionary) -> void:
	_clear()
	_put(_text(String(data.paper).to_upper(), "masthead", 44, INK, true), Vector2(LEFT, 0), WIDE)
	var rule := ColorRect.new()
	rule.color = INK
	rule.position = Vector2(LEFT, 66)
	rule.size = Vector2(WIDE, 3)
	_scroll.add_child(rule)
	_put(_text("ON THE WIRELESS, with %s" % data.critic, "serif", 25, INK, true), Vector2(LEFT, 76), WIDE)
	_put(_text(result.headline, "serif_bold", 54, INK, true), Vector2(LEFT, 124), WIDE)
	_put(_text(play.title, "serif", 29, RUST, true), Vector2(LEFT, 200), WIDE)
	_put(_text(result.words, "serif", 36, INK, true), Vector2(LEFT + 60, 258), WIDE - 120)
	_put(_text("On cue %d     Early %d     Late %d     Missed %d     Wrong %d" % [result.on_cue, result.early, result.late, result.missed, result.wrong], "serif", 28, INK, true), Vector2(LEFT, 452), WIDE)
	_put(_text("%d of 100%s" % [result.score, ".  Your best score." if result.is_best else ""], "hand", 48, PENCIL, true), Vector2(LEFT, 496), WIDE)
	_put(_text("[Space]  Choose another play", "sign_light", 28, INK, true), Vector2(LEFT, 566), WIDE)


func flash_key(which: int, wrong: bool) -> void:
	if which < 0 or which >= _legend.get_child_count():
		return
	var chip := _legend.get_child(which) as Control
	chip.modulate = Color(1.6, 0.7, 0.5) if wrong else Color(0.6, 1.3, 0.8)
	if is_inside_tree():
		chip.create_tween().tween_property(chip, "modulate", Color.WHITE, 0.6)


func _line_row(episode: Dictionary, item: Dictionary, pencilled: bool) -> Control:
	var words := Voice.text_of(item.say)
	var speaker := ""
	for part: Dictionary in episode.cast:
		if part.id == item.who:
			speaker = part.name
	var row := Control.new()
	var font := "hand" if pencilled else "serif"
	var points := 41 if pencilled else 33
	var color := PENCIL if pencilled else INK
	var spot := ColorRect.new()
	spot.name = "Here"
	spot.color = Color("f0c25c")
	spot.visible = false
	row.add_child(spot)
	var who := _text(speaker, "hand" if pencilled else "sign", 32 if pencilled else 23, color if pencilled else RUST)
	who.position = Vector2(8, 4)
	who.size.x = 200
	row.add_child(who)
	var spoken := _text(words, font, points, color)
	spoken.position = Vector2(214, 0)
	row.add_child(spoken)
	var tall := Lettering.font(font).get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 222, points).y
	spoken.size = Vector2(WIDE - 222, tall)
	row.custom_minimum_size = Vector2(WIDE, tall + 6)
	spot.position = Vector2(-16, -4)
	spot.size = Vector2(WIDE + 32, tall + 12)
	return row


func _cue_row(item: Dictionary, key: int) -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(WIDE, 58)
	var back := ColorRect.new()
	back.color = Color("c8ae7e")
	back.size = Vector2(WIDE, 58)
	row.add_child(back)
	var chip := ColorRect.new()
	chip.color = RUST
	chip.size = Vector2(58, 58)
	row.add_child(chip)
	var number := _text(str(key), "bold", 38, PAPER, true)
	number.position = Vector2(0, 5)
	number.size.x = 58
	row.add_child(number)
	var words := _text(item.text, "serif_bold", 31, INK)
	words.position = Vector2(80, 10)
	words.size.x = 700
	row.add_child(words)
	var mark := _text("", "hand", 40, TEAL)
	mark.name = "Mark"
	mark.position = Vector2(WIDE - 170, 4)
	mark.size.x = 160
	row.add_child(mark)
	return row


func _show_legend(keys: Array) -> void:
	for i: int in keys.size():
		var chip := Control.new()
		chip.position = Vector2((i % 4) * 244.0, (i / 4) * 58.0)
		var back := ColorRect.new()
		back.color = Color("c8ae7e")
		back.size = Vector2(236, 50)
		chip.add_child(back)
		var number := _text(str(i + 1), "bold", 32, RUST, true)
		number.position = Vector2(2, 5)
		number.size.x = 44
		chip.add_child(number)
		var words := _text(keys[i].name, "sign", 26, INK)
		words.position = Vector2(48, 9)
		words.size.x = 186
		chip.add_child(words)
		_legend.add_child(chip)


func _clear() -> void:
	_rows.clear()
	_bar = null
	_asides_shown = 0
	for box: Control in [_scroll, _legend]:
		for old: Node in box.get_children():
			box.remove_child(old)
			old.queue_free()


func _put(label: Label, at: Vector2, wide: float) -> void:
	label.position = at
	label.size.x = wide
	_scroll.add_child(label)


func _text(words: String, font: String, points: int, color: Color, center := false) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("line_spacing", 0)
	Lettering.apply(label, font, points, color)
	return label
