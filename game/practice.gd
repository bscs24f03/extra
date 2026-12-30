extends Node3D

const Runner = preload("res://runner.gd")
const Controls = preload("res://controls.gd")
var player := Runner.new()
var controls := Controls.new()
var minimap := preload("res://minimap.gd").new()
const RUST := "ce572a"
const GOLD := "f2a339"
const STEEL := "344256"
const CREAM := "ffe5af"
var blocks := []
var drums := []
var metal := []
var grasses := []
var structure := StaticBody3D.new()
var crates := StaticBody3D.new()

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("579acd")
	sky.sky_horizon_color = Color("ffefd2")
	sky.sky_curve = 0.24
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff1dc")
	env.ambient_light_energy = 0.44
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_color = Color("ffefda")
	sun.light_energy = 0.69
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 38
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(structure)
	add_child(crates)
	crates.add_to_group("climbable")
	build_yard()
	batch(blocks,BoxMesh.new())
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 12
	cylinder.rings = 0
	cylinder.height = 1
	batch(drums,cylinder,0.58,0.36)
	dress_yard()
	batch(metal,BoxMesh.new(),0.65,0.33)
	# A double-sided tapered blade replaces each 12-triangle grass box.
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tip in [Vector3(-0.5,-0.5,0),Vector3(0.18,0.5,0.35),Vector3(0.5,-0.5,0)]:
		blade.set_normal(Vector3(0,0.35,1).normalized())
		blade.add_vertex(tip)
	batch(grasses,blade.commit())
	add_child(controls)
	player.controls = controls
	add_child(player)
	player.position = Vector3(0, 0.05, 12)
	controls.player = player
	controls.add_child(minimap)
	minimap.configure(player,structure,crates)

func floor_verified() -> bool:
	return player.is_on_floor()

