extends Node

const Arena = preload("res://arena.gd")
var training := true
var server := false
var smoke := false
var address := "127.0.0.1"
var port := 7000
var peer := ENetMultiplayerPeer.new()
var arena: Node3D
var connected := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--network":
			training = false
			continue
		if arg == "--server":
			server = true
		elif arg == "--smoke":
			smoke = true
		elif arg.begins_with("--address="):
			address = arg.trim_prefix("--address=")
		elif arg.begins_with("--port=") and arg.trim_prefix("--port=").is_valid_int():
			port = arg.trim_prefix("--port=").to_int()
		else:
			fail("Unknown argument: " + arg)
			return
	if not address.is_valid_ip_address() or ":" in address or port < 1 or port > 65535:
		fail("Expected an IPv4 address and port 1-65535")
		return

	if training and not server and not smoke:
		arena = preload("res://practice.gd").new()
		add_child(arena)
		if OS.has_feature("android") and OS.is_debug_build():
			measure_scene("launch")
		return

	arena = Arena.new()
	add_child(arena)
	arena.build(not server)
	if OS.has_feature("android") and OS.is_debug_build():
		measure_scene("launch")
	var endpoint := "%s:%d" % [address, port]
	if server:
		peer.set_bind_ip(address)
		var result := peer.create_server(port)
		if result != OK:
			fail("Cannot bind " + endpoint + ": " + error_string(result))
			return
		multiplayer.peer_connected.connect(func(id): print("PEER ", id))
		multiplayer.multiplayer_peer = peer
		print("LISTENING ", endpoint)
	else:
		arena.status.text = "CONNECTING    /    " + endpoint
		multiplayer.connected_to_server.connect(func():
			connected = true
			arena.status.text = "CONNECTED    /    " + endpoint
			print("CONNECTED ", endpoint))
		multiplayer.connection_failed.connect(disconnected)
		multiplayer.server_disconnected.connect(disconnected)
		var result := peer.create_client(address, port)
		if result != OK:
			fail("Cannot start client: " + error_string(result))
			return
		multiplayer.multiplayer_peer = peer
	if smoke:
		check_startup()

func disconnected() -> void:
	connected = false
	arena.status.text = "OFFLINE    /    Restart after starting the server"

func check_startup() -> void:
	for frame in 300:
		await get_tree().physics_frame
		if (server or connected) and arena.floor_verified():
			print("PASS ", "server" if server else "client", " floor collision")
			if not server:
				get_tree().quit()
			return
	fail("Startup check timed out")

func fail(message: String) -> void:
	printerr(message)
	get_tree().quit(1)

# The Android debug build reports the scene's actual viewport and rendered frames.
# Wait for warmup after each resume so loading time does not bias the sample.
var sample_generation := 0

func _notification(what: int) -> void:
	if not OS.has_feature("android") or not OS.is_debug_build():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		sample_generation += 1
		print("MB_PAUSE")
	elif what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		measure_scene("resume")

func measure_scene(phase: String) -> void:
	sample_generation += 1
	var generation := sample_generation
	await get_tree().create_timer(2.0).timeout
	if generation != sample_generation:
		return
	var start := Time.get_ticks_msec()
	var frames := Engine.get_frames_drawn()
	await get_tree().create_timer(5.0).timeout
	if generation != sample_generation:
		return
	var elapsed := Time.get_ticks_msec() - start
	var fps := 1000.0 * (Engine.get_frames_drawn() - frames) / elapsed
	var size := DisplayServer.window_get_size()
	print("MB_SAMPLE %s %d %d %.1f %s" % [phase, size.x, size.y, fps, arena.floor_verified()])
