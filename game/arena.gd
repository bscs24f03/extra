extends Node3D

const SIZE := Vector3(16, 0.5, 12)
var floor_body := StaticBody3D.new()
var probe := CharacterBody3D.new()
var status := Label.new()

func build(visible_scene: bool) -> void:
	add_child(floor_body)
	floor_body.position.y = -0.25
	add_box_shape(floor_body, SIZE)
	add_child(probe)
	probe.position.y = 3
	add_box_shape(probe, Vector3.ONE)
	if visible_scene:
		draw_range()
	else:
		status.free()

func add_box_shape(body: PhysicsBody3D, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)

func _physics_process(delta: float) -> void:
	probe.velocity.y -= 9.8 * delta
	probe.move_and_slide()

func floor_verified() -> bool:
	return probe.is_on_floor() and absf(probe.position.y - 0.5) < 0.01

func block(parent: Node3D, pos: Vector3, size: Vector3, color: String) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	mesh.material = material
	node.mesh = mesh
	parent.add_child(node)
	node.position = pos

func draw_range() -> void:
	block(floor_body, Vector3.ZERO, SIZE, "334d61")
	block(probe, Vector3.ZERO, Vector3.ONE, "ff9a42")
	for x in range(-7, 8):
		block(self, Vector3(x, 0.002, 0), Vector3(0.018, 0.004, 12), "59788b")
	for z in range(-5, 6):
		block(self, Vector3(0, 0.002, z), Vector3(16, 0.004, 0.018), "59788b")
	for side in [-1, 1]:
		block(self, Vector3(side * 7.95, 0.01, 0), Vector3(0.1, 0.02, 12), "53d6c3")
		block(self, Vector3(0, 0.01, side * 5.95), Vector3(16, 0.02, 0.1), "53d6c3")
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-52, -32, 0)
	light.shadow_enabled = true
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(11, 12, 16)
	camera.look_at(Vector3.ZERO)
	camera.fov = 53
	var title := Label.new()
	add_child(title)
	title.position = Vector2(26, 20)
	title.text = "MINI BATTLE    /    Physics test"
	title.add_theme_font_size_override("font_size", 22)
	add_child(status)
	status.position = Vector2(26, 54)
	status.modulate = Color("70edd7")
