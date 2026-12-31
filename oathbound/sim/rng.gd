class_name Rng
extends RefCounted
## Our own 32-bit generator (splitmix32) so an engine update cannot change results.

const MASK := 0xFFFFFFFF

var seed_value: int
var states: Dictionary = {}

func _init(seed: int = 0) -> void:
	seed_value = seed

func next(stream: String) -> int:
	if not states.has(stream):
		states[stream] = (seed_value + stream.md5_text().substr(0, 8).hex_to_int()) & MASK
	var state: int = (states[stream] + 0x9E3779B9) & MASK
	states[stream] = state
	var z: int = state
	z = ((z ^ (z >> 16)) * 0x85EBCA6B) & MASK
	z = ((z ^ (z >> 13)) * 0xC2B2AE35) & MASK
	return z ^ (z >> 16)

## Integer in [0, n).
func below(stream: String, n: int) -> int:
	return next(stream) % n

## True with probability num/den.
func chance(stream: String, num: int, den: int) -> bool:
	return below(stream, den) < num
