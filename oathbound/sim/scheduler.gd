class_name Scheduler
extends RefCounted
## Binary heap of [day, sequence, kind, data].

var heap: Array = []
var sequence: int = 0

func push(day: int, kind: String, data: Dictionary) -> void:
	heap.append([day, sequence, kind, data])
	sequence += 1
	var i := heap.size() - 1
	while i > 0:
		var parent: int = (i - 1) / 2
		if not _before(heap[i], heap[parent]):
			break
		_swap(i, parent)
		i = parent

func pop_due(today: int) -> Array:
	var due: Array = []
	while not heap.is_empty() and heap[0][0] <= today:
		due.append(_pop())
	return due

func _pop() -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var i := 0
		while true:
			var best := i
			for child in [2 * i + 1, 2 * i + 2]:
				if child < heap.size() and _before(heap[child], heap[best]):
					best = child
			if best == i:
				break
			_swap(i, best)
			i = best
	return top

func _before(a: Array, b: Array) -> bool:
	return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])

func _swap(i: int, j: int) -> void:
	var t: Array = heap[i]
	heap[i] = heap[j]
	heap[j] = t
