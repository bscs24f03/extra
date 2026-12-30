extends SceneTree

var scene := preload("res://practice.gd").new()
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func verify(ok: bool, action: String) -> void:
	print("PASS " if ok else "FAIL ",action)
	if not ok:
		failures += 1

func press(id: int, position: Vector2, down := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = position
	event.pressed = down
	scene.controls._input(event)

func check_grip(label: String) -> void:
	var rig := scene.player.actor
	var right := rig.get_bone_global_pose(rig.RIGHT_HAND)
	var left := rig.get_bone_global_pose(rig.LEFT_HAND)
	var expected := right * (Basis(Vector3.RIGHT,-PI/2)*rig.SUPPORT)
	verify(left.origin.distance_to(expected)<0.002 and left.basis.is_equal_approx(right.basis),"two-hand grip "+label)

func run() -> void:
	root.add_child(scene)
	await frames(15)
	var p := scene.player
	var ui := scene.controls
	verify(scene.floor_verified(),"grounded spawn")
	var map := scene.minimap
	verify(map.arena==Rect2(-18,-20,36,40),"minimap matches yard floor")
	verify(map.footprints.size()==scene.structure.get_child_count()+scene.crates.get_child_count()-1,"minimap includes all solid cover")
	verify(map.dot.position.is_equal_approx(Vector2(0,12)),"spawn dot at south lane")
	verify(map.to_global(map.arena.position).x>ui.size.x*0.8 and map.to_global(map.arena.end).x<ui.size.x and map.to_global(map.arena.position).y>0,"minimap inside upper right")
	check_grip("standing")
	verify(p.actor.get_bone_count()==15 and p.actor.body.mesh.get_surface_count()==1,"one skinned character surface")
	verify(p.actor.body.skin.get_bind_count()==15,"character joints bound")
	verify(ui.ICONS.get_width()==1152,"button texture loaded")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://solo-test.png")
	press(1,ui.pad-Vector2(0,ui.pad_radius*0.48))
	await frames(30)
	verify(p.position.z<11.5 and p.position.z>10.7,"walk")
	verify(map.dot.position.y<11.5 and absf(map.dot.position.y-p.position.z)<0.1,"dot tracks forward motion")
	verify(not ui.buttons.has("L") and not ui.buttons.has("R"),"peek buttons removed")
	await frames(32)
	ui.drag(1,ui.pad-Vector2(0,86),Vector2.ZERO)
	await frames(21)
	verify(p.velocity.z < -5,"sprint")
	check_grip("run")
	verify(p.actor.gait>0.9,"sprint drives stride")
	press(2,ui.buttons["Jump"])
	await frames(20)
	verify(p.position.y>0.8,"jump")
	check_grip("jump")
	verify(p.actor.airborne>0.9,"legs tuck in flight")
	press(2,Vector2.ZERO,false)
	var absorbed := false
	for tick in 35:
		await physics_frame
		absorbed = absorbed or p.actor.impact > 0.1
	verify(absorbed,"landing compresses legs")
	press(1,Vector2.ZERO,false)
	await frames(20)
	verify(p.position.z<4.5 and p.is_on_floor(),"clear rail and land")
	verify(ui.buttons.Crouch.x < ui.buttons.Prone.x and ui.buttons.Crouch.y == ui.buttons.Prone.y and ui.buttons.Jump.x == ui.buttons.Prone.x and ui.buttons.Jump.y < ui.buttons.Prone.y,"stance layout")
	var view := p.camera.position
	for i in [1,2,0]:
		press(2,ui.buttons[["Stand","Crouch","Prone"][i]])
		await frames(3)
		press(2,Vector2.ZERO,false)
		verify(p.stance==i,"stance "+str(i))
		await frames(12)
		verify(absf(p.actor.get_bone_pose_position(0).y-[0.928,0.463,0.15][i])<0.01,"settled pelvis "+str(i))
		check_grip(ui.STANCES[i])
		verify(p.camera.position.is_equal_approx(view),"stable stance camera "+str(i))
	for side in [1,-1]:
		press(1,ui.pad+Vector2(side*ui.pad_radius*0.4,0))
		await frames(23)
		verify(-p.model.basis.z.x*side>0.99 and is_zero_approx(p.rotation.y),"face movement without rotating camera "+str(side))
		press(1,Vector2.ZERO,false)
		await frames(10)
	for start in 3:
		for target in 3:
			p.set_pose(start)
			var button: String = ui.STANCES[target]
			press(7,ui.buttons[button])
			press(7,Vector2.ZERO,false)
			await frames(2)
			verify(p.stance==(0 if start==target or start==2 else target),ui.STANCES[start]+" to "+button)
	press(7,ui.buttons["Crouch"])
	press(7,Vector2.ZERO,false)
	press(7,ui.buttons["Crouch"])
	press(7,Vector2.ZERO,false)
	await frames(3)
	verify(p.stance==0,"two quick crouch taps return to standing")
	press(0,ui.pad-Vector2(0,ui.pad_radius))
	press(2,ui.size/2)
	press(4,ui.buttons["Fire"])
	press(6,ui.buttons["Crouch"])
	var swipe := InputEventScreenDrag.new()
	swipe.index = 2
	swipe.position = ui.buttons["Prone"]
	swipe.relative = Vector2(34,15)
	ui._input(swipe)
	await frames(10)
	verify(ui.fingers.size()==4 and p.velocity.length()>1 and p.rotation.y<0 and p.stance==1,"four contacts move, look, fire and crouch")
	press(6,Vector2.ZERO,false)
	press(4,Vector2.ZERO,false)
	await frames(10)
	verify(ui.fingers.size()==2 and not ui.trigger_down() and ui.running() and p.stance==1,"independent release and persistent stance")
	press(0,Vector2.ZERO,false)
	var yaw := p.rotation.y
	ui._input(swipe)
	await frames(8)
	verify(ui.movement().is_zero_approx() and p.rotation.y<yaw,"look stays captured over stance control")
	press(2,Vector2.ZERO,false)
	var fixed_view := p.camera.global_basis
	press(8,ui.size*Vector2(0.4,0.45))
	ui.drag(8,ui.size/2,Vector2(100,50))
	await frames(3)
	verify(p.camera.global_basis.is_equal_approx(fixed_view),"left swipe ignored")
	press(8,Vector2.ZERO,false)
	p.rotation.y = 0
	p.set_pose(2)
	p.position = Vector3(0,0.02,-7)
	await frames(6)
	press(5,ui.buttons["Prone"])
	press(5,Vector2.ZERO,false)
	await frames(2)
	verify(p.stance==2,"underpass blocks standing")
	verify(p.camera.position.y<0.8,"camera clears crawl tunnel")
	for key in ["Jump","Crouch"]:
		press(5,ui.buttons[key])
		press(5,Vector2.ZERO,false)
		await frames(3)
		verify(p.stance==2 and p.is_on_floor(),"underpass blocks "+key+" from prone")
	p.position = Vector3(0,0.02,18.5)
	await frames(6)
	p.set_pose(0)
	press(1,ui.pad+Vector2(0,80))
	await frames(28)
	verify(p.position.z<19.6 and p.camera.global_position.z<19.6,"player and camera stop at boundary")
	press(2,ui.size/2)
	ui.drag(2,ui.size/2,Vector2(50,50))
	await frames(3)
	verify(p.rotation.y<0 and p.pitch < -0.2,"camera drag")
	ui._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	verify(ui.movement().is_zero_approx() and ui.fingers.is_empty(),"pause clears input")
	# Leave enough space behind the feet to enter prone after the wall test.
	p.position = Vector3(0,0.02,12)
	p.velocity = Vector3.ZERO
	await frames(8)
	for stance in [1,2]:
		p.set_pose(stance)
		verify(p.stance==stance,"enter stance before jump "+str(stance))
		press(6,ui.buttons["Jump"])
		press(6,Vector2.ZERO,false)
		await frames(4)
		verify(p.stance==0 and p.is_on_floor(),"jump stands without lift from "+str(stance))
	p.position = Vector3(0,0.02,14)
	p.rotation.y = 0
	await frames(8)
	press(1,ui.pad-Vector2(0,ui.pad_radius))
	await frames(20)
	verify(p.velocity.z < -5.6,"full stick sprint")
	for input in [Vector2.DOWN,Vector2(-0.5,-0.5),Vector2(0.5,0.5)]:
		ui.drag(1,ui.pad+input*ui.pad_radius,Vector2.ZERO)
		await frames(30)
		verify(is_zero_approx(p.model.rotation.y) and p.velocity.z*input.y>0 and is_zero_approx(p.rotation.y),"forward-facing travel "+str(input))
	press(1,Vector2.ZERO,false)
	await frames(20)
	for x in [4.0,5.65]:
		p.position = Vector3(x,0.02,11)
		await frames(8)
		press(1,ui.pad-Vector2(0,ui.pad_radius))
		await frames(36)
		press(1,Vector2.ZERO,false)
		await frames(20)
		if x==4.0:
			verify(absf(p.position.y-0.92)<0.025 and p.is_on_floor(),"climb half-height crate")
		else:
			verify(p.position.y<0.02 and p.position.z>9.8,"reject tall crate")
	for side in [-1,1]:
		p.position = Vector3(side*9,0.02,side*12.2)
		p.rotation.y = PI if side<0 else 0.0
		await frames(8)
		press(1,ui.pad-Vector2(0,ui.pad_radius))
		await frames(44)
		verify(p.actor.slope.z>0.25,"feet follow ramp "+str(side))
		await frames(71)
		press(1,Vector2.ZERO,false)
		await frames(18)
		verify(absf(p.position.y-3)<0.05 and p.is_on_floor(),"reach upper deck "+str(side))
	p.position = Vector3(0,3.03,0)
	await frames(10)
	verify(absf(p.position.y-3)<0.02,"bridge is walkable")
	p.position = Vector3(-9,3.02,0)
	p.rotation.y = 0
	await frames(6)
	press(1,ui.pad+Vector2(ui.pad_radius,0))
	await frames(184)
	press(1,Vector2.ZERO,false)
	await frames(18)
	verify(p.position.x>7 and absf(p.position.y-3)<0.05,"cross both bridge entrances without jumping")
	verify(map.dot.position.is_equal_approx(Vector2(p.position.x,p.position.z)),"dot tracks bridge crossing without elevation offset")
	ui.stick = Vector2.ONE.normalized()
	p.velocity = Vector3.ZERO
	await frames(1)
	verify(Vector2(p.velocity.x,p.velocity.z).length()<=0.401,"diagonal acceleration capped")
	ui.stick = Vector2.ZERO
	p.position = Vector3(0,0.05,12)
	p.velocity = Vector3.ZERO
	await frames(12)
	var run_button: Vector2 = ui.buttons.Run
	verify(run_button.x==ui.pad.x and run_button.y-ui.radii.Run>ui.buttons.Fire.y+ui.pad_radius and run_button.y+ui.radii.Run<ui.pad.y-ui.pad_radius*1.15,"Run clear of Fire and joystick")
	press(3,run_button)
	press(3,run_button,false)
	await frames(22)
	verify(ui.auto_run and p.velocity.z < -5.7,"tap and release keeps sprinting")
	press(3,run_button)
	press(3,run_button,false)
	await frames(20)
	verify(not ui.auto_run and absf(p.velocity.z)<0.01,"second tap stops")
	p.set_pose(1)
	press(3,run_button)
	press(3,run_button,false)
	await frames(18)
	verify(p.stance==0 and ui.auto_run and p.velocity.z < -5.7,"run stands up and sprints")
	press(1,ui.pad)
	ui.drag(1,ui.pad+Vector2.RIGHT*ui.pad_radius*0.4,Vector2.ZERO)
	await frames(20)
	verify(not ui.auto_run and not ui.running() and p.velocity.x>1 and absf(p.velocity.z)<0.01,"joystick overrides direction and speed")
	press(1,Vector2.ZERO,false)
	await frames(10)
	verify(ui.movement().is_zero_approx() and p.velocity.length()<0.01,"release does not restart auto-run")
	press(3,run_button)
	press(3,run_button,false)
	ui.clear_input()
	verify(not ui.auto_run,"focus loss cancels auto-run")
	quit(1 if failures else 0)
