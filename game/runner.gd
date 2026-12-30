extends CharacterBody3D

const HEIGHTS := [1.84, 1.18, 0.56]
var controls: Control
var stance := 0
var collider := CollisionShape3D.new()
var shape := CapsuleShape3D.new()
var model := Node3D.new()
var actor := preload("res://operator.gd").new()
var sweeps := {}
var pistol := preload("res://pistol.gd").new()
const SHOT_INTERVAL := 1.0/6.0
const MAGAZINE := 40
const RELOAD_TIME := 1.8
const MAX_HEALTH := 100
var health := MAX_HEALTH:
	set(value):
		health = clampi(value,0,MAX_HEALTH)
var ammo := MAGAZINE
var reload_left := 0.0
var cooldown := 0.0
var aim_time := 0.0
var camera := Camera3D.new()
var pitch := -0.11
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
	camera.fov = 65.0
	add_child(camera)
	add_child(pistol)
	add_child(model)
	model.add_child(actor)
	for radius in [0.19,0.15,0.16]:
		var probe := SphereShape3D.new()
		probe.radius = radius
		var sweep := PhysicsShapeQueryParameters3D.new()
		sweep.shape = probe
		sweep.exclude = [get_rid()]
		sweeps[radius] = sweep
	floor_snap_length = 0.24
	floor_constant_speed = true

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
	cooldown = maxf(0.0,cooldown-dt)
	if controls.reload_requested and ammo < MAGAZINE and reload_left == 0.0:
		reload_left = RELOAD_TIME
	controls.reload_requested = false
	if reload_left > 0.0:
		# Discard taps during reload. A held trigger is sampled again on completion.
		controls.fire = false
		reload_left = maxf(0.0,reload_left-dt)
		if reload_left < 0.00001:
			reload_left = 0.0
			ammo = MAGAZINE
	var shooting: bool = not climbing and reload_left == 0.0 and ammo > 0 and cooldown<0.00001 and (controls.fire or controls.trigger_down())
	if shooting or climbing:
		controls.fire = false
	aim_time = 0.28 if shooting else maxf(0,aim_time-dt)
	var previous_yaw := rotation.y
	rotation.y -= controls.look.x * 0.005
	if stance == 2 and previous_yaw != rotation.y and not fits(collider.shape,shape.height):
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
		# Cancel if crouching, prone, or blocked from standing under cover.
		if stance != 0:
			controls.auto_run = false
		var stick: Vector2 = controls.movement()
		# Turn the visible body independently of camera yaw. Keep the long crawl box aligned.
		var lateral := absf(stick.x)
		var turn := smoothstep(1.25,1.85,lateral/maxf(absf(stick.y),0.01))*smoothstep(0.16,0.45,lateral)
		var heading := -signf(stick.x)*PI*0.5*turn
		var old_heading := model.rotation.y
		model.rotation.y = 0.0 if aim_time>0 else rotate_toward(old_heading,heading,dt*10.0)
		if stance == 2 and model.rotation.y != old_heading:
			if not fits(collider.shape,shape.height):
				model.rotation.y = old_heading
			collider.rotation.y = model.rotation.y
		lean = move_toward(lean,0.0 if aim_time>0 else stick.x*(1.0-turn)*0.12,dt)
		var speed := 2.9
		if stance == 1:
			speed = 1.9
		elif stance == 2:
			speed = 1.05
		elif controls.running():
			speed = 5.8
		var direction := basis * Vector3(stick.x,0,stick.y)
		# Bound acceleration in the ground plane, including diagonal input.
		var horizontal := Vector2(velocity.x,velocity.z)
		var acceleration := 24.0 if is_on_floor() else 6.0
		horizontal = horizontal.move_toward(Vector2(direction.x,direction.z)*speed,dt*acceleration)
		velocity.x = horizontal.x
		velocity.z = horizontal.y
		if controls.jump and is_on_floor():
			if stance == 0:
				velocity.y = 5.8
			else:
				set_pose(0)
		controls.jump = false
		velocity.y = maxf(-42,velocity.y-16*dt)
		var before := velocity.y
		move_and_slide()
		if is_on_floor() and before < -3.0:
			actor.impact = minf(-before/8,1)
		try_climb(direction)
	var travel := get_real_velocity().slide(Vector3.UP).length() if not climbing else 0.0
	var reach := sin(PI*climb_time/0.34) if climbing else 0.0
	var ground := model.global_basis.transposed()*get_floor_normal() if is_on_floor() else Vector3.UP
	actor.aim_weight = minf(1,aim_time*10)
	actor.aim_pitch = pitch
	actor.animate(dt,travel,stance,lean,is_on_floor(),reach,ground,velocity.dot(model.global_basis.z)>0.1)
	camera.rotation.x = pitch
	# Stance changes leave the horizon fixed. Only overhead geometry lowers the camera.
	var base := Vector3.UP*0.32
	var pivot := base + safe_offset(base,Vector3.UP*1.24,0.19)
	var shoulder := safe_offset(pivot,Vector3.RIGHT*0.46,0.15)
	var anchor := pivot + shoulder
	camera.position = anchor + safe_offset(anchor,camera.basis.z*1.65,0.16)
	model.visible = camera.position.distance_to(anchor)>0.65
	if shooting and not climbing:
		var wrist := actor.global_transform*actor.get_bone_global_pose(actor.RIGHT_HAND)
		cooldown = SHOT_INTERVAL
		ammo -= 1
		if ammo == 0:
			reload_left = RELOAD_TIME
		pistol.shoot(camera,self,wrist*Vector3(-0.025,-0.263,-0.082))
		actor.kick = 1.0

func safe_offset(origin: Vector3, motion: Vector3, radius: float) -> Vector3:
	if motion.is_zero_approx():
		return Vector3.ZERO
	var sweep: PhysicsShapeQueryParameters3D = sweeps[radius]
	sweep.transform = Transform3D(Basis.IDENTITY,to_global(origin))
	sweep.motion = basis * motion
	return motion * get_world_3d().direct_space_state.cast_motion(sweep)[0]
