---
name: add-prop
description: Make or change a thing in the game, such as furniture, a machine, an appliance, a game or a station, and make it usable. Use when adding props, giving a prop behavior, fixing something that can't be used, or replacing a stand-in with a better model.
---

# Making a prop

Matt wants everything with an obvious use to work. A chair can be sat in, a tap runs, a drawer opens.

## Look before building

- Search `data/props.json` and `data/props/*.json` for one that exists.
- `game/props/` has parts for any floor: `hinged.gd` for doors and lids, `tap.gd`, `waste_bin.gd`, `document.tscn` for paper.
- Read a prop that does something similar and copy its shape. `game/props/tap.gd` is a good short one.

## Shape

Add an entry to `data/props/<floor>_<area>.json`. `data/schema/props.schema.json` describes every value.

- The origin is on the ground at the middle, and the front faces +Z.
- `at` is the middle of a part's **underside**, not its center.
- Use `"merge": true` with more than a few parts, and `"solid": false` on small trim so the player doesn't catch on it.
- Use `"seats"` for places to sit. `at` is the top of the cushion.
- A downloaded model goes in `models`, with a box of material `"none"` for its solid shape.
- To replace a stand-in, keep the prop's name and give it `models` or a `scene`. Floors and saves then still work.

## Behavior

A script extends `Prop` (`game/core/prop.gd`) and makes the moving and usable parts in `_ready`:

```gdscript
extends Prop
## A cupboard lamp with a pull chain.

@export var on := false

var _light: OmniLight3D
var _chain: Interactable


func _ready() -> void:
	_light = lamp(Vector3(0, 0.5, 0), Color("ffd9a0"), 1.0, 4.0)
	_chain = handle("Pull the chain", Vector3(0.15, 0.3, 0.15), Vector3(0, 0.4, 0.1), func(_player: Player) -> void:
		_show(not on)
		sound("click"))
	remember()
	_show(on)


func _show(now: bool) -> void:
	on = now
	_light.visible = now


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("on", on)))
```

- `handle` is something to use. `station` holds the camera and takes over the keys. For a real interface on a screen, extend `ScreenStation`. Never write separate camera or input handling.
- `Hands.of(player).take(held)` gives the player something to carry. `Captions.say(self, "...")` shows a line of text.
- `restore` gets JSON, so numbers come back as floats. Convert them, and give every value a fallback, because old saves lack new ones.
- Do no work in `_process` while nobody uses the prop. Stop timers, sounds and screens when the player leaves.
- A floor can have many lights but few `lamp`s at once: each is lit live, which costs far more than baked light.
- Things that change by themselves change only while nobody looks.
- A class that calls its own static function by its global name leaks when the game quits, which fails tests. Call it without the name.
- Type every variable, argument and return value. Indent with tabs.

## Place and test it

1. Put it on the floor in `data/floors/<id>.json`. `set` gives one copy its own exported values. Yaw 0 faces south.
2. Run `scripts/generate`.
3. Write a test in `tests/test_<floor>_<area>.gd` that uses it the way a player does, then checks that `capture` and `restore` keep its state. See the `check-work` skill.
4. Look at a picture of it from where a player would stand.
