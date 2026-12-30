extends SceneTree

var scene := preload("res://practice.gd").new()
var hits: Array[Dictionary] = []
var failed := false
var camera: Camera3D
var testing_cover := false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ",label)
	failed = failed or not condition

func record(hit: Dictionary) -> void:
	hits.append(hit)
	if not testing_cover and not hit.is_empty():
		check(camera.unproject_position(hit.position).distance_to(scene.controls.size/2)<0.1,"hit projects to center dot")
		check(hit.collider!=scene.player,"ignore self")

func run() -> void:
	root.add_child(scene)
	var ui := scene.controls
	var p := scene.player
	camera = p.camera
	p.pistol.fired.connect(record)
	for i in 15: await physics_frame
	var button: Vector2 = ui.buttons.Fire
	check(button.x<ui.size.x*0.5 and button.y<ui.size.y*0.25,"top left fire")
	check(is_equal_approx(ui.radii.Fire,ui.pad_radius),"fire matches joystick size")
	check(is_equal_approx(button.x,ui.pad.x),"fire above joystick")
	check(button.y>ui.pad_radius and button.y-ui.pad_radius<ui.pad_radius*0.15,"fire clears top edge")
	ui.touch(3,button+Vector2.RIGHT*ui.pad_radius*0.95,true)
	await physics_frame
	check(hits.size()==1 and not hits[0].is_empty(),"first solid surface")
	check(p.pistol.flash.visible and p.pistol.tracer.visible and p.pistol.impact.visible,"shot effects")
	check(camera.unproject_position(p.pistol.impact.position).distance_to(ui.size/2)<0.1,"impact flash on crosshair")
	ui.touch(3,button,false)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://pistol-shot.png")
	for i in 15: await physics_frame
	check(hits.size()==1 and not p.pistol.flash.visible,"single shot and effects clear")
	ui.touch(0,ui.pad-Vector2(0,50),true)
	ui.touch(1,ui.size/2,true)
	for key in [-1,1]:
		ui.drag(1,ui.size/2,Vector2(45*key,8))
		for i in 10: await physics_frame
		ui.touch(3,button,true)
		await physics_frame
		check(ui.fingers.size()==3 and p.velocity.length()>0.5 and not hits.back().is_empty(),"moving fire with look and "+str(key))
		ui.touch(3,button,false)
	check(hits.size()==3,"three shots")
	ui.touch(3,button,true)
	ui.clear_input()
	await physics_frame
	check(hits.size()==3,"pause clears queued fire")
	for i in 12: await physics_frame
	p.pitch=0.64
	ui.touch(3,button,true)
	ui.touch(3,button,false)
	await physics_frame
	check(hits.size()==4 and hits.back().is_empty(),"sky miss")
	check(not p.pistol.impact.visible,"no impact on sky")
	p.pitch = -0.28
	for i in 12: await physics_frame
	var start := hits.size()
	ui.touch(3,button,true)
	for i in 60:
		if i==25: ui.look = Vector2(90,0)
		await physics_frame
	ui.touch(3,button,false)
	check(hits.size()==start+6,"six shots in one second")
	check(not hits[start].is_empty() and not hits.back().is_empty() and hits[start].position.distance_to(hits.back().position)>0.5,"held fire follows camera")
	for i in 14: await physics_frame
	check(hits.size()==start+6 and not p.pistol.impact.visible,"release stops repeat and clears sparks")
	for i in 2:
		ui.touch(3,button,true)
		ui.touch(3,button,false)
		await physics_frame
	check(hits.size()==start+7,"rapid taps respect cooldown")
	for i in 10: await physics_frame
	check(hits.size()==start+8,"buffered tap fires once")
	ui.touch(3,button,true)
	for i in 110: await physics_frame
	ui.clear_input()
	var stopped := hits.size()
	for i in 14: await physics_frame
	check(hits.size()==stopped,"focus loss stops held fire")
	check(stopped>16 and p.pistol.marks.visible_instance_count==16 and p.pistol.next_mark==(stopped-1)%16,"bounded impact pool")
	check(p.ammo==40-stopped,"one round per shot")
	check(ui.buttons.Reload.x+ui.radii.Reload+ui.pad_radius*0.5 < ui.buttons.Crouch.x-ui.radii.Crouch,"gap between reload and crouch")
	ui.touch(4,ui.buttons.Reload,true)
	ui.touch(4,ui.buttons.Reload,false)
	await physics_frame
	check(p.reload_left>0 and p.stance==0,"manual reload without crouching")
	for i in 50: await physics_frame
	ui.touch(4,ui.buttons.Reload,true)
	ui.touch(4,ui.buttons.Reload,false)
	ui.touch(3,button,true)
	ui.touch(3,button,false)
	for i in 60: await physics_frame
	check(p.ammo==40 and p.reload_left==0 and hits.size()==stopped,"reload ignores repeated requests and fire taps")
	ui.touch(4,ui.buttons.Reload,true)
	ui.touch(4,ui.buttons.Reload,false)
	ui.touch(3,button,true)
	for i in 391: await physics_frame
	check(p.ammo==0 and hits.size()==stopped+40 and p.reload_left>0,"empty after 40 shots starts automatic reload")
	for i in 105: await physics_frame
	check(hits.size()==stopped+40,"no fire during reload")
	for i in 5: await physics_frame
	check(hits.size()==stopped+41 and p.ammo==39,"held trigger resumes after reload")
	ui.clear_input()
	check(p.health==100,"full health at spawn")
	p.health = -5
	check(p.health==0,"health lower bound")
	p.health = 120
	check(p.health==100,"health upper bound")
	testing_cover = true
	p.position = Vector3(4,0.02,11)
	p.pitch = -0.06
	p.rotation.y = 0
	for i in 20: await physics_frame
	for pose in [1,2,0]:
		p.set_pose(pose)
		for i in 24: await physics_frame
		ui.touch(3,button,true)
		await physics_frame
		ui.touch(3,button,false)
		var point: Vector3 = hits.back().get("position",Vector3.ZERO)
		check(not hits.back().is_empty() and (point.z<7 if pose==0 else absf(point.z-9.8)<0.01),"crate blocks low shots only, pose "+str(pose))
	p.position = Vector3(4,0.02,10.2)
	for i in 6: await physics_frame
	p.set_pose(1)
	for i in 24: await physics_frame
	ui.touch(3,button,true)
	await physics_frame
	ui.touch(3,button,false)
	check(p.stance==1 and not hits.back().is_empty() and absf(hits.back().position.z-9.8)<0.01 and p.pistol.flash.position.z>9.8,"barrel inside crate stops on front face")
	p.pistol.sound.stop()
	scene.queue_free()
	# Let the audio thread release queued playback before exiting fixed-frame tests.
	await process_frame
	OS.delay_msec(100)
	await process_frame
	quit(1 if failed else 0)
