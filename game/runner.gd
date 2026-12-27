extends CharacterBody3D

const HEIGHTS := [1.84, 1.18, 0.56]
var controls: Control
var stance := 0
var collider := CollisionShape3D.new()
var shape := CapsuleShape3D.new()
var model := Node3D.new()
var torso := Node3D.new()
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var camera := Camera3D.new()
var pitch := -0.18
var phase := 0.0
var lean := 0.0
const MAX_CLIMB := 0.92
var climbing := false
var climb_start := Vector3.ZERO
var climb_end := Vector3.ZERO
var climb_time := 0.0

func _ready() -> void:
	shape.radius = 0.28
	shape.height = HEIGHTS[0]
	collider.shape = shape
	add_child(collider)
	collider.position.y = shape.height / 2
	add_child(camera)
	add_child(model)
	model.add_child(torso)
	# Model space is relative to the hips.
	piece(torso,Vector3(0,0.33,0),Vector3(0.5,0.64,0.32),"194756")
	piece(torso,Vector3(0,0.1,0),Vector3(0.54,0.12,0.36),"19283a")
	piece(torso,Vector3(0,0.8,0),Vector3(0.34,0.33,0.32),"a66343")
	piece(torso,Vector3(0,0.91,0),Vector3(0.42,0.22,0.42),"203047")
	piece(torso,Vector3(0,0.88,0),Vector3(0.43,0.052,0.43),"ff903c")
	piece(torso,Vector3(0,0.8,-0.17),Vector3(0.38,0.1,0.05),"58dade")
	piece(torso,Vector3(0,0.39,0.19),Vector3(0.41,0.46,0.18),"263649")
	piece(torso,Vector3(0,0.45,0.29),Vector3(0.32,0.07,0.03),"ff9234")
	for side in [-1,1]:
		var arm := Node3D.new()
		torso.add_child(arm)
		arm.position = Vector3(side*0.33,0.56,0)
		arms.append(arm)
		piece(arm,Vector3(0,-0.13,0),Vector3(0.17,0.3,0.24),"26838a")
		piece(arm,Vector3(0,-0.27,0),Vector3(0.18,0.07,0.25),"ff9234")
		piece(arm,Vector3(0,-0.42,-0.04),Vector3(0.15,0.25,0.17),"bd7b53")
		piece(arm,Vector3(0,-0.57,-0.07),Vector3(0.17,0.15,0.2),"19283a")
		var leg := Node3D.new()
		model.add_child(leg)
		leg.position.x = side*0.14
		legs.append(leg)
		piece(leg,Vector3(0,-0.19,0),Vector3(0.21,0.39,0.25),"34485c")
		var knee := Node3D.new()
		leg.add_child(knee)
		knee.position.y = -0.38
		knees.append(knee)
		piece(knee,Vector3(0,-0.14,0),Vector3(0.20,0.32,0.23),"314056")
		piece(knee,Vector3(0,-0.35,-0.04),Vector3(0.23,0.18,0.34),"152437")

func piece(parent: Node3D, center: Vector3, size: Vector3, color: String) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mesh.material = mat
	part.mesh = mesh
	parent.add_child(part)
	part.position = center

func fits(candidate: Shape3D, height: float) -> bool:
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = candidate
	check.transform = global_transform * Transform3D(model.basis,Vector3.ZERO)
	check.transform.origin += Vector3.UP*(height/2+0.015)
	check.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(check,1).is_empty()

func set_pose(next: int) -> void:
	if not is_on_floor() or next == stance:
		return
	var h: float = HEIGHTS[next]
	var candidate: Shape3D
	if next == 2:
		var crawl := BoxShape3D.new()
		crawl.size = Vector3(0.70,h,2.1)
		candidate = crawl
	else:
		var upright := CapsuleShape3D.new()
		upright.radius = 0.28
		upright.height = h
		candidate = upright
	if not fits(candidate,h):
		return
	stance = next
	shape.height = h
	collider.shape = candidate
	collider.rotation.y = model.rotation.y if next == 2 else 0.0
	collider.position.y = h/2

# Only mantle tagged crates. Sweep the full standing capsule up and across
# before committing, so a roof, a higher stack or a corner blocks the move.
func try_climb(direction: Vector3) -> void:
	if stance != 0 or not is_on_floor() or direction.length() < 0.25:
		return
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if not hit.get_collider().is_in_group("climbable"):
			continue
		var normal := hit.get_normal()
		if absf(normal.y)>0.05 or direction.normalized().dot(normal)>-0.65:
			continue
		var target := global_position - normal*0.7
		var ray := PhysicsRayQueryParameters3D.create(target+Vector3.UP*(MAX_CLIMB+0.03),target)
		ray.exclude = [get_rid()]
		var top := get_world_3d().direct_space_state.intersect_ray(ray)
		if top.is_empty() or top.collider != hit.get_collider():
			continue
		var rise: float = top.position.y - global_position.y
		if rise <= 0.02 or rise > MAX_CLIMB + 0.001:
			continue
		var lift := Vector3.UP*(rise+0.015)
		if test_move(global_transform,lift) or test_move(global_transform.translated(lift),target-global_position):
			continue
		climb_start = global_position
		climb_end = target+lift
		climb_time = 0.0
		climbing = true
		velocity = Vector3.ZERO
		return

