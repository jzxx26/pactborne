extends RefCounted
## Build immutable textured quads once, split into cullable chunks. All
## coordinates/UVs and per-vertex blend colors are retained from the art pass.
const CHUNK = 640.0

class QuadBatch:
	var vertices = PackedVector2Array()
	var uvs = PackedVector2Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()

	func add(dest: Rect2, src: Rect2, texture_size: Vector2, tint: Color, coverage: PackedFloat32Array) -> void:
		add_quad(PackedVector2Array([dest.position,Vector2(dest.end.x,dest.position.y),dest.end,Vector2(dest.position.x,dest.end.y)]),src,texture_size,tint,coverage)

	func add_quad(points:PackedVector2Array,src:Rect2,texture_size:Vector2,tint:Color,coverage:PackedFloat32Array) -> void:
		var first = vertices.size()
		vertices.append_array(points)
		uvs.append_array(PackedVector2Array([src.position/texture_size,Vector2(src.end.x,src.position.y)/texture_size,src.end/texture_size,Vector2(src.position.x,src.end.y)/texture_size]))
		for i in range(4):
			colors.append(Color(tint.r,tint.g,tint.b,tint.a*coverage[i]))
		indices.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))

	func build() -> ArrayMesh:
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_TEX_UV]=uvs
		arrays[Mesh.ARRAY_COLOR]=colors
		arrays[Mesh.ARRAY_INDEX]=indices
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		return mesh

var builders: Dictionary = {}
var chunks: Array[Dictionary] = []
var quad_count: int = 0
var texture: Texture2D
var texture_size: Vector2

func _init(tex: Texture2D) -> void:
	texture=tex
	# Gradient textures can be generated asynchronously; their configured width
	# and height are known immediately and are valid for normalized UVs.
	texture_size=tex.get_size()

func add(dest:Rect2,src:Rect2,tint:Color=Color.WHITE,coverage:PackedFloat32Array=PackedFloat32Array([1,1,1,1])) -> void:
	var id=Vector2i(floori(dest.position.x/CHUNK),floori(dest.position.y/CHUNK))
	if not builders.has(id):
		builders[id]=QuadBatch.new()
	builders[id].add(dest,src,texture_size,tint,coverage)
	quad_count+=1

func add_quad(anchor:Vector2,points:PackedVector2Array,src:Rect2,tint:Color,coverage:PackedFloat32Array) -> void:
	var id=Vector2i(floori(anchor.x/CHUNK),floori(anchor.y/CHUNK))
	if not builders.has(id): builders[id]=QuadBatch.new()
	builders[id].add_quad(points,src,texture_size,tint,coverage)
	quad_count+=1

func finish() -> void:
	for batch in builders.values():
		var mesh: ArrayMesh=batch.build()
		var aabb=mesh.get_aabb()
		chunks.append({"mesh":mesh,"rect":Rect2(Vector2(aabb.position.x,aabb.position.y),Vector2(aabb.size.x,aabb.size.y))})
	builders.clear()

func visible_count(view: Rect2) -> int:
	var count=0
	for chunk in chunks:
		if view.intersects(chunk.rect): count+=1
	return count

func extent() -> Rect2:
	var all=Rect2()
	for chunk in chunks: all=chunk.rect if all.size==Vector2.ZERO else all.merge(chunk.rect)
	return all

func draw(c:CanvasItem,view:Rect2) -> void:
	for chunk in chunks:
		if view.intersects(chunk.rect):
			c.draw_mesh(chunk.mesh,texture)
