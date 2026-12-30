extends Skeleton3D

# All profiles use metres in joint space. One indexed, vertex-coloured skin
# covers the clothing, face and kit so they share one material per pass.
const NAVY := "233345"
const FABRIC := "364c60"
const SEAM := "52677a"
const TEAL := "206168"
const DARK := "172333"
const SKIN := "b87551"
const HAIR := "241e22"
const TRIM := "fc9d45"
const HIP := 0
const SPINE := 1
const HEAD := 2
const LEG := 3
const ARM := 9
const LENGTH := 0.425
var vertex_count := 0
var surface := SurfaceTool.new()
var body := MeshInstance3D.new()
var origins: Array[Vector3] = []
var crouch := 0.0
var crawl := 0.0
var gait := 0.0
var cycle := 0.0
var breath := 0.0
var impact := 0.0
var aim_weight := 0.0
var aim_pitch := 0.0
var kick := 0.0
var airborne := 0.0
var slope := Vector3.UP

func joint(label: String, parent: int, offset: Vector3) -> void:
	var id := get_bone_count()
	add_bone(label)
	if parent >= 0:
		set_bone_parent(id,parent)
	origins.append(offset if parent<0 else origins[parent]+offset)
	set_bone_rest(id,Transform3D(Basis.IDENTITY,offset))
	reset_bone_pose(id)

# A row is (height, half width, half depth, fore/aft offset).
func profile(bone: int, tint: String, rows: Array, center := Vector3.ZERO, n := 12, axis := Basis.IDENTITY) -> void:
	var color := Color(tint)
	var start := vertex_count
	vertex_count += rows.size()*n
	for j in rows.size():
		var row: Vector4 = rows[j]
		var diff: Vector4 = rows[mini(j+1,rows.size()-1)]-rows[maxi(j-1,0)]
		for i in n:
			var a := TAU*i/n
			var x := sin(a)
			var z := cos(a)
			var tangent := Vector3(row.y*z,0,-row.z*x)
			var along := Vector3(diff.y*x,diff.x,diff.z*z+diff.w)
			surface.set_normal(axis*tangent.cross(along).normalized())
			surface.set_color(color)
			surface.set_bones(PackedInt32Array([bone,0,0,0]))
			surface.set_weights(PackedFloat32Array([1,0,0,0]))
			surface.add_vertex(origins[bone]+center+axis*Vector3(row.y*x,row.x,row.z*z+row.w))
			if j>0:
				var u := start+(j-1)*n+i
				var v := start+(j-1)*n+(i+1)%n
				for k in [u,u+n,v,v,u+n,v+n]:
					surface.add_index(k)
	# End caps share the seam vertices.
	var end := start+(rows.size()-1)*n
	for i in range(1,n-1):
		for k in [start,start+i,start+i+1,end,end+i+1,end+i]:
			surface.add_index(k)

func oval(id: int, color: String, at: Vector3, size: Vector3, n := 8, tilt := 0.0) -> void:
	var rings := []
	for a in [-1.46,-0.76,0.0,0.76,1.46]:
		rings.append(Vector4(size.y*sin(a),size.x*cos(a),size.z*cos(a),0))
	profile(id,color,rings,at,n,Basis(Vector3.RIGHT,tilt))

func _ready() -> void:
	joint("Pelvis",-1,Vector3.UP*0.93)
	joint("Chest",HIP,Vector3.UP*0.04)
	joint("Neck",SPINE,Vector3(0,0.56,-0.015))
	for s in [-1,1]:
		joint("Thigh"+str(s),HIP,Vector3(0.092*s,0,0))
		joint("Shin"+str(s),get_bone_count()-1,Vector3.DOWN*LENGTH)
		joint("Boot"+str(s),get_bone_count()-1,Vector3.DOWN*LENGTH)
	for s in [-1,1]:
		joint("Shoulder"+str(s),SPINE,Vector3(0.208*s,0.46,0))
		joint("Elbow"+str(s),get_bone_count()-1,Vector3.DOWN*0.305)
		joint("Hand"+str(s),get_bone_count()-1,Vector3.DOWN*0.256)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	outfit()
	portrait()
	for i in 2:
		limbs(i,2*i-1)
	pistol()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 0.69
	surface.set_material(cloth)
	body.mesh = surface.commit()
	surface.clear()
	add_child(body)
	body.skeleton = NodePath("..")
	body.skin = create_skin_from_rest_transforms()
	body.custom_aabb = AABB(Vector3(-0.85,-0.2,-1.5),Vector3(1.7,2.4,3.0))

