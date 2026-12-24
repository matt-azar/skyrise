class_name MobyTownTalk
extends Node
## A conversation with somebody who isn't there. Its words are in data/moby_dick/town_talk.json:
## each step says voice lines from data/voices/moby_town.json, then offers numbered answers.
##
## A line's speaker is its name up to the "_". E goes on to the next line at once.

const WORDS := "res://data/moby_dick/town_talk.json"

## The talk is over: the last step has been said.
signal ended
## A step says `do`: the owner does something, and calls `go` when done.
signal wanted(what: String)
signal speaking(who: String, now: bool)

static var _all: Dictionary = {}

var step := ""
var answers: Array = []

var _talk: Dictionary = {}
var _voices: Dictionary[String, Voice] = {}
var _lines: Array = []
var _now := ""
var _by: Node


static func open(to: Prop, id: String, station: PropStation, voices: Dictionary[String, Voice]) -> MobyTownTalk:
	if _all.is_empty():
		_all = Building.read_json(WORDS)
	var made := MobyTownTalk.new()
	made.name = "Talk"
	made._talk = _all[id]
	made._voices = voices
	made._by = to
	to.add_child(made)
	for who: String in voices:
		voices[who].said.connect(made._said)
	station.pressed.connect(made._pressed)
	station.finished.connect(made.stop)
	return made


func is_open() -> bool:
	return not step.is_empty()


## What is being said, or "".
func line() -> String:
	return _now


func go(to: String) -> void:
	step = to
	answers = []
	Captions.offer(_by, [])
	_lines = ((_talk[to] as Dictionary).get("say", []) as Array).duplicate()
	_next()


func stop() -> void:
	step = ""
	answers = []
	_lines = []
	_quiet()
	Captions.hush(_by)


func answer(i: int) -> void:
	if i >= 0 and i < answers.size():
		Sounds.play(_by as Node3D, "moby_town_nib", Vector3.ZERO, -16.0)
		go(String(answers[i][1]))


func _next() -> void:
	_quiet()
	if not _lines.is_empty():
		_now = _lines.pop_front()
		var who := _now.get_slice("_", 0)
		speaking.emit(who, true)
		_voices[who].speak("moby_town/" + _now)
		return
	var now: Dictionary = _talk[step]
	if now.has("do"):
		wanted.emit(String(now["do"]))
	elif now.has("answers"):
		answers = now.answers
		Captions.offer(_by, answers.map(func(one: Array) -> String: return one[0]))
	elif now.has("then"):
		go(String(now.then))
	else:
		step = ""
		ended.emit()


func _quiet() -> void:
	if _now.is_empty():
		return
	var who := _now.get_slice("_", 0)
	_now = ""
	if _voices[who].is_speaking():
		_voices[who].quiet()
	speaking.emit(who, false)


func _said(id: String) -> void:
	if not _now.is_empty() and id == "moby_town/" + _now:
		_next.call_deferred()


func _pressed(event: InputEvent) -> void:
	if step.is_empty():
		return
	if not _now.is_empty():
		if event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
			_next()
	elif not answers.is_empty():
		answer(Captions.picked(event))
