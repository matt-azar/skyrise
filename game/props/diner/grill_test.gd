class_name DinerGrillTest
extends Prop
## Skip's test for new cooks: a sheet with ten things to do, which ticks itself.
## Anything may call `tick`. What is done is kept in the diner's memory.

const TASKS: Array[Array] = [
	["flip", "Flip a patty when it's ready"], ["melt", "Melt cheese on a patty"], ["sunny", "One egg, sunny side up"], ["bun", "Toast a bun on the steel"],
	["stack", "Stack three pancakes"], ["fry", "Fry, shake and salt a basket"], ["five", "Five things on the steel at once"], ["scrape", "Scrape the steel clean"],
	["ticket", "Read a ticket and make it"], ["comet", "A Comet Burger I'd eat myself"],
]
const KEY := "cook_test"

var _ticks: Array[Label3D] = []
var _grade: Label3D


## Marks a task as done. Only the first time counts.
static func tick(from: Node, id: String) -> void:
	var diner := Diner.of(from)
	if diner == null:
		return
	var done: Array = diner.memory.get_or_add(KEY, [])
	if id in done:
		return
	done.append(id)
	diner.tell(&"cook_test", {"task": id, "done": done.size()})


static func count(from: Node) -> int:
	var diner := Diner.of(from)
	return (diner.memory.get(KEY, []) as Array).size() if diner != null else 0


func _ready() -> void:
	var paper := BowlingAssembly.new()
	paper.rounded(Vector3(0.25, 0.34, 0.008), 0.003, Vector3(0, 0, 0.004), "#6b4424 r0.6")
	paper.box(Vector3(0.225, 0.3, 0.001), Vector3(0, -0.01, 0.0088), "#f3ecd9 r0.95")
	paper.rounded(Vector3(0.09, 0.022, 0.014), 0.004, Vector3(0, 0.152, 0.012), "#c3c8cb r0.28 m0.9")
	part(paper.build(), Vector3.ZERO)
	var head := words("The cook's test", 0.021, Vector3(0, 0.12, 0.0097), Color("a8231c"), "hand")
	head.visibility_range_end = 7.0
	for i: int in TASKS.size():
		var y := 0.093 - i * 0.0205
		var line := words(String(TASKS[i][1]), 0.0125, Vector3(-0.082, y, 0.0097), Color("23326b"), "hand")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.visibility_range_end = 4.0
		var mark := words("x", 0.022, Vector3(-0.095, y + 0.001, 0.0098), Color("a8231c"), "hand")
		mark.visibility_range_end = 4.0
		_ticks.append(mark)
	_grade = words("", 0.014, Vector3(0, -0.132, 0.0097), Color("a8231c"), "hand")
	var use := station("Read the cook's test", "", Vector3(0.27, 0.36, 0.05), Vector3(0, 0, 0.02), Vector3(0, -0.005, 0.36), Vector3(0, -0.005, 0))
	use.event_name = &"item_read"
	FloorManager.when_complete(func() -> void:
		var diner := Diner.of(self)
		if diner != null:
			diner.news.connect(_heard)
			diner.restored.connect(show_ticks)
		show_ticks())
	show_ticks()


func _heard(what: StringName, about: Dictionary) -> void:
	if what != &"cook_test":
		return
	show_ticks()
	sound("diner_grill_pencil", Vector3.ZERO, -10.0)
	if int(about.done) == TASKS.size():
		for node: Node in get_parent().get_children():
			if node is DinerGrillWheel:
				(node as DinerGrillWheel).say("hired")


func show_ticks() -> void:
	var diner := Diner.of(self)
	var done: Array = diner.memory.get(KEY, []) if diner != null else []
	for i: int in TASKS.size():
		_ticks[i].visible = TASKS[i][0] in done
	_grade.text = "You're hired. Hat's on the hook.  Skip" if done.size() >= TASKS.size() else "%d of 10" % done.size() if not done.is_empty() else ""