func outfit() -> void:
	oval(HIP,FABRIC,Vector3(0,0.01,0.01),Vector3(0.184,0.14,0.145),14)
	profile(SPINE,TEAL,[
		Vector4(-0.05,0.157,0.122,0),Vector4(0.13,0.146,0.107,0),
		Vector4(0.33,0.201,0.134,-0.01),Vector4(0.45,0.234,0.112,0),
		Vector4(0.5,0.194,0.092,0),Vector4(0.54,0.081,0.074,0)],Vector3.ZERO,18)
	profile(SPINE,NAVY,[Vector4(0.085,0.165,0.134,0),Vector4(0.21,0.18,0.15,0),
		Vector4(0.35,0.207,0.153,-0.01),Vector4(0.43,0.175,0.13,0)],Vector3.ZERO,16)
	oval(SPINE,DARK,Vector3(0,0.52,0),Vector3(0.111,0.064,0.089),14)
	oval(SPINE,SKIN,Vector3(0,0.556,-0.014),Vector3(0.066,0.098,0.066))
	profile(HIP,DARK,[Vector4(0.048,0.18,0.148,0),Vector4(0.105,0.176,0.141,0)])
	# Contoured hydration pack with inset webbing and rescue tabs.
	profile(SPINE,DARK,[Vector4(0.12,0.095,0.052,0.158),Vector4(0.16,0.136,0.091,0.159),
		Vector4(0.41,0.142,0.082,0.143),Vector4(0.48,0.086,0.046,0.124)])
	oval(SPINE,FABRIC,Vector3(0,0.285,0.219),Vector3(0.108,0.153,0.041))
	for j in 4:
		oval(SPINE,NAVY,Vector3(0,0.216+j*0.036,0.254),Vector3(0.098,0.012,0.009),8)
	oval(SPINE,TRIM,Vector3(0,0.383,0.243),Vector3(0.056,0.014,0.011))
	for s in [-1,1]:
		oval(SPINE,NAVY,Vector3(s*0.123,0.445,0),Vector3(0.042,0.086,0.145))
		oval(SPINE,SEAM,Vector3(s*0.119,0.41,0.14),Vector3(0.014,0.08,0.019),8,-0.53)
		oval(HIP,NAVY,Vector3(s*0.162,0.057,0.055),Vector3(0.055,0.079,0.078))
		oval(SPINE,FABRIC,Vector3(s*0.082,0.236,-0.141),Vector3(0.07,0.1,0.046))

func portrait() -> void:
	profile(HEAD,SKIN,[Vector4(0.017,0.034,0.049,-0.065),Vector4(0.048,0.067,0.081,-0.031),
		Vector4(0.108,0.089,0.098,-0.013),Vector4(0.151,0.085,0.099,-0.008),
		Vector4(0.206,0.086,0.093,0),Vector4(0.242,0.06,0.068,0)],Vector3.ZERO,18)
	oval(HEAD,HAIR,Vector3(0,0.164,0.048),Vector3(0.094,0.113,0.077),14)
	oval(HEAD,HAIR,Vector3(0,0.222,-0.004),Vector3(0.1,0.069,0.116),16)
	oval(HEAD,"955439",Vector3(0,0.108,-0.11),Vector3(0.016,0.032,0.021),8,0.36)
	oval(HEAD,"572f29",Vector3(0,0.067,-0.113),Vector3(0.026,0.004,0.004))
	for s in [-1,1]:
		oval(HEAD,SKIN,Vector3(s*0.086,0.113,0),Vector3(0.015,0.031,0.017))
		oval(HEAD,HAIR,Vector3(s*0.037,0.158,-0.098),Vector3(0.031,0.007,0.011))
		oval(HEAD,"ebd2b8",Vector3(s*0.036,0.135,-0.1),Vector3(0.019,0.006,0.008))
		oval(HEAD,HAIR,Vector3(s*0.036,0.135,-0.108),Vector3(0.006,0.006,0.003))
		oval(HEAD,DARK,Vector3(s*0.092,0.122,0.017),Vector3(0.021,0.045,0.035))
		oval(HEAD,TRIM,Vector3(s*0.112,0.123,0.016),Vector3(0.004,0.021,0.014))

