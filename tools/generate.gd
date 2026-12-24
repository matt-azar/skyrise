extends Node
## Run by scripts/generate, which lists the options.


func _ready() -> void:
	var generator := FloorGenerator.new()
	generator.only = Args.value("floor").split(",", false)
	if Args.has("fresh"):
		generator.cache.clear()
	var paths := generator.stale() if Args.has("check") else generator.write_all()
	for problem: String in generator.problems:
		printerr("generate: ", problem)
	for path: String in paths:
		print("out of date: " if Args.has("check") else "wrote ", path)
	var failed := not generator.problems.is_empty() or (Args.has("check") and not paths.is_empty())
	get_tree().quit(1 if failed else 0)
