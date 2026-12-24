extends Node
## Finds the props whose scripts take longest: runs every prop's _process and
## _physics_process itself and keeps the time. For scripts/bench --scripts.

var _nodes: Array[Node] = []
var _physical: Array[Node] = []
var _longest := {}
var _total := {}
var _frames := 0


func watch(root: Node) -> void:
	_nodes.clear()
	_physical.clear()
	_longest.clear()
	_total.clear()
	_frames = 0
	for node: Node in root.find_children("*", "", true, false):
		if node.get_script() == null:
			continue
		if node.has_method(&"_process"):
			_nodes.append(node)
		if node.has_method(&"_physics_process"):
			_physical.append(node)


func _process(delta: float) -> void:
	_frames += 1
	_run(_nodes, &"_process", delta)


func _physics_process(delta: float) -> void:
	_run(_physical, &"_physics_process", delta)


func _run(nodes: Array[Node], method: StringName, delta: float) -> void:
	for node: Node in nodes:
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		var wants := node.is_processing() if method == &"_process" else node.is_physics_processing()
		if not wants:
			continue
		var began := Time.get_ticks_usec()
		node.call(method, delta)
		var took := Time.get_ticks_usec() - began
		var id := "%s %s" % [(node.get_script() as Script).resource_path.trim_prefix("res://game/"), method]
		_longest[id] = maxi(_longest.get(id, 0), took)
		_total[id] = int(_total.get(id, 0)) + took


func report() -> PackedStringArray:
	var ids := _longest.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _longest[a] > _longest[b])
	var lines := PackedStringArray()
	for id: String in ids.slice(0, 15):
		lines.append("%s: longest %.2f ms, %.3f ms for each frame" % [id, _longest[id] / 1000.0,
				_total[id] / 1000.0 / maxi(_frames, 1)])
	return lines
