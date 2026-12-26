extends Control

var player: CharacterBody3D
var fingers := {}
var stick := Vector2.ZERO
var look := Vector2.ZERO
var jump := false
const STANCES := ["Stand", "Crouch", "Prone"]
# Centers and radii in the supplied 1600 x 702 landscape layout.
const LAYOUT := {
	"Crouch": Vector3(993, 239, 78),
	"L": Vector3(983, 381, 54),
	"R": Vector3(1130, 381, 54),
	"Jump": Vector3(1294, 509, 82),
	"Prone": Vector3(1203, 639, 53),
	"Stand": Vector3(1358, 639, 49),
}
var poses: Array[int] = []
var radii := {}
var pad_radius := 0.0
var pad := Vector2.ZERO
var buttons := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()

func layout() -> void:
	clear_input()
	var unit := minf(size.x / 1600.0, size.y / 702.0)
	pad = Vector2(size.x * 405 / 1600, size.y * 565 / 702)
	pad_radius = 100 * unit
	for key in LAYOUT:
		var ref: Vector3 = LAYOUT[key]
		buttons[key] = Vector2(size.x * ref.x / 1600, size.y * ref.y / 702)
		radii[key] = ref.z * unit
	# Convert the one-inch centre inset from display pixels to canvas units.
	var dpi := DisplayServer.screen_get_dpi()
	var scale_factor := get_viewport().get_screen_transform().get_scale().x
	var inset := clampf(dpi/maxf(scale_factor,0.01),radii["Crouch"]+5,minf(size.y*0.5,size.x*0.32))
	buttons["Crouch"] = Vector2(size.x-inset,inset)
	# Keep the lower cluster usable on unusually dense screens.
	for key in ["R","L","Jump"]:
		var delta: Vector2 = buttons[key]-buttons["Crouch"]
		var distance: float = radii[key]+radii["Crouch"]+3
		if delta.length() < distance:
			buttons[key] = buttons["Crouch"] + delta.normalized()*distance
	queue_redraw()

func movement() -> Vector2:
	var keys := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	return keys.normalized() if not keys.is_zero_approx() else stick

func running() -> bool:
	return (stick.length()>0.86 or Input.is_key_pressed(KEY_SHIFT)) and is_zero_approx(peek())

func peek() -> float:
	return float(fingers.values().has("R") or Input.is_key_pressed(KEY_E)) - float(fingers.values().has("L") or Input.is_key_pressed(KEY_Q))

func touch(id: int, point: Vector2, pressed: bool) -> void:
	if not pressed:
		if fingers.get(id) == "move":
			stick = Vector2.ZERO
		fingers.erase(id)
		return
	# Capture each contact until release, even when it crosses another control.
	if fingers.has(id):
		return
	for key in buttons:
		if point.distance_to(buttons[key]) <= radii[key]:
			fingers[id] = key
			if key == "Jump":
				jump = true
			elif key in STANCES:
				poses.append(STANCES.find(key))
			return
	if point.distance_to(pad) <= pad_radius * 1.15:
		if fingers.values().has("move"):
			return
		fingers[id] = "move"
		drag(id,point,Vector2.ZERO)
	elif point.x > size.x*0.32 and not fingers.values().has("look"):
		fingers[id] = "look"

