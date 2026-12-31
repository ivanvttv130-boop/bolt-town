extends Node

var callback: Callable

func refresh() -> void:
	if callback.is_valid():
		callback.call()
