extends Node

const Arena = preload("res://arena.gd")
var server := false
var smoke := false
var address := "127.0.0.1"
var port := 7000
var peer := ENetMultiplayerPeer.new()
var arena: Node3D
var connected := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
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

	arena = Arena.new()
	add_child(arena)
	arena.build(not server)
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
