class_name PaintNode
extends Node2D
## A scene node that draws through a retained painter.

var ink := PaintLayers.new()
## Called with the painter on every repaint.
var art: Callable


func _init(drawing := Callable()) -> void:
	art = drawing


func _draw() -> void:
	ink.begin(self, Rect2(0, 0, 1935, 900))
	art.call(ink)
	ink.finish()
