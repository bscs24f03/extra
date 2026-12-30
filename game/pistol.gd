extends Node3D

signal fired(hit: Dictionary)
const MARKS := 16
var marks := MultiMesh.new()
var next_mark := 0
var flash := MeshInstance3D.new()
var tracer := MeshInstance3D.new()
var sound := AudioStreamPlayer.new()
const BURST_TIME := 0.15
var remaining := 0.0
var impact := MeshInstance3D.new()
var burst := ShaderMaterial.new()
var query := PhysicsRayQueryParameters3D.new()
var first_frame := false

func prepare(node: MeshInstance3D, mesh: Mesh, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	node.material_override = material
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	add_child(node)

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var disk := CylinderMesh.new()
	disk.top_radius = 0.042
	disk.bottom_radius = 0.042
	disk.height = 0.004
	disk.radial_segments = 10
	disk.rings = 0
	# Reuse a fixed ring of transforms and submit all marks in one draw.
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("171316")
	disk.material = ink
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.mesh = disk
	marks.instance_count = MARKS
	marks.visible_instance_count = 0
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = marks
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	var spark := SphereMesh.new()
	spark.radial_segments = 8
	spark.rings = 4
	spark.radius = 0.069
	spark.height = 0.138
	prepare(flash,spark,Color("ffce60"))
	prepare(tracer,BoxMesh.new(),Color("ffedaf"))
	var spark_quad := QuadMesh.new()
	spark_quad.size = Vector2(0.73,0.73)
	impact.mesh = spark_quad
	burst.shader = preload("res://impact.gdshader")
	impact.material_override = burst
	impact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	impact.hide()
	add_child(impact)
	sound.stream = report()
	sound.max_polyphony = 4
	add_child(sound)
	set_process(false)

# Synthesize the short crack and low tail once, without external samples.
func report() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(12000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 54
	var low := 0.0
	for i in 6000:
		var t := float(i)/clip.mix_rate
		var noise := rng.randf_range(-1,1)
		low = lerpf(low,noise,0.18)
		var sample := noise*0.55*exp(-95*t)+(low+0.36*sin(600*t+6*sin(38*t)))*exp(-23*t)
		data.encode_s16(2*i,roundi(clampf(sample,-1,1)*18000))
	clip.data = data
	return clip

func shoot(camera: Camera3D, shooter: CharacterBody3D, muzzle: Vector3) -> void:
	# Resolve the visible target first. Only a clear barrel path can reach it.
	var center := camera.get_viewport().get_visible_rect().get_center()
	var origin := camera.project_ray_origin(center)
	var end := origin+camera.project_ray_normal(center)*100
	query.from = origin
	query.to = end
	query.exclude = [shooter.get_rid()]
	var space := get_world_3d().direct_space_state
	var target := space.intersect_ray(query)
	if not target.is_empty():
		end = target.position

	# The animated barrel may already stick through a thin wall. Check
	# from inside the player to the muzzle before tracing the shot.
	var start := shooter.global_position
	start.y = muzzle.y
	query.from = start
	query.to = muzzle
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		muzzle = hit.position + hit.normal*0.015
	elif (end-muzzle).dot(-camera.global_basis.z) > 0.0:
		query.from = muzzle
		query.to = end + (end-muzzle).normalized()*0.002
		hit = space.intersect_ray(query)
	else:
		# A camera target behind the barrel cannot bend the shot backwards.
		end = muzzle-camera.global_basis.z*100.0
		query.from = muzzle
		query.to = end
		hit = space.intersect_ray(query)
	impact.visible = not hit.is_empty()
	if impact.visible:
		end = hit.position
		impact.position = end+(origin-end).normalized()*0.035
		burst.set_shader_parameter("age",0.0)
		var rotation_basis := Basis(Quaternion(Vector3.UP,hit.normal))
		marks.set_instance_transform(next_mark,Transform3D(rotation_basis,end+hit.normal*0.005))
		next_mark = (next_mark+1)%MARKS
		if marks.visible_instance_count<MARKS:
			marks.visible_instance_count += 1
	var path := end-muzzle
	tracer.visible = path.length_squared()>0.001
	if tracer.visible:
		tracer.transform = Transform3D(Basis(Quaternion(Vector3.BACK,path.normalized())).scaled_local(Vector3(0.008,0.008,path.length())),muzzle+path*0.5)
	flash.position = muzzle
	flash.show()
	remaining = BURST_TIME
	first_frame = true
	set_process(true)
	sound.play()
	fired.emit(hit)

func _process(dt: float) -> void:
	# Even a slow frame must present the flash at least once.
	if first_frame:
		first_frame = false
		return
	remaining -= dt
	if impact.visible:
		burst.set_shader_parameter("age",1.0-maxf(remaining,0)/BURST_TIME)
	if remaining <= BURST_TIME-0.058:
		flash.hide()
		tracer.hide()
	if remaining <= 0:
		impact.hide()
		set_process(false)