func advance_climb(dt: float) -> void:
	climb_time += dt
	var next := climb_start.lerp(climb_end,smoothstep(0.17,0.34,climb_time))
	next.y = lerpf(climb_start.y,climb_end.y,smoothstep(0.0,0.17,climb_time))
	if move_and_collide(next-global_position) or climb_time >= 0.34:
		climbing = false

func _physics_process(dt: float) -> void:
	var previous_yaw := rotation.y
	rotation.y -= controls.look.x * 0.005
	if stance == 2 and not fits(collider.shape,shape.height):
		rotation.y = previous_yaw
	pitch = clampf(pitch - controls.look.y*0.004,-1.1,0.65)
	controls.look = Vector2.ZERO
	if climbing:
		controls.poses.clear()
		controls.jump = false
		advance_climb(dt)
	else:
		for requested in controls.poses:
			# From prone every stance button requests standing.
			set_pose(0 if stance == 2 or requested == stance else requested)
		controls.poses.clear()
		var stick: Vector2 = controls.movement()
		# Turn the visible body independently of camera yaw. Keep the long crawl box aligned.
		if stick.length_squared() > 0.01:
			var old_heading := model.rotation.y
			model.rotation.y = rotate_toward(old_heading,atan2(-stick.x,-stick.y),dt*10.0)
			if stance == 2:
				if not fits(collider.shape,shape.height):
					model.rotation.y = old_heading
				collider.rotation.y = model.rotation.y
		var speed := 2.9
		if stance == 1:
			speed = 1.9
		elif stance == 2:
			speed = 1.05
		elif controls.running():
			speed = 5.8
		var direction := basis * Vector3(stick.x,0,stick.y)
		velocity.x = move_toward(velocity.x,direction.x*speed,dt*24)
		velocity.z = move_toward(velocity.z,direction.z*speed,dt*24)
		if controls.jump and is_on_floor():
			if stance == 0:
				velocity.y = 5.8
			else:
				set_pose(0)
		controls.jump = false
		velocity.y -= 16*dt
		move_and_slide()
		try_climb(direction)
	var travel := Vector2(velocity.x,velocity.z).length()
	phase += dt*travel*3.0
	var stride := sin(phase)*minf(travel*0.24,0.68) if is_on_floor() else 0.35
	var offset := safe_offset(Vector3.UP*(shape.height-0.27),Vector3.RIGHT*controls.peek()*0.42,0.22)
	lean = move_toward(lean,offset.x,dt*3)
	pose_model(stride)
	if climbing:
		var reach := sin(PI*climb_time/0.34)
		torso.rotation.x -= 0.45*reach
		for arm in arms:
			arm.rotation.x = 0.3+1.9*reach
		legs[0].rotation.x = reach
		knees[0].rotation.x = -1.2*reach
	camera.rotation.x = pitch
	# Stance changes leave the horizon fixed. Only overhead geometry lowers the camera.
	var base := Vector3.UP*0.32
	var pivot := base + safe_offset(base,Vector3.UP*1.4,0.19)
	var shoulder := safe_offset(pivot,Vector3.RIGHT*(0.42+lean),0.15)
	var anchor := pivot + shoulder
	camera.position = anchor + safe_offset(anchor,camera.basis.z*3.25,0.16)
	torso.visible = camera.position.distance_to(anchor)>0.65
	for leg in legs:
		leg.visible = torso.visible

func safe_offset(origin: Vector3, motion: Vector3, radius: float) -> Vector3:
	if motion.is_zero_approx():
		return Vector3.ZERO
	var check := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	check.shape = sphere
	check.transform.origin = to_global(origin)
	check.motion = basis * motion
	check.exclude = [get_rid()]
	return motion * get_world_3d().direct_space_state.cast_motion(check)[0]

func pose_model(stride: float) -> void:
	var prone := stance == 2
	var hip: float = [0.82,0.46,0.28][stance]
	torso.position = Vector3(lean*0.55,hip,0)
	torso.rotation.z = -lean*0.45
	torso.rotation.x = -PI/2 if prone else (-0.4 if stance == 1 else -0.06)
	torso.scale.y = 0.75 if stance == 1 else 1.0
	for i in 2:
		var swing := stride if i == 0 else -stride
		arms[i].rotation.x = 2.95 + swing*0.25 if prone else 0.3-swing
		legs[i].position.y = hip
		legs[i].rotation.x = -PI/2+swing*0.15 if prone else swing
		if stance == 1:
			legs[i].rotation.x = 0.98+swing*0.4
			knees[i].rotation.x = -1.96
		else:
			knees[i].rotation.x = 0.0 if prone else minf(0.0,swing*0.65)