func limbs(i: int, s: int) -> void:
	var leg := LEG+i*3
	var arm := ARM+i*3
	profile(leg,FABRIC,[Vector4(-0.44,0.069,0.074,0),Vector4(-0.34,0.079,0.084,0),
		Vector4(-0.19,0.096,0.111,-0.01),Vector4(-0.05,0.099,0.118,0),Vector4(0.042,0.08,0.09,0)])
	oval(leg,NAVY,Vector3(0.082*s,-0.22,0),Vector3(0.036,0.099,0.085))
	oval(leg,SEAM,Vector3(0.096*s,-0.165,0),Vector3(0.024,0.026,0.084))
	profile(leg+1,FABRIC,[Vector4(-0.39,0.059,0.064,0),Vector4(-0.32,0.065,0.067,0),
		Vector4(-0.157,0.079,0.088,0.018),Vector4(0,0.072,0.075,0)])
	oval(leg+1,NAVY,Vector3.ZERO,Vector3(0.077,0.085,0.081))
	oval(leg+1,DARK,Vector3(0,0,-0.064),Vector3(0.062,0.077,0.036))
	oval(leg+1,DARK,Vector3(0,-0.377,0),Vector3(0.068,0.114,0.074))
	profile(leg+2,DARK,[Vector4(-0.089,0.069,0.144,-0.065),Vector4(-0.058,0.073,0.145,-0.065),
		Vector4(-0.016,0.068,0.138,-0.063),Vector4(0.033,0.063,0.075,0),Vector4(0.063,0.059,0.064,0)])
	profile(arm,TEAL,[Vector4(-0.31,0.051,0.058,0),Vector4(-0.18,0.068,0.078,0),
		Vector4(-0.055,0.081,0.093,0),Vector4(0.029,0.073,0.078,0),Vector4(0.063,0.045,0.05,0)])
	profile(arm,TRIM,[Vector4(-0.145,0.077,0.087,0),Vector4(-0.119,0.078,0.089,0)])
	oval(arm+1,TEAL,Vector3.ZERO,Vector3(0.057,0.065,0.06))
	profile(arm+1,SKIN,[Vector4(-0.26,0.034,0.036,0),Vector4(-0.088,0.051,0.06,0),Vector4(0,0.048,0.052,0)])
	profile(arm+1,NAVY,[Vector4(-0.068,0.058,0.065,0),Vector4(-0.01,0.059,0.062,0)])
	oval(arm+1,DARK,Vector3(0,-0.223,0),Vector3(0.046,0.031,0.048))
	oval(arm+2,DARK,Vector3(0,-0.058,0),Vector3(0.041,0.086,0.05))
	oval(arm+2,NAVY,Vector3(-0.023*s,-0.057,-0.038),Vector3(0.024,0.046,0.023))

func bend(id: int, x: float, y := 0.0, z := 0.0) -> void:
	set_bone_pose_rotation(id,Quaternion.from_euler(Vector3(x,y,z)))

