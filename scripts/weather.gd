extends Node
## What the sky and the sea are up to. The host picks what comes next, everyone hears about it in time to do something.
## How each kind looks, and how high the waves go, is WEATHERS in world.gd.

## What usually follows what.
const NEXT: Dictionary = {
	"calm": ["breeze", "breeze", "fog", "swell"],
	"breeze": ["calm", "rain", "rain", "swell", "snow", "squall"],
	"swell": ["breeze", "gale", "squall", "calm"],
	"rain": ["squall", "breeze", "fog", "gale"],
	"fog": ["calm", "breeze", "rain"],
	"squall": ["gale", "rain", "swell", "breeze"],
	"gale": ["swell", "squall", "rain"],
	"snow": ["breeze", "fog", "calm"],
}
## What a lake day of each kind can bring. Boss nights are left alone.
const LAKE: Array = [["calm", "breeze", "rain"], ["calm", "breeze"], ["squall", "rain"], ["breeze", "swell", "rain"], ["breeze"]]
## How much colder it gets out in it.
const COLD: Dictionary = {"calm": 0.0, "breeze": 0.0, "swell": 0.0, "rain": 0.2, "fog": 0.1, "squall": 0.35, "gale": 0.5, "snow": 0.45}
const TITLE: Dictionary = {"calm": "Flat calm", "breeze": "Light breeze", "swell": "Long swells", "rain": "Rain", "fog": "Fog", "squall": "Squall", "gale": "Gale", "snow": "Snow"}
const NEWS: Dictionary = {
	"calm": "The wind drops", "breeze": "A breeze picks up", "swell": "Long swells roll in from somewhere", "rain": "It starts to rain",
	"fog": "Fog rolls in", "squall": "A squall hits! Small boats, take care", "gale": "It's blowing a gale! Get below, or hang on", "snow": "It starts to snow",
}
## Nell on the ship's radio, saying what's next.
const RADIO: Dictionary = {
	"calm": "Flat calm on the way. Enjoy it.",
	"breeze": "A bit of a breeze coming. Nothing to write home about.",
	"swell": "Long swells coming. The sky's clear. The sea isn't.",
	"rain": "Rain on the way. Good fishing, if you don't mind wet socks.",
	"fog": "Fog coming in. Go slow, and mind the rocks.",
	"squall": "Squall coming. Get the small boats in.",
	"gale": "Gale coming. Big water. Everyone stay with the ship.",
	"snow": "Snow on the way. Keep that stove lit.",
}

var main: Node3D
var now: String = "calm"
var coming: String = "breeze"
var _left: float = 60.0


func title() -> String:
	return TITLE[now]


## Waves are measured from trough to top.
func waves() -> float:
	return main.world.rough * 1.8


func cold() -> float:
	return float(COLD[now])


func srv_new_day() -> void:
	var day: int = main.kind_of_day()
	if main.phase == "boss" or (day == main.LAST_DAY and not main.free_play()):
		_srv_set("calm", "breeze")
	elif main.deep_sea():
		_srv_set(["breeze", "fog", "squall", "swell"][(day - 1) % 4], "breeze")
	elif int(main.crew.map) == 1:
		_srv_set("snow", "breeze")
	else:
		_srv_set(LAKE[day - 1][0], LAKE[day - 1].back())
	_left = randf_range(55.0, 85.0)


func srv_welcome(pid: int) -> void:
	_change.rpc_id(pid, now, coming, true)


func srv_tick(delta: float) -> void:
	if main.phase != "day":
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = randf_range(55.0, 95.0)
	var after: Array = NEXT[coming]
	if not main.deep_sea():
		after = LAKE[main.kind_of_day() - 1]
	_srv_set(coming, after[randi() % after.size()])


func _srv_set(kind: String, after: String) -> void:
	_change.rpc(kind, after, false)


## The world is sometimes rebuilt under us.
func again() -> void:
	main.world.set_weather(now)
	main.world.rough = main.world._rough_goal


@rpc("authority", "call_local", "reliable")
func _change(kind: String, after: String, quiet: bool) -> void:
	var fresh: bool = kind != now
	now = kind
	coming = after
	main.world.set_weather(kind)
	if quiet or not fresh or main.phase != "day":
		return
	main.hud.toast(NEWS[kind], 1 if kind == "gale" or kind == "squall" else 0)
	if kind == "gale" or kind == "squall":
		main.sfx.play("thunder", 0.8)
