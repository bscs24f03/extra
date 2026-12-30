extends Control

const SIGHTS := preload("res://sights.svg")
const ICONS := preload("res://actions.svg")
const ICON_SLOT := {"Crouch":0,"L":1,"R":2,"Jump":3,"Prone":4,"Stand":5}

var player: CharacterBody3D
var fingers := {}
var stick := Vector2.ZERO
var look := Vector2.ZERO
var jump := false
# Retain a quick press until the next eligible physics tick.
var fire := false
var key_fire := false
var mouse_fire := false

func trigger_down() -> bool:
	return key_fire or mouse_fire or fingers.find_key("Fire") != null

const STANCES := ["Stand", "Crouch", "Prone"]
# Centers and radii in the supplied 1600 x 702 landscape layout.
const LAYOUT := {
	"Crouch": Vector3(1170, 609, 78),
	"L": Vector3(983, 381, 54),
	"R": Vector3(1130, 381, 54),
	"Jump": Vector3(1340, 446, 82),
	"Prone": Vector3(1340, 609, 53),
	"Stand": Vector3(1480, 609, 49),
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
	var radius := 82.0*unit
	var scale_x := get_viewport().get_screen_transform().get_scale().x
	var inches := 2.0*DisplayServer.screen_get_dpi()/maxf(0.01,scale_x)
	radii["Fire"] = radius
	var left := minf(size.x*0.45,228.0+radius)
	buttons["Fire"] = Vector2(clampf(inches,left,size.x*0.45),radius+18*unit)
	queue_redraw()

func movement() -> Vector2:
	var keys := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	return keys.normalized() if not keys.is_zero_approx() else stick

func running() -> bool:
	return (stick.length()>0.86 or Input.is_key_pressed(KEY_SHIFT)) and is_zero_approx(peek())

func peek() -> float:
	return float(fingers.find_key("R") != null or Input.is_key_pressed(KEY_E)) - float(fingers.find_key("L") != null or Input.is_key_pressed(KEY_Q))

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
			if key == "Fire":
				fire = true
			elif key == "Jump":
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
	elif event is InputEventMouseButton and event.device != -1 and event.button_index == MOUSE_BUTTON_RIGHT:
		mouse_fire = event.pressed
		fire = fire or event.pressed
	elif event is InputEventMouseMotion and event.device != -1:
		drag(-2,event.position,event.relative)
	elif event is InputEventKey and event.keycode == KEY_F and not event.echo:
		key_fire = event.pressed
		fire = fire or event.pressed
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
	fire = false
	key_fire = false
	mouse_fire = false
	poses.clear()

var previous_display := []
func _process(_dt: float) -> void:
	if not player:
		return
	var display := [stick, fingers.values(), trigger_down(), player.stance, player.climbing,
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
		var active: bool = fingers.find_key(key) != null or key == STANCES[player.stance]
		draw_circle(pos,r,Color("112437a0" if active else "10203169"),true,-1,true)
		draw_circle(pos,r,mint if active else Color("ffffff84"),false,2.5 if active else 1.3,true)
	# Submit all six tinted silhouettes together from the same texture.
	for key in ICON_SLOT:
		var r: float = radii[key]
		var active: bool = fingers.find_key(key) != null or key == STANCES[player.stance]
		var dst := Rect2(buttons[key]-Vector2.ONE*r,Vector2.ONE*(2*r))
		draw_texture_rect_region(ICONS,dst,Rect2(192*ICON_SLOT[key],0,192,192),mint if active else Color("ffffffed"))
	var hot := trigger_down()
	var center: Vector2 = buttons.Fire
	var radius: float = radii.Fire
	reticle(center+Vector2.UP*radius*0.13,radius*0.44,mint if hot else Color.WHITE)
	label(center+Vector2.DOWN*radius*0.55,"FIRE",maxi(11,roundi(radius*0.27)),mint if hot else Color.WHITE)
	reticle(size/2,clampf(size.y*0.017,8,14),Color.WHITE,true)

# Four round-ended strokes and a separated center dot. A fine outline
# keeps the black reticle legible against dark surfaces.
func reticle(center: Vector2, extent: float, ink: Color, outline := false) -> void:
	var half := extent*1.125
	var dst := Rect2(center-Vector2.ONE*half,Vector2.ONE*half*2)
	draw_texture_rect_region(SIGHTS,dst,Rect2(144 if outline else 0,0,144,144),ink)
