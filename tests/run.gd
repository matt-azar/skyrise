extends Node
## Runs `test_` methods from tests/test_*.gd, then quits. Use scripts/test.
##
## --list prints every test, --only=TEXT just those with TEXT in their name. More
## than one text can be given, with commas between. In the list, "alone" marks tests
## under a comment that starts "# At real speed", which the fast clock would break.
## --queue=FILE runs the tests listed in FILE. Several copies of the game can
## share one file: each takes the next test that nobody has, and stays on the
## floor it has loaded for as long as there are tests for it.

## Scenes kept in memory, so that the next test need not load them again.
const KEEP := 3
## How the tests of a floor start, where that isn't the first word of its id.
const OTHER_WORDS: Dictionary[String, String] = {"amusement": "pier", "julius": "rome", "grand": "lib", "secret": "lab"}
## Real seconds one test may take beside others. Godot sometimes freezes for good.
const PATIENCE := 120

var failures := 0
var _current := ""
var _suites: Dictionary[String, GDScript] = {}
var _kept: Dictionary[String, PackedScene] = {}
var _places: Dictionary[String, String] = {}
var _real: Dictionary[String, bool] = {}
var _began := 0
var _watcher: Thread


func _ready() -> void:
	get_tree().process_frame.connect(_let_sound_finish)
	QuickScenes.start()
	# The game needs the tree's root to itself between tests.
	await get_tree().process_frame
	var ran := 0
	if Args.has("list"):
		for id: String in _all():
			print("real " if _real.has(id) else "test ", id)
			ran += 1
	elif Args.has("queue"):
		ran = await _run_queue(Args.value("queue"))
	else:
		for id: String in _all():
			await _run(id)
			ran += 1
	_kept.clear()
	# Sounds cut off by the end of a test are only let go after the next mix,
	# which takes real time however fast the game's clock runs.
	await get_tree().process_frame
	OS.delay_msec(400)
	await get_tree().process_frame
	get_tree().quit(1 if failures > 0 or ran == 0 else 0)


## Godot frees how loud a sound was two frames after that changes, even if its sound
## thread is still reading it. Our fast frames are short enough for that to happen, and
## it crashes with signal 11. This waits for the mix in progress to end, once a frame.
func _let_sound_finish() -> void:
	AudioServer.lock()
	AudioServer.unlock()


func fail(message: String) -> void:
	failures += 1
	printerr("      %s: %s" % [_current, message])


## Loads a floor's scene and holds on to it for the tests that follow.
func keep(path: String) -> void:
	var scene: PackedScene = _kept.get(path)
	_kept.erase(path)
	if scene == null:
		QuickScenes.missed()
		scene = load(path) as PackedScene
		for read: String in QuickScenes.missed():
			if ResourceLoader.has_cached(read):
				QuickScenes.keep(read, load(read) as PackedScene)
	_kept[path] = scene # Last in the list is newest.
	while _kept.size() > KEEP:
		_kept.erase(_kept.keys()[0])


## Every test's name. Reads the files as text, since compiling them compiles the
## whole game. Only a test with parts has to be loaded.
func _all() -> PackedStringArray:
	var only := Args.value("only").split(",", false)
	var found: PackedStringArray = []
	var method := RegEx.create_from_string("(?m)^(# At real speed.*\\n)?func (test_\\w+)\\(")
	for file: String in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or file.get_extension() != "gd" or file == "test_suite.gd":
			continue
		var text := FileAccess.get_file_as_string("res://tests/" + file)
		var asked: TestSuite = null
		if "\nfunc parts(" in text:
			asked = _suite(file.get_basename())
		for hit: RegExMatch in method.search_all(text):
			var id := "%s.%s" % [file.get_basename(), hit.get_string(2)]
			var parts: Array[String] = []
			if asked != null:
				parts = asked.parts(hit.get_string(2))
			if parts.is_empty():
				parts = [""]
			for part: String in parts:
				var full := id if part.is_empty() else "%s:%s" % [id, part]
				if only.is_empty() or Array(only).any(func(text_: String) -> bool: return text_ in full):
					found.append(full)
					if not hit.get_string(1).is_empty():
						_real[full] = true
		if asked != null:
			asked.free()
	return found


