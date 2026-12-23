extends Node
## Run by scripts/generate. With --check it only reports what is out of date.


func _ready() -> void:
	var generator := FloorGenerator.new()
	var paths := generator.stale() if Args.has("check") else generator.write_all()
	for problem: String in generator.problems:
		printerr("generate: ", problem)
	for path: String in paths:
		print("out of date: " if Args.has("check") else "wrote ", path)
	var failed := not generator.problems.is_empty() or (Args.has("check") and not paths.is_empty())
	get_tree().quit(1 if failed else 0)
