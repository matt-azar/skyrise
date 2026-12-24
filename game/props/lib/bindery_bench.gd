class_name LibBinderyBench
extends Prop
## A place in the bindery where one stage of a book is done, in a few short steps.
## Holding E does a step, and letting go leaves it where it is. How far it has come
## is kept with the book, so every bench shows it again after a ride or a save.
##
## A script gives `stage`, makes its parts, calls `bench(...)` and lists its `steps`:
##   {"say": "Hold [E]: roll on the ink", "seconds": 1.5, "move": func(t: float), "beats": 3,
##    "sound": "roll", "start": Callable, "end": Callable, "springs": true, "pick": func(x: int, y: int)}
## A step with "pick" is a choice: A, D, W and S change it, and E is done with it.

const READY := 0.35 ## Seconds before the next step can be begun.

var stage := ""
var steps: Array[Dictionary] = []

var _station: PropStation
var _idle: Interactable
var _mine := false
var _fresh := false ## E was let go since the last step.
var _over := false ## The player is about to do a finished stage over again.


func bench(prompt: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3, field := 55.0) -> void:
	_station = station(prompt, "", size, at, eye, focus)
	_station.field_of_view = field
	_idle = handle("", size, at, func(_player: Player) -> void: Captions.say(self, LibBinderyJob.NEXT[LibBinderyJob.book(self).stage], 4.0))
	_idle.prompt = "Look over " + idle_name()
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void:
		_show()
		set_process(false))
	_station.pressed.connect(_on_pressed)
	set_process(false)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(_show)
		library.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"bindery" and not (_station.in_use() and _mine):
				_show())
	FloorManager.when_complete(_show)


## Override: what the prompt calls it while it has nothing to do.
func idle_name() -> String:
	return "the bench"


## Override: puts every moving part where it rests. `standing` is -1 before this stage,
## 0 while it is this one's turn, and 1 after.
func _rest(_standing: int) -> void:
	pass


## Override to do something once the last step is over. Call super to go on to the next stage.
func _done() -> void:
	var next := LibBinderyJob.STAGES[LibBinderyJob.STAGES.find(stage) + 1]
	LibBinderyJob.go(self, next)
	Captions.say(self, LibBinderyJob.NEXT[next], 5.0)
	_station.leave()


func job() -> Dictionary:
	return LibBinderyJob.book(self)


func phase() -> int:
	return clampi(int(job().phase), 0, steps.size() - 1)


func _show() -> void:
	if not is_inside_tree():
		return
	var standing := signi(LibBinderyJob.stage(self) - LibBinderyJob.STAGES.find(stage))
	_mine = standing == 0
	_switch(_station, standing >= 0)
	_switch(_idle, standing < 0)
	if _over and _station.in_use():
		standing = 1
	_rest(standing)
	if _mine:
		for i: int in phase():
			_move(i, 1.0)
		_move(phase(), float(job().along))


func _move(i: int, t: float) -> void:
	if steps[i].has("move"):
		(steps[i].move as Callable).call(t)


func _switch(thing: Interactable, now: bool) -> void:
	thing.enabled = now or (thing == _station and _station.in_use())
	thing.collision_layer = Interactable.LAYER if thing.enabled else 0


func _on_began() -> void:
	_fresh = false
	_over = not _mine
	if _over:
		_station.say_hint("This is done.     [E]  Do it over, and all that came after     [Esc]  Leave it")
	else:
		_begin_step()
	set_process(true)


func _begin_step() -> void:
	_fresh = false
	var step := steps[phase()]
	if step.has("start"):
		(step.start as Callable).call()
	tell_step()


## Shows what to do now. Override to add what is chosen.
func tell_step() -> void:
	_station.say_hint(String(steps[phase()].say) + "     [Esc]  Leave it for later")


func _process(delta: float) -> void:
	if not _station.in_use() or _over:
		return
	var held := _station.is_held()
	if not held:
		_fresh = true
	var step := steps[phase()]
	if step.has("pick"):
		return
	var along: float = job().along
	if held and _fresh:
		work(delta / float(step.seconds))
	elif bool(step.get("springs", false)) and along > 0.0:
		job().along = maxf(along - delta * 3.0, 0.0)
		_move(phase(), job().along)


## Does part of the step, from 0 to 1.
func work(amount: float) -> void:
	var step := steps[phase()]
	var was: float = job().along
	var now := minf(was + amount, 1.0)
	job().along = now
	var beats: int = step.get("beats", 1)
	if step.has("sound") and (was == 0.0 or floori(now * beats - 0.0001) > floori(was * beats - 0.0001)):
		sound("lib_bindery_" + String(step.sound), _station.position, -6.0, randf_range(0.94, 1.06))
	_move(phase(), now)
	if now >= 1.0:
		_finish_step()


func _finish_step() -> void:
	var step := steps[phase()]
	var last := phase() == steps.size() - 1
	job().along = 0.0
	if not last:
		job().phase = phase() + 1
	if step.has("end"):
		(step.end as Callable).call()
	if last:
		_mine = false
		_done()
	else:
		_begin_step()


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _over:
		if event.is_action_pressed(&"fire") and _fresh_press():
			_over = false
			_mine = true
			LibBinderyJob.go(self, stage)
			_show()
			_begin_step()
		return
	var step := steps[phase()]
	if not step.has("pick"):
		return
	for way: Array in [[&"left", -1, 0], [&"right", 1, 0], [&"forward", 0, -1], [&"back", 0, 1]]:
		if event.is_action_pressed(way[0]):
			(step.pick as Callable).call(way[1], way[2])
			sound("lib_bindery_sort_1", _station.position, -16.0)
			tell_step()
			return
	if event.is_action_pressed(&"fire") and _fresh_press():
		_finish_step()


## The press that began the station doesn't count.
func _fresh_press() -> bool:
	return _station.is_processing() and _station._armed


static func between(from: float, to: float, t: float) -> float:
	return clampf((t - from) / (to - from), 0.0, 1.0)


func paint_of(color: String, rough := 0.7) -> String:
	return "%s r%s" % [color, rough]
