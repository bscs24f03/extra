extends SceneTree

# Stable lateral route on the flat spawn pad. Measure rendered frames rather
# than physics ticks. Keep the normal Foundry renderer and HUD enabled.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := preload("res://practice.gd").new()
	root.add_child(scene)
	for i in 90:
		await physics_frame
	print("Viewport ",root.size)
	if "--fire" in OS.get_cmdline_user_args():
		scene.controls.touch(3,scene.controls.buttons.Fire,true)
	for sample in 3:
		var start := Time.get_ticks_usec()
		var frame := Engine.get_frames_drawn()
		var calls := 0
		var primitives := 0
		for i in 240:
			scene.controls.stick = Vector2(0.58 if (i+30)%120<60 else -0.58,0)
			await physics_frame
			calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			primitives += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var fps := (Engine.get_frames_drawn()-frame)*1000000.0/(Time.get_ticks_usec()-start)
		print("Sample %d  %.1f FPS  %.1f calls  %.1f primitives" % [sample+1,fps,calls/240.0,primitives/240.0])
	scene.controls.clear_input()
	scene.player.pistol.sound.stop()
	scene.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	quit()
