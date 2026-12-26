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

func run() -> void:
	root.add_child(scene)
	await frames(15)
	var p := scene.player
	var ui := scene.controls
	verify(scene.floor_verified(),"grounded spawn")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://solo-test.png")
	press(1,ui.pad-Vector2(0,40))
	await frames(30)
	verify(p.position.z<11.5 and p.position.z>10.7,"walk")
	press(2,ui.buttons["L"])
	await frames(12)
	verify(p.lean < -0.2,"peek while walking")
	press(2,Vector2.ZERO,false)
	press(3,ui.buttons["R"])
	await frames(20)
	verify(p.lean > 0.2,"right peek")
	press(3,Vector2.ZERO,false)
	ui.drag(1,ui.pad-Vector2(0,86),Vector2.ZERO)
	await frames(21)
	verify(p.velocity.z < -5,"sprint")
	press(2,ui.buttons["Jump"])
	await frames(20)
	verify(p.position.y>0.8,"jump")
	press(2,Vector2.ZERO,false)
	await frames(35)
	press(1,Vector2.ZERO,false)
	await frames(20)
	verify(p.position.z<4.5 and p.is_on_floor(),"clear rail and land")
	for i in [1,2,0]:
		press(2,ui.buttons[["Stand","Crouch","Prone"][i]])
		await frames(3)
		press(2,Vector2.ZERO,false)
		verify(p.stance==i,"stance "+str(i))
	p.set_pose(2)
	p.position = Vector3(0,0.02,-7)
	await frames(6)
	p.set_pose(0)
	verify(p.stance==2,"underpass blocks standing")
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
	quit(1 if failures else 0)