func drag(id: int, point: Vector2, delta: Vector2) -> void:
	match fingers.get(id,""):
		"move":
			stick = ((point-pad)/(pad_radius * 0.8)).limit_length()
			if stick.length() < 0.10:
				stick = Vector2.ZERO
		"look", "L", "R":
			look += delta

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch(event.index,event.position,event.pressed and not event.canceled)
	elif event is InputEventScreenDrag:
		drag(event.index,event.position,event.relative)
	elif event is InputEventMouseButton and event.device != -1 and event.button_index == MOUSE_BUTTON_LEFT:
		touch(-2,event.position,event.pressed)
	elif event is InputEventMouseMotion and event.device != -1:
		drag(-2,event.position,event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: jump = true
			KEY_C: poses.append(1)
			KEY_Z: poses.append(2)
			KEY_X: poses.append(0)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		clear_input()

func clear_input() -> void:
	fingers.clear()
	stick = Vector2.ZERO
	look = Vector2.ZERO
	jump = false
	poses.clear()

var previous_display := []
func _process(_dt: float) -> void:
	if not player:
		return
	var display := [stick, fingers.values(), player.stance, player.climbing,
		player.is_on_floor(), movement().length_squared()>0, running()]
	if display != previous_display:
		previous_display = display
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
	label(Vector2(122,38),"SOLO   /   FOUNDRY",15)
	var state: String = ["Standing","Crouching","Prone"][player.stance]
	if player.climbing:
		state = "Climbing"
	elif not player.is_on_floor():
		state = "Airborne"
	elif player.stance == 0 and movement().length()>0:
		state = "Running" if running() else "Walking"
	label(Vector2(122,60),state,14,mint)
	draw_circle(pad,pad_radius,Color("10203155"),true,-1,true)
	draw_circle(pad,pad_radius,border,false,1.6,true)
	var knob := pad + stick * pad_radius * 0.72
	draw_circle(knob,pad_radius * 0.37,Color("ffffff95"),true,-1,true)
	for i in 2:
		var tip := pad - Vector2(0,pad_radius + 8 + i*7)
		draw_polyline([tip+Vector2(-9,5),tip,tip+Vector2(9,5)],mint if running() else border,3,true)
	for key in buttons:
		var pos: Vector2 = buttons[key]
		var r: float = radii[key]
		var active: bool = fingers.values().has(key) or key == STANCES[player.stance]
		draw_circle(pos,r,Color("112437a0" if active else "10203169"),true,-1,true)
		draw_circle(pos,r,mint if active else Color("ffffff84"),false,2.5 if active else 1.3,true)
		draw_set_transform(pos,0,Vector2.ONE*r/32.0)
		draw_action(key,mint if active else Color("ffffffed"))
		draw_set_transform(Vector2.ZERO)
	draw_circle(size/2,3,Color("142739"),false,2,true)
	draw_circle(size/2,2,Color.WHITE)

# Original compact silhouettes in a 64-unit circle.
func limb(points: PackedVector2Array, ink: Color, width := 4.5) -> void:
	draw_polyline(points,ink,width,true)
	for point in points:
		draw_circle(point,width/2,ink,true,-1,true)

func draw_action(action: String, ink: Color) -> void:
	match action:
		"Prone":
			draw_circle(Vector2(-13,-5),4.5,ink,true,-1,true)
			limb([Vector2(-7,1),Vector2(4,3)],ink,8)
			limb([Vector2(-6,1),Vector2(-12,6),Vector2(-22,6)],ink)
			limb([Vector2(4,3),Vector2(12,1),Vector2(22,5)],ink)
		"Crouch":
			draw_circle(Vector2(-4,-13),4.6,ink,true,-1,true)
			limb([Vector2(-2,-6),Vector2(4,5)],ink,8)
			limb([Vector2(-1,-5),Vector2(-8,1),Vector2(-16,-3)],ink)
			limb([Vector2(3,5),Vector2(-10,5),Vector2(-11,16)],ink)
			limb([Vector2(5,6),Vector2(7,15),Vector2(17,15)],ink)
		"L","R":
			var sign_x := -1 if action == "L" else 1
			draw_circle(Vector2(8*sign_x,-12),5,ink,true,-1,true)
			limb([Vector2(5*sign_x,-5),Vector2(-4*sign_x,12)],ink,10)
			limb([Vector2(4*sign_x,-3),Vector2(9*sign_x,6),Vector2(14*sign_x,0)],ink)
			limb([Vector2(-14*sign_x,-13),Vector2(-14*sign_x,15)],ink,2.5)
		"Jump":
			draw_circle(Vector2(1,-11),4.5,ink,true,-1,true)
			limb([Vector2(0,-4),Vector2(-2,6)],ink,8)
			limb([Vector2(-15,0),Vector2(-8,-6),Vector2(1,-3),Vector2(12,-17)],ink)
			limb([Vector2(-15,13),Vector2(-7,13),Vector2(-2,6),Vector2(8,3),Vector2(13,11)],ink)
		"Stand":
			draw_circle(Vector2(0,-15),4.6,ink,true,-1,true)
			limb([Vector2(0,-7),Vector2(0,5)],ink,8)
			limb([Vector2(-11,4),Vector2(-7,-6),Vector2(7,-6),Vector2(11,4)],ink)
			limb([Vector2(-6,18),Vector2(0,5),Vector2(6,18)],ink)
