extends Node
## Runs every `test_` method in tests/test_*.gd, then quits. Use scripts/test.
##
## scripts/test --only=elevator runs just the names containing "elevator".

var failures := 0
var _current := ""


func _ready() -> void:
	# The game needs the tree's root to itself between tests.
	await get_tree().process_frame
	var only := Args.value("only")
	var ran := 0
	var listing := Args.has("list")
	for file: String in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or file.get_extension() != "gd":
			continue
		var script := load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			failures += 1
			printerr("FAIL  %s does not compile" % file)
			continue
		for method: Dictionary in script.get_script_method_list():
			var id := "%s.%s" % [file.get_basename(), method.name]
			if not String(method.name).begins_with("test_") or (not only.is_empty() and only not in id):
				continue
			if listing:
				print("test ", id)
				continue
			var suite := script.new() as TestSuite
			suite.runner = self
			add_child(suite)
			_current = id
			var before := failures
			var started := Time.get_ticks_msec()
			await suite.call(method.name)
			await suite.clean_up()
			suite.free()
			ran += 1
			print("%s  %s  (%d ms)" % ["ok  " if failures == before else "FAIL", id,
					Time.get_ticks_msec() - started])
	# Sounds cut off by the end of a test are only let go after the next mix.
	# Freeing a big floor makes one long frame, which must not count toward the wait.
	for i: int in 2:
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	get_tree().quit(1 if failures > 0 or (ran == 0 and not listing) else 0)


func fail(message: String) -> void:
	failures += 1
	printerr("      %s: %s" % [_current, message])
