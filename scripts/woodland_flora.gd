extends Node2D
## Cached undergrowth with GPU wind. Drawn between ground and world canvas.
const SHADER = preload("res://shaders/woodland_flora.gdshader")
var batches

func _init() -> void:
	show_behind_parent=true
	material=ShaderMaterial.new()
	material.shader=SHADER

func place(camera:Vector2,view:Rect2,source) -> void:
	position=view.position-camera
	if batches!=source:
		batches=source
		queue_redraw()

func _draw() -> void:
	if batches!=null: batches.draw(self,batches.extent())
