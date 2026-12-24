extends Prop
## The warm-up microphone. Somebody has to tell the audience a joke.

var _next := 0


func _ready() -> void:
	QuizSet.join(self, &"quiz_mic")
	handle("Tell a joke", Vector3(0.22, 0.4, 0.22), Vector3(0, 1.5, 0), func(_player: Player) -> void: _tell())
	handle("Tap the microphone", Vector3(0.16, 0.7, 0.16), Vector3(0, 0.95, 0), func(_player: Player) -> void:
		sound("tv_quiz_mic", Vector3(0, 1.5, 0), -5.0))


func _tell() -> void:
	var jokes: Array = QuizSet.data().jokes
	var joke: String = jokes[_next % jokes.size()]
	_next += 1
	var seconds := 1.6 + joke.length() * 0.05
	Captions.say(self, "\"" + joke + "\"", seconds + 0.8)
	var last := _next % jokes.size() == 0
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		QuizSet.tell(self, &"quiz_crowd", "aww" if last else "laugh"))