# Static detail is batched by material. Only solid gameplay volumes get shapes.
func batch(parts: Array, mesh: Mesh, metallic := 0.0, roughness := 0.86) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = roughness
	material.metallic = metallic
	if mesh is ArrayMesh:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0,material)
	else:
		mesh.material = material
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = mesh
	instances.instance_count = parts.size()
	for i in parts.size():
		instances.set_instance_transform(i,parts[i][0])
		instances.set_instance_color(i,parts[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	parts.clear()
	add_child(node)

func solid(body: StaticBody3D, shape: Shape3D, pos: Vector3, axes := Basis.IDENTITY) -> void:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = Transform3D(axes,pos)
	body.add_child(c)

func box(pos: Vector3, size: Vector3, tint: String, wall := false, axes := Basis.IDENTITY) -> void:
	var parts := metal if tint in [STEEL,GOLD,RUST,"177d88"] else blocks
	parts.append([Transform3D(axes*Basis.from_scale(size),pos),Color(tint)])
	if wall:
		var shape := BoxShape3D.new()
		shape.size = size
		solid(structure,shape,pos,axes)

func crate(x: float, z: float, h := 0.92, base := 0.0) -> void:
	var p := Vector3(x,base+h/2,z)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6,h,1.6)
	solid(crates,shape,p)
	box(p,shape.size-Vector3.ONE*0.04,"ad6532")
	for side in [-1,1]:
		for edge in [-1,1]:
			box(p+Vector3(side*0.73,0,edge*0.73),Vector3(0.14,h,0.14),"784027")
			box(p+Vector3(0,edge*(h/2-0.07),side*0.75),Vector3(1.4,0.14,0.1),"e8ac5c")
			box(p+Vector3(side*0.75,edge*(h/2-0.07),0),Vector3(0.1,0.14,1.4),"e8ac5c")
		box(p+Vector3(0,0,side*0.79),Vector3(1.37,0.105,0.025),"e6a557",false,Basis(Vector3.BACK,atan((h-0.28)/1.3)))
		box(p+Vector3(side*0.47,h/2,0),Vector3(0.11,0.02,1.54),GOLD if h<=0.92 else STEEL)
	if h<=0.92:
		for side in [-1,1]:
			for wing in [-1,1]:
				box(p+Vector3(wing*0.085,0.03,side*0.81),Vector3(0.24,0.07,0.02),CREAM,false,Basis(Vector3.BACK,-wing*0.6))

func barrel(x: float, z: float, tint: String) -> void:
	var shape := CylinderShape3D.new()
	shape.height = 1.1
	shape.radius = 0.39
	solid(structure,shape,Vector3(x,0.55,z))
	for band in [[0.55,1.1,0.76,tint],[0.05,0.08,0.8,STEEL],[1.06,0.08,0.8,STEEL],[0.35,0.12,0.79,CREAM],[0.78,0.12,0.79,CREAM]]:
		drums.append([Transform3D(Basis.from_scale(Vector3(band[2],band[1],band[2])),Vector3(x,band[0],z)),Color(band[3])])

func loft(side: int) -> void:
	var x := side*9.0
	var color := RUST if side==1 else "177d88"
	# Walkable gallery, sheltered lower route and windowed upper firing room.
	box(Vector3(x,2.85,0),Vector3(7,0.3,7),STEEL,true)
	for dx in [-3.2,3.2]:
		for dz in [-3.2,3.2]:
			box(Vector3(x+dx,1.35,dz),Vector3(0.55,2.7,0.55),color,true)
		if dx*side > 0:
			box(Vector3(x+dx,3.46,0),Vector3(0.35,0.92,6.7),color,true)
		else:
			for end in [-1,1]:
				box(Vector3(x+dx,3.46,end*2.4),Vector3(0.35,0.92,1.9),color,true)
	box(Vector3(x+side*3.2,4.7,0),Vector3(0.4,1.8,3.5),color,true)
	box(Vector3(x+side*2.35,5.64,0),Vector3(2.5,0.18,7),STEEL,true)
	for end in [-1,1]:
		for wing in [-1,1]:
			var p := Vector3(x+wing*2.37,3.5,end*3.25)
			box(p,Vector3(2.25,1,0.4),color,true)
			box(p+Vector3(0,0.51,0),Vector3(2.25,0.055,0.42),GOLD)
		box(Vector3(x+side*3,4.7,end*3.25),Vector3(0.7,1.7,0.4),color,true)
		box(Vector3(x+side*2.25,5.35,end*3.25),Vector3(2.5,0.44,0.4),color,true)
		box(Vector3(x,2.85,end*3.51),Vector3(6.95,0.12,0.03),GOLD)
	# The top surface goes from y=0 to y=3 over an eight metre run.
	var axes := Basis(Vector3.RIGHT,side*atan(3.0/8))
	var center := Vector3(x,1.5,7.5*side)
	box(center-axes.y*0.1,Vector3(2.4,0.2,sqrt(73.0)),STEEL,true,axes)
	for edge in [-1,1]:
		box(center+Vector3(edge*1.13,0.01,0),Vector3(0.12,0.025,sqrt(73.0)),GOLD,false,axes)
	for i in range(-4,5):
		box(center+axes.z*i*0.86+axes.y*0.008,Vector3(1.9,0.015,0.075),"849099",false,axes)

func build_yard() -> void:
	box(Vector3(0,-0.25,0),Vector3(36,0.5,40),"515768",true)
	for side in [-1,1]:
		box(Vector3(17.8*side,2,0),Vector3(0.4,4,40),RUST,true)
		box(Vector3(0,2,19.8*side),Vector3(36,4,0.4),RUST,true)
		box(Vector3(17.8*side,4,0),Vector3(0.5,0.16,40),GOLD)
		box(Vector3(0,4,19.8*side),Vector3(36,0.16,0.5),GOLD)
		for j in range(-3,4):
			box(Vector3(17.48*side,2,j*6),Vector3(0.32,4,0.33),STEEL,true)
			box(Vector3(j*5,2,19.48*side),Vector3(0.33,4,0.32),STEEL,true)
			box(Vector3(j*5,0.006,0),Vector3(0.03,0.01,39),"444959")
			box(Vector3(0,0.006,j*5),Vector3(35,0.01,0.03),"444959")
		for x in [2.4,13.7]:
			box(Vector3(side*x,0.012,0),Vector3(0.09,0.012,36),GOLD)
		for i in range(-8,9):
			box(Vector3(side*2.72,0.015,i*2),Vector3(0.11,0.014,0.86),CREAM)
		loft(side)
		# Staggered bridge parapets keep the centre open to both approaches.
		box(Vector3(2.8*side,3.5,1.42*side),Vector3(3.7,1,0.2),RUST,true)
		box(Vector3(2.8*side,4,1.42*side),Vector3(3.7,0.09,0.24),GOLD)
		box(Vector3(4.3*side,3.2,1.36*side),Vector3(1.05,6.4,1.2),RUST,true)
		for h in [5.5,5.85]:
			box(Vector3(4.3*side,h,1.36*side),Vector3(1.07,0.15,1.22),CREAM)
		crate(4*side,9*side)
		crate(5.65*side,9*side,1.65)
		crate(4*side,7.3*side)
		crate(7*side,-6*side,1.6)
		crate(8.65*side,-6*side)
		crate(14.8*side,6*side)
		crate(14.8*side,7.65*side,1.6)
		crate(10.4*side,14.5*side,1.65)
		crate(12.05*side,14.5*side)
		crate(7*side,-2*side,0.8,3)
		# Blind corners break up the long perimeter lanes.
		box(Vector3(side*15.8,1.2,side*1.8),Vector3(3.1,2.4,0.38),STEEL,true)
		box(Vector3(side*14.45,1.2,side*0.86),Vector3(0.4,2.4,1.55),STEEL,true)
		box(Vector3(side*15.8,2.39,side*1.8),Vector3(3.1,0.09,0.4),GOLD)
		crate(15.3*side,-14.6*side)
		crate(15.3*side,-16.25*side,1.65)
		crate(8.1*side,-15.8*side)
		barrel(6.9*side,-15.8*side,"188d99")
		barrel(2.85*side,14.6*side,"c53524")
		barrel(3.72*side,14.6*side,"c53524")
		barrel(5.9*side,7.45*side,"cb3628")
		barrel(14.6*side,-5*side,"188d99")
		barrel(15.45*side,-5.4*side,"cb3628")
		barrel(5.2*side,-13*side,"cb3628")
		box(Vector3(4*side,0.66,-12*side),Vector3(4,1.32,0.46),"8a94a0",true)
		box(Vector3(14.5*side,0.64,-10*side),Vector3(3.8,1.28,0.46),"8a94a0",true)
		box(Vector3(0,1.05,16*side),Vector3(6,2.1,0.55),STEEL,true)
		for n in range(-2,3):
			box(Vector3(n*0.72,1.1,15.71*side),Vector3(0.32,1,0.04),GOLD,false,Basis(Vector3.BACK,-0.45))
	box(Vector3(0,2.85,0),Vector3(11,0.3,3),STEEL,true)
	box(Vector3(0,0.24,5),Vector3(3.5,0.48,0.5),STEEL,true)
	box(Vector3(0,0.48,5),Vector3(3.5,0.04,0.52),GOLD)
	for x in [-1.8,1.8]:
		box(Vector3(x,1,-7),Vector3(0.4,2,3),STEEL,true)
	box(Vector3(0,1.4,-7),Vector3(3.2,1.2,3),GOLD,true)

func effect(mesh: Mesh, pos: Vector3, shader: Shader) -> void:
	var node := MeshInstance3D.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 19.0
	add_child(node)

func dress_yard() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 510
	var wet := PlaneMesh.new()
	wet.size = Vector2(3.6,2.1)
	var steam := BoxMesh.new()
	var lite := "--lite" in OS.get_cmdline_user_args()
	for side in [-1,1]:
		var vent := Vector3(-4.0*side,0,6.4*side)
		for i in range(-3,4):
			box(vent+Vector3(i*0.095,0.025,0),Vector3(0.055,0.05,0.66),STEEL)
		if not lite:
			effect(steam,vent+Vector3.UP*0.55,preload("res://vapor.gdshader"))
			effect(wet,Vector3(1.25*side,0.018,9.4*side),preload("res://wet.gdshader"))
		# Seeded grass clumps around wall seams and the foot of the vents.
		for i in 54:
			var center := Vector3(side*17.02,0,rng.randf_range(-18,18))
			if i<18:
				center = Vector3(rng.randf_range(-16,16),0,18.95*side)
			elif i<25:
				center = vent+Vector3(-0.56,0,rng.randf_range(-0.42,0.42))
			for j in 9:
				var h := rng.randf_range(0.14,0.48)
				var axes := Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.RIGHT,rng.randf_range(0.05,0.76))
				var origin := center+Vector3(rng.randf_range(-0.15,0.15),0,rng.randf_range(-0.15,0.15))
				var transform_blade := Transform3D(axes.scaled_local(Vector3(0.045,h,0.018)),origin+axes.y*h/2)
				grasses.append([transform_blade,Color("416443").lerp(Color("c0bb58"),rng.randf())])
		var sparks := CPUParticles3D.new()
		sparks.position = vent
		sparks.amount = 18
		sparks.lifetime = 1.45
		sparks.direction = Vector3.UP
		sparks.spread = 23
		sparks.initial_velocity_min = 0.45
		sparks.initial_velocity_max = 1.3
		sparks.gravity = Vector3(0.23,-0.6,0)
		sparks.scale_amount_min = 0.35
		var mote := BoxMesh.new()
		mote.size = Vector3(0.022,0.04,0.022)
		var glow := StandardMaterial3D.new()
		glow.emission_enabled = true
		glow.emission = Color("ffaa38")
		mote.material = glow
		sparks.mesh = mote
		sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sparks)
