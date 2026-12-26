extends Node3D

const Runner = preload("res://runner.gd")
const Controls = preload("res://controls.gd")
var player := Runner.new()
var controls := Controls.new()
var paints := {}

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("357ccb")
	sky.sky_horizon_color = Color("d6eef5")
	sky.sky_curve = 0.24
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dae7ff")
	env.ambient_light_energy = 0.38
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_color = Color("ffefda")
	sun.light_energy = 0.69
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48
	build_yard()
	add_child(controls)
	player.controls = controls
	add_child(player)
	player.position = Vector3(0, 0.05, 12)
	controls.player = player

func floor_verified() -> bool:
	return player.is_on_floor()

func box(pos: Vector3, size: Vector3, tint: String, solid := false) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	if not paints.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		paints[tint] = mat
	mesh.material = paints[tint]
	node.mesh = mesh
	add_child(node)
	node.position = pos
	if solid:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		body.add_child(collider)
		add_child(body)
		body.position = pos

func build_yard() -> void:
	box(Vector3(0,-0.25,0),Vector3(36,0.5,40),"897f71",true)
	for side in [-1,1]:
		box(Vector3(17.8*side,1,0),Vector3(0.4,2,40),"526371",true)
		box(Vector3(0,1,19.8*side),Vector3(36,2,0.4),"526371",true)
		for x in [-14,-5,5,14]:
			box(Vector3(x,0.01,side*10),Vector3(0.09,0.02,17),"e4ac48")
		for z in range(-16,17,4):
			box(Vector3(side*2,0.01,z),Vector3(0.13,0.02,1.9),"d7cbaa")
			box(Vector3(17.5*side,1.2,z),Vector3(0.3,2.4,0.4),"263e51")
		for j in range(11):
			var peak := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.radial_segments = 7
			cone.top_radius = 1.5
			cone.bottom_radius = 15
			cone.height = 18 + (j*7)%17
			peak.mesh = cone
			add_child(peak)
			peak.position = Vector3((j-5)*12,-4,side*(42+(j%3)*6))
			peak.material_override = paints["526371"]
	for location in [Vector3(-9,0,5),Vector3(10,0,-3),Vector3(-7,0,-14),Vector3(11,0,13)]:
		container_at(location,"117582")
	for location in [Vector3(9,0,6),Vector3(-11,0,-5),Vector3(6,0,-14)]:
		container_at(location,"e86632")
	# A low jump rail, a waist-high divider and a crawl underpass.
	for p in [Vector3(0,0.24,5),Vector3(-5,0.65,-2),Vector3(6,0.65,-7)]:
		box(p,Vector3(3.5,p.y*2,0.5),"394957",true)
		box(p+Vector3(0,p.y,0),Vector3(3.5,0.04,0.52),"ffc453")
	for x in [-1.8,1.8]:
		box(Vector3(x,1,-7),Vector3(0.4,2,3),"32465b",true)
	box(Vector3(0,1.4,-7),Vector3(3.2,1.2,3),"eba944",true)
	for x in [-15,15]:
		for z in [-12,0,11]:
			box(Vector3(x,0.8,z),Vector3(1.6,1.6,1.6),"b67642",true)
			for offset in [-0.52,0.52]:
				box(Vector3(x+offset,0.8,z),Vector3(0.1,1.63,1.64),"583e32")

func container_at(p: Vector3, tint: String) -> void:
	box(p+Vector3.UP*1.45,Vector3(6,2.9,2.6),tint,true)
	for side in [-1,1]:
		box(p+Vector3(0,2.68,side*1.31),Vector3(6,0.13,0.06),"ffe9c4")
		for i in range(-5,6):
			box(p+Vector3(i*0.51,1.3,side*1.31),Vector3(0.10,2.55,0.07),tint)
