extends Node2D

# Coordinates are arena metres in the X/Z plane, with forward (-Z) up.
# Godot caches this layer's draw commands. Only the dot moves each frame.
class PlayerDot extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO,1.62,Color("081828cc"),true,-1,true)
		draw_circle(Vector2.ZERO,1.28,Color.WHITE,true,-1,true)
		draw_circle(Vector2.ZERO,0.98,Color("00ead0"),true,-1,true)

var dot := PlayerDot.new()
var arena := Rect2()
var footprints: Array[Dictionary] = []
var player: Node3D

func configure(target: Node3D, structure: StaticBody3D, crates: StaticBody3D) -> void:
	player = target
	for body in [structure,crates]:
		for collider: CollisionShape3D in body.get_children():
			var shape := collider.shape
			var center := Vector2(collider.position.x,collider.position.z)
			if shape is CylinderShape3D:
				footprints.append({"center":center,"radius":shape.radius})
			elif shape is BoxShape3D:
				var bounds: AABB = collider.transform * AABB(-shape.size/2,shape.size)
				var rect := Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
				if bounds.end.y <= 0.001:
					arena = rect
					continue
				var tint := Color("b3c6cc")
				if body == crates:
					tint = Color("f6b762")
				elif shape.size.y < 0.4:
					tint = Color("547d91")
				footprints.append({"rect":rect,"color":tint})
	add_child(dot)
	get_parent().resized.connect(layout)
	layout()
	_process(0)

func layout() -> void:
	var viewport_size: Vector2 = get_parent().size
	var unit := minf(viewport_size.x/1600.0,viewport_size.y/702.0)
	scale = Vector2.ONE*unit*5.0
	position = Vector2(viewport_size.x-22*unit,22*unit)-Vector2(arena.end.x,arena.position.y)*scale

func _process(_delta: float) -> void:
	dot.position = Vector2(player.position.x,player.position.z)

func _draw() -> void:
	draw_rect(arena.grow(0.95),Color("091829db"))
	draw_rect(arena,Color("243749ed"))
	for x in range(-15,16,5):
		draw_line(Vector2(x,arena.position.y),Vector2(x,arena.end.y),Color("ffffff1e"),0.16)
	for y in range(-15,16,5):
		draw_line(Vector2(arena.position.x,y),Vector2(arena.end.x,y),Color("ffffff1e"),0.16)
	for item in footprints:
		if item.has("rect"):
			draw_rect(item.rect,item.color)
		else:
			draw_circle(item.center,item.radius,Color("ef7859"),true,-1,true)
	draw_rect(arena,Color("d1e1e4"),false,0.28)
