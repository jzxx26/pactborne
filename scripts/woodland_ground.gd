extends Node2D
## Independent world-space base material, drawn behind the parent HUD/world
## canvas. Artist can replace the atlas without touching collision or quests.
const SHADER = preload("res://shaders/woodland_ground.gdshader")
const Woodland = preload("res://scripts/woodland_art.gd")
var extent: Vector2 = Vector2(3200,2000)

func _init() -> void:
	show_behind_parent=true
	var ground_material=ShaderMaterial.new()
	ground_material.shader=SHADER
	ground_material.set_shader_parameter("terrain_atlas",Woodland.TERRAIN)
	material=ground_material

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,extent),Color("#344435"))

func place(camera: Vector2, view: Rect2, world_size: Vector2) -> void:
	if extent!=world_size:
		extent=world_size
		queue_redraw()
	position=view.position-camera