func _suite(file: String) -> TestSuite:
	if not _suites.has(file):
		_suites[file] = load("res://tests/%s.gd" % file) as GDScript
	var script := _suites[file]
	if script == null or not script.can_instantiate():
		return null
	return script.new() as TestSuite


func _run(id: String) -> void:
	_current = id
	var before := failures
	var started := Time.get_ticks_msec()
	_began = started
	print("begin ", id)
	var suite := _suite(id.get_slice(".", 0))
	if suite == null:
		fail("%s.gd does not compile" % id.get_slice(".", 0))
	else:
		suite.runner = self
		add_child(suite)
		var method := id.get_slice(".", 1).get_slice(":", 0)
		if ":" in id:
			await suite.call(method, id.get_slice(":", 1))
		else:
			await suite.call(method)
		await suite.clean_up()
		suite.free()
		_let_go()
	print("%s  %s  (%d ms)" % ["ok  " if failures == before else "FAIL", id, Time.get_ticks_msec() - started])


## Forgets what one test did to things that outlive it.
func _let_go() -> void:
	for action: StringName in InputMap.get_actions():
		if Input.is_action_pressed(action):
			Input.action_release(action)
	Engine.time_scale = 1.0
	Save.reset()
	Facts.restore({})


## Takes tests from the list until none are left. Making a folder either works or
## says that somebody else was first, so no test is run twice.
func _run_queue(path: String) -> int:
	var waiting := Array(FileAccess.get_file_as_string(path).split("\n", false))
	var claims := path + ".claims"
	var ran := 0
	var place := ""
	_began = Time.get_ticks_msec()
	_watcher = Thread.new()
	_watcher.start(_watch)
	while not waiting.is_empty():
		var next := _choose(waiting, claims, place)
		if waiting.is_empty():
			break
		var id: String = waiting.pop_at(next)
		if DirAccess.make_dir_absolute(claims.path_join(id.validate_filename())) != OK:
			continue
		place = _place(id)
		DirAccess.make_dir_absolute(claims.path_join("at_" + place))
		await _run(id)
		ran += 1
	_began = 0
	_watcher.wait_to_finish()
	return maxi(ran, 1) # Finding nothing left to do is no failure.


## Ends this copy of the game when a test never does. scripts/test starts another.
func _watch() -> void:
	while _began != 0:
		if Time.get_ticks_msec() - _began > PATIENCE * 1000:
			printerr("      %s: still not done after %d seconds" % [_current, PATIENCE])
			OS.kill(OS.get_process_id())
		OS.delay_msec(100)


## The next test on the same floor, or on one nobody has started, or else on the one
## with the most still to do.
func _choose(waiting: Array, claims: String, place: String) -> int:
	for i: int in waiting.size():
		if _place(waiting[i]) == place:
			return i
	for i: int in waiting.size():
		if not DirAccess.dir_exists_absolute(claims.path_join("at_" + _place(waiting[i]))):
			return i
	var taken: Dictionary[String, bool] = {}
	for id: String in DirAccess.get_directories_at(claims):
		taken[id] = true
	var left: Dictionary[String, int] = {}
	for i: int in range(waiting.size() - 1, -1, -1):
		if taken.has(String(waiting[i]).validate_filename()):
			waiting.remove_at(i)
		else:
			left[_place(waiting[i])] = left.get(_place(waiting[i]), 0) + 1
	var best := 0
	for i: int in waiting.size():
		if left[_place(waiting[i])] > left[_place(waiting[best])]:
			best = i
	return best


## Tests of one floor share the first word of their file: "hotel", "tv".
func _place(id: String) -> String:
	if not _places.has(id):
		_places[id] = _find_place(id)
	return _places[id]


func _find_place(id: String) -> String:
	var own := id.trim_prefix("test_").get_slice(".", 0).get_slice("_", 0)
	if ":" not in id:
		return own
	var part := id.get_slice(":", 1) # A floor, its level, both, or something else.
	var number := part.get_slice("_", 0)
	if number.is_valid_int():
		part = Building.stop_at(number.to_int()).get("floor", own)
	elif part.begins_with("props_"): # The scripts of one area's props.
		part = part.trim_prefix("props_")
	elif not FileAccess.file_exists(Building.scene_path(part)):
		return own
	var word := part.get_slice("_", 0)
	return OTHER_WORDS.get(word, word)
