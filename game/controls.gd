extends Control

var player: CharacterBody3D
var fingers := {}
var stick := Vector2.ZERO
var look := Vector2.ZERO
var jump := false
var pose := -1
var pad := Vector2.ZERO
var buttons := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()

func layout() -> void:
	pad = Vector2(119,size.y-112)
	var corner := size-Vector2(68,65)
	buttons = {"Jump":corner-Vector2(0,89),"Crouch":corner-Vector2(88,0),
		"Prone":corner,"Stand":corner-Vector2(176,0),
		"L":corner-Vector2(88,168),"R":corner-Vector2(0,168)}
	queue_redraw()

func movement() -> Vector2:
	var keys := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	return keys.normalized() if not keys.is_zero_approx() else stick

func running() -> bool:
	return stick.length()>0.86 or Input.is_key_pressed(KEY_SHIFT)

func peek() -> float:
	return float(fingers.values().has("R") or Input.is_key_pressed(KEY_E)) - float(fingers.values().has("L") or Input.is_key_pressed(KEY_Q))

func touch(id: int, point: Vector2, pressed: bool) -> void:
	if not pressed:
		if fingers.get(id) == "move":
			stick = Vector2.ZERO
		fingers.erase(id)
		return
	for key in buttons:
		if point.distance_to(buttons[key]) < 39:
			fingers[id] = key
			if key == "Jump":
				jump = true
			elif key in ["Stand","Crouch","Prone"]:
				pose = ["Stand","Crouch","Prone"].find(key)
			return
	if point.distance_to(pad) < 104 and not fingers.values().has("move"):
		fingers[id] = "move"
		drag(id,point,Vector2.ZERO)
	elif point.x > size.x*0.32 and not fingers.values().has("look"):
		fingers[id] = "look"

func drag(id: int, point: Vector2, delta: Vector2) -> void:
	match fingers.get(id,""):
		"move":
			stick = ((point-pad)/66.0).limit_length()
			if stick.length() < 0.10:
				stick = Vector2.ZERO
		"look":
			look += delta

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag:
		drag(event.index,event.position,event.relative)
	elif event is InputEventMouseButton and event.device != -1 and event.button_index == MOUSE_BUTTON_LEFT:
		touch(-2,event.position,event.pressed)
	elif event is InputEventMouseMotion and event.device != -1:
		drag(-2,event.position,event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: jump = true
			KEY_C: pose = 1
			KEY_Z: pose = 2
			KEY_X: pose = 0

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		fingers.clear()
		stick = Vector2.ZERO
		look = Vector2.ZERO
		jump = false
		pose = -1

func _process(_dt: float) -> void:
	queue_redraw()

func label(center: Vector2, text: String, pixels: int, tint := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,center+Vector2(-90,pixels*0.34),text,HORIZONTAL_ALIGNMENT_CENTER,180,pixels,tint)

func _draw() -> void:
	if not player:
		return
	var dark := Color("112437ba")
	var mint := Color("72f4dc")
	var border := Color("efffffa0")
	draw_rect(Rect2(24,22,196,53),dark)
	draw_rect(Rect2(24,22,4,53),mint)
	label(Vector2(122,38),"SOLO   /   DEPOT",15)
	var state: String = ["Standing","Crouching","Prone"][player.stance]
	if not player.is_on_floor():
		state = "Airborne"
	elif player.stance == 0 and movement().length()>0:
		state = "Running" if running() else "Walking"
	label(Vector2(122,60),state,14,mint)
	draw_circle(pad,79,Color("12283765"))
	draw_circle(pad,79,border,false,2,true)
	draw_circle(pad+stick*62,29,Color("dffafadb"),true,-1,true)
	draw_rect(Rect2(pad.x-53,pad.y-109,106,24),dark)
	label(pad+Vector2(0,-97),"MOVE  /  RUN",13)
	for key in buttons:
		var pos: Vector2 = buttons[key]
		var on: bool = fingers.values().has(key) or key == ["Stand","Crouch","Prone"][player.stance]
		draw_circle(pos,34,dark,true,-1,true)
		draw_circle(pos,34,mint if on else border,false,3 if on else 1.5,true)
		label(pos,("Peek "+key) if key in ["L","R"] else key,14,mint if on else Color.WHITE)
	draw_circle(size/2,3,Color("142739"),false,2,true)
	draw_circle(size/2,2,Color.WHITE)