func animate(dt: float, speed: float, stance: int, lean: float, grounded: bool, reach: float, ground := Vector3.UP, reverse := false) -> void:
	slope = slope.lerp(ground,minf(1.0,dt*18))
	var run := smoothstep(2.5,5.8,speed)
	var low := stance == 2
	crouch = move_toward(crouch,float(stance==1),dt*6.5)
	crawl = move_toward(crawl,float(low),dt*5)
	airborne = move_toward(airborne,float(not grounded and reach==0.0),dt*9)
	impact = move_toward(impact,0.0,dt*3.8)
	breath += dt*2.25
	gait = move_toward(gait,clampf(speed/1.1,0,1) if grounded else 0.0,dt*9)
	# Distance drives the gait so pushing against cover doesn't run in place.
	var step_length := lerpf(1.66,2.65,run)-0.48*crouch-0.72*crawl
	cycle = fposmod(cycle+(-TAU if reverse else TAU)*speed*dt/step_length,TAU)
	var swing := sin(cycle)*gait
	var bounce := cos(2*cycle)*gait
	var hip := 0.928-0.465*crouch-0.115*impact-0.09*reach
	hip += (0.018+run*0.026)*(bounce-gait)
	hip -= 0.15*(absf(slope.x)+absf(slope.z))
	hip = lerpf(hip,0.15,crawl)
	set_bone_pose_position(HIP,Vector3(0.025*swing,hip,0.09*crouch))
	bend(HIP,0,-0.105*swing)
	var pitch := -0.045-0.19*run-0.875*crouch-0.55*reach-0.24*impact+0.009*sin(breath)
	pitch = lerpf(pitch,-1.51,crawl)
	bend(SPINE,pitch,0.22*swing,-lean*0.83*(1.0-crawl))
	bend(HEAD,-pitch*0.83,-0.12*swing,lean*0.26)
	for i in 2:
		var side := 2*i-1
		var leg := LEG+3*i
		var wave := swing*side
		var lift := maxf(0.0,cos(cycle)*side)*gait
		# Solve the hip and knee angles for the ankle target in the stride plane.
		var forward := wave*(0.262+0.13*run-0.074*crouch)+0.09*crouch
		# Project each foot onto the contact plane in the facing frame.
		var elevation := (slope.z*(forward-0.09*crouch)-slope.x*side*0.092)/maxf(0.7,slope.y)
		var down := hip-0.089-elevation-lift*(0.15+0.19*run-0.06*crouch)
		down -= (airborne*0.17+reach*0.25)*(1.0+0.65*side)
		var half_angle := acos(clampf(Vector2(down,forward).length()/(2.0*LENGTH),0.0,1.0))
		var thigh := atan2(forward,maxf(0.05,down))+half_angle
		var knee := -2.0*half_angle
		bend(leg,lerpf(thigh,-1.49+wave*0.07,crawl),0,side*(0.045+0.28*crawl))
		bend(leg+1,lerpf(knee,-0.16-lift*0.34,crawl))
		bend(leg+2,lerpf(atan2(slope.z,slope.y)-thigh-knee-0.39*lift,-0.9,crawl),0,-atan2(slope.x,slope.y))
	hold_pistol(run,reach,swing)
	kick = maxf(0.0,kick-dt*9.0)

# The sidearm shares the character surface. Model it in forward-facing space
# relative to the right wrist and transform into the hand's bind frame once.
const RIGHT_HAND := ARM+5
const LEFT_HAND := ARM+2
const PALM := Vector3(-0.025,0,-0.078)
const SUPPORT := Vector3(-0.056,-0.023,-0.022)

func detail(at: Vector3, size: Vector3, tint: String, tilt := 0.0) -> void:
	var bind := Basis(Vector3.RIGHT,-PI/2)
	var axes := bind*Basis(Vector3.RIGHT,tilt)
	var center := origins[RIGHT_HAND]+bind*(PALM+at)
	for i in 3:
		for sign_value in [-1,1]:
			var normal: Vector3 = axes[i]*sign_value
			var u := axes[(i+1)%3]*size[(i+1)%3]*0.5
			var v: Vector3 = axes[(i+2)%3]*size[(i+2)%3]*0.5*sign_value
			for corner in [-u-v,-u+v,u+v,u-v]:
				surface.set_normal(normal)
				surface.set_color(Color(tint))
				surface.set_bones(PackedInt32Array([RIGHT_HAND,0,0,0]))
				surface.set_weights(PackedFloat32Array([1,0,0,0]))
				surface.add_vertex(center+normal*size[i]*0.5+corner)
			for k in [0,1,2,0,2,3]:
				surface.add_index(vertex_count+k)
			vertex_count += 4

