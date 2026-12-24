extends Prop
## Four brass windows of numbers beside the billiard table.

var _numbers: Array[Label3D] = []


func _ready() -> void:
	add_to_group(&"penthouse_scoreboard")
	for i: int in 4:
		var x := -0.42 + i * 0.28
		words(["SCORE", "RUN", "BEST", "RECORD"][i], 0.042, Vector3(x, 0.4, 0.031), Color("c79a55"), "deco")
		_numbers.append(words("0", 0.13, Vector3(x, 0.24, 0.034), Color("efe2c0"), "deco"))
	words("STRAIGHT POOL", 0.05, Vector3(0, 0.525, 0.036), Color("e0b878"), "deco")


func show_score(score: int, run: int, best: int, record: int) -> void:
	var values := [score, run, best, record]
	for i: int in 4:
		_numbers[i].text = str(values[i])