func pistol() -> void:
	detail(Vector3(0,0.082,-0.059),Vector3(0.047,0.046,0.239),"182431")
	detail(Vector3(0,0.105,-0.06),Vector3(0.038,0.007,0.228),"495c68")
	detail(Vector3(0,0.047,-0.051),Vector3(0.044,0.029,0.191),"293748")
	detail(Vector3(0,-0.007,0.004),Vector3(0.044,0.133,0.052),"101922",0.22)
	detail(Vector3(0,-0.075,0.019),Vector3(0.051,0.015,0.066),"26384a")
	detail(Vector3(0,0.017,-0.068),Vector3(0.013,0.045,0.009),DARK)
	detail(Vector3(0,-0.004,-0.045),Vector3(0.014,0.009,0.052),DARK)
	detail(Vector3(0,0.112,-0.16),Vector3(0.009,0.01,0.014),TRIM)
	detail(Vector3(0,0.112,0.041),Vector3(0.04,0.01,0.013),DARK)
	for s in [-1,1]:
		for k in 5:
			detail(Vector3(0.024*s,0.08,0.044-k*0.009),Vector3(0.003,0.029,0.004),"475768")
	profile(RIGHT_HAND,"0c141e",[Vector4(-0.263,0.015,0.015,0),Vector4(-0.252,0.015,0.015,0)],Vector3(-0.025,0,-0.082))
	# Fingers of the support glove wrap across the front of the grip.
	for j in 3:
		oval(LEFT_HAND,FABRIC,Vector3(0.035,-0.099,-0.021+j*0.018),Vector3(0.042,0.014,0.01))
	oval(RIGHT_HAND,NAVY,Vector3(0.002,-0.112,-0.032),Vector3(0.012,0.051,0.013))

# Both wrists follow one target. Solve elbows analytically with outward
# bend directions so neither hand slides along the grip during a stride.
func hold_pistol(run: float, reach: float, swing: float) -> void:
	var chest := get_bone_global_pose(SPINE).basis
	var elevation := lerpf(-0.21*run-0.32*reach,aim_pitch,aim_weight)
	var orientation := Basis.from_euler(Vector3(elevation+kick*0.19,0.024*swing*(1-aim_weight),0))
	var grip := Vector3(0.135,0.016-0.073*run-0.06*reach+0.048*crawl,-0.421+0.065*run+0.08*reach)
	grip.x += 0.013*swing
	grip = grip.lerp(Vector3(0.11,0.01+0.065*crawl,-0.40).rotated(Vector3.RIGHT,aim_pitch*0.58),aim_weight)
	grip += Vector3(0,0.019,0.048)*kick

	for i in 2:
		var arm := ARM+3*i
		var side := 2*i-1
		var wrist := grip if i==1 else grip+orientation*SUPPORT
		var aim := wrist-chest.x*0.208*side
		var distance := aim.length()
		var axis := aim/distance
		var pole := Vector3(side*(0.7+2.0*crawl),-1,0).slide(axis).normalized()
		var along := (0.305*0.305-0.256*0.256+distance*distance)/(2*distance)
		var elbow := axis*along+pole*sqrt(maxf(0,0.305*0.305-along*along))
		var upper := Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
		var fore := Basis(Quaternion(Vector3.DOWN,(aim-elbow).normalized()))
		set_bone_pose_rotation(arm,(chest.transposed()*upper).get_rotation_quaternion())
		set_bone_pose_rotation(arm+1,(upper.transposed()*fore).get_rotation_quaternion())
		set_bone_pose_rotation(arm+2,(fore.transposed()*orientation*Basis(Vector3.RIGHT,PI/2)).get_rotation_quaternion())
