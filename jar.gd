extends Node3D
const STEP=.12
const R=24
const N=49
const SEASONS=["Autumn","Spring","Summer","Winter"]
const SAVE="user://jars1.json"
var cam=Camera3D.new()
var room=preload("res://room.gd").new()
var world=Node3D.new()
var shader=ShaderMaterial.new()
var meshes=[]
var batches=[]
var cells=[]
var neighbours={}
var jars=[]
var slot=0
var gold=30
var jar
var mode="View"
var angle=0.
var pitch=.39
var time=0.
var tick=0.
var ambient=false
var sound=false
var fish=[]
var effects=[]
var falling=[]
var previous=[]
var status=""
var until=0.
var pressed=false
var point=Vector2.ZERO
var last=0.
var rng=RandomNumberGenerator.new()
var web=OS.has_feature("web")
var callback
var last_eco=0.
var motes=Node3D.new()
var weather=0
var dirty=false
var depth=0.
var drops=Node3D.new()

func _ready():
	var bg=CanvasLayer.new()
	bg.layer=-1
	add_child(bg)
	bg.add_child(room)
	var env=Environment.new()
	env.background_mode=Environment.BG_CANVAS
	env.background_canvas_max_layer=-1
	get_world_3d().environment=env
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=12.8
	add_child(cam)
	add_child(world)
	add_child(drops)
	add_child(motes)
	camera()
	shader.shader=preload("res://tone.gdshader")
	var ball=SphereMesh.new()
	ball.radial_segments=7
	ball.rings=3
	var disk=CylinderMesh.new()
	disk.radial_segments=64
	disk.height=1
	disk.top_radius=.5
	disk.bottom_radius=.5
	meshes=[BoxMesh.new(),ball,disk]
	for i in N*N:
		if pos(i).length()<2.91:
			cells.append(i)
	for i in cells:
		neighbours[i]=[]
		for j in [i-1,i+1,i-N,i+N]:
			if pos(j).length()<2.91 and j>=0 and j<N*N and abs(pos(j).x-pos(i).x)<.2:
				neighbours[i].append(j)
	if FileAccess.file_exists(SAVE):
		var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if data is Dictionary:
			jars=data.jars
			gold=int(data.gold)
			slot=int(data.slot)
	if jars.is_empty():
		for s in 4:
			jars.append(fresh(s))
	open_jar(slot)
	if web:
		callback=JavaScriptBridge.create_callback(command)
		JavaScriptBridge.get_interface("window").garden=callback
	notify("Drag to orbit  ·  Choose a tool to build")
	sync_ui()

func pos(i):
	return Vector3((int(i)%N-R)*STEP,0,(floor(float(i)/N)-R)*STEP)
func index(p):
	return roundi(p.x/STEP)+R+N*(roundi(p.z/STEP)+R)
func fresh(s):
	var layers=[]
	layers.resize(N*N)
	layers.fill("")
	var items=[]
	if s==0:
		for i in cells:
			var p=pos(i)
			var h=roundi(6+5*tanh(-p.z+.24*sin(p.x*2)+.54)+1.8*sin(p.x+1.2)*cos(p.z))
			layers[i]="r".repeat(3)+"s".repeat(2)+"d".repeat(max(0,h))+"w".repeat(max(0,7-h))
		items=[["Tree",index(Vector3(-1.25,0,-.6)),1.],["Cabin",index(Vector3(.87,0,-.85)),1.],["Koi",index(Vector3(0,0,2)),1.],["Koi",index(Vector3(.84,0,1.8)),1.]]
	return {"layers":layers,"items":items,"health":100.,"age":0.,"wet":60.,"unlocked":s<2,"coins":0.}
func open_jar(s):
	slot=s
	jar=jars[s]
	previous.clear()
	clear_drops()
	mode="View"
	angle=0
	pitch=.39
	camera()
	rebuild()
func save():
	var f=FileAccess.open(SAVE,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"gold":gold,"slot":slot,"jars":jars}))
func height(i):
	return jar.layers[i].length()*.082+.18
func camera():
	var target=Vector3(0,2.87,0)
	cam.position=target+Vector3(sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))*20
	cam.look_at(target)
func begin():
	batches=[[],[],[]]
func shape(p,size,c,k=0,rot=Vector3.ZERO):
	var b=Basis.from_euler(rot)*Basis.from_scale(size)
	batches[k].append([Transform3D(b,p),Color(c)])
func finish(parent):
	for k in 3:
		var a=batches[k]
		if a.is_empty():continue
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=meshes[k]
		m.instance_count=a.size()
		for i in a.size():
			m.set_instance_transform(i,a[i][0])
			m.set_instance_color(i,a[i][1])
		var instance=MultiMeshInstance3D.new()
		instance.multimesh=m
		instance.material_override=shader
		parent.add_child(instance)
func pick(a):
	return a[rng.randi_range(0,a.size()-1)]
func randf2():
	return rng.randf_range(-1,1)
func branch(a,b,w,c):
	var t=Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(w,a.distance_to(b)+w*.45,w)),(a+b)/2)
	batches[0].append([t,Color(c)])
func tree(p,s):
	var bark="593029"
	var a=p
	for v in [Vector3(-.13,.63,0),Vector3(.12,1.28,.04),Vector3(.04,1.73,0)]:
		branch(a,p+v*s,.21*s,bark)
		a=p+v*s
	var palette=[["b93322","e44923","ff7925","ffac32","ffcd57"],["b75569","ec8c99","ffb1ab","ffd4bf","fff4e6"],["236249","56913b","94bd3e","b4da47","e4ef88"],["456477","658da1","a9d9ef","e8f9ff","ffffff"]][slot]
	for j in 11:
		var dir=Vector3(sin(j*2.4),0,cos(j*2.4))
		var center=p+(dir*(1.-j*.078)+Vector3.UP*(1.88+j*.111))*s
		var elbow=p+(dir*.48+Vector3.UP*(1.24+j*.1))*s
		branch(p+Vector3.UP*s,elbow,s*.115,bark)
		branch(elbow,center,s*.085,bark)
		if jar.health<=0:continue
		for k in 46:
			var d=Vector3(randf2(),randf2()*.5,randf2())*.58
			if d.length()>.62:continue
			var f=rng.randf_range(.13,.41)*s
			var shade=clampi(roundi(1.7+d.y*5-d.x+randf2()),0,4)
			shape(center+d*s,Vector3(f,f*.74,f),palette[shade],0,Vector3(.1,randf2(),.05))
func cabin(p):
	shape(p+Vector3(0,.51,0),Vector3(1.46,1.02,1.16),"44222a")
	for i in 8:
		shape(p+Vector3(0,.08+i*.132,0),Vector3(1.52,.117,1.19),pick(["854532","a25835","9f5234"]))
	for j in [-1,1]:
		shape(p+Vector3(.68*j,.54,.6),Vector3(.11,1.1,.1),"48232a")
		shape(p+Vector3(.45*j,1.31,0),Vector3(1.23,.16,1.6),"392332",0,Vector3(0,0,-j*.69))
		for i in 6:
			for k in 8:
				shape(p+Vector3(j*(.09+i*.155),1.76-.13*i,k*.204-.71),Vector3(.26,.09,.197),"e1f6ff" if slot==3 else pick(["244055","345569","426779"]),0,Vector3(0,0,-j*.69))
		for k in 2:
			shape(p+Vector3(j*.77,.61,.15-k*.45),Vector3(.05,.35,.26),"ffcb61aa")
	for i in 6:
		shape(p+Vector3(0,1.04+i*.102,.61),Vector3(1.39-i*.23,.11,.06),"ad613b")
	shape(p+Vector3(0,1.36,.66),Vector3(.25,.23,.06),"ffde7daa")
	shape(p+Vector3(-.29,.4,.63),Vector3(.43,.8,.08),"48222a")
	shape(p+Vector3(-.29,.38,.69),Vector3(.33,.72,.05),"703632")
	for x in [.19,.39]:
		for y in [.5,.73]:
			shape(p+Vector3(x,y,.63),Vector3(.17,.198,.08),"ffce59aa")
	for i in 3:
		shape(p+Vector3(-.29,.16-.07*i,.76+i*.14),Vector3(.68,.13,.23),"ab7753")
	shape(p+Vector3(.53,1.6,-.33),Vector3(.26,.94,.3),"713e39")
	shape(p+Vector3(.53,2.06,-.33),Vector3(.34,.13,.37),"482935")
	effects.append(p+Vector3(.53,2.18,-.33))
func glass(radius,y,h,c,inner=0.):
	var m=CylinderMesh.new()
	m.radial_segments=96
	m.height=h
	m.top_radius=radius
	m.bottom_radius=radius if inner==0 else inner
	m.cap_top=false
	m.cap_bottom=false
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color(c)
	var obj=MeshInstance3D.new()
	obj.mesh=m
	obj.material_override=mat
	obj.position.y=y
	world.add_child(obj)
func rebuild():
	for child in world.get_children():child.queue_free()
	fish.clear()
	effects.clear()
	rng.seed=748
	begin()
	shape(Vector3(0,.01,0),Vector3(6.15,.19,6.15),"37212b",2)
	shape(Vector3(0,.105,0),Vector3(6.02,.06,6.02),"dfa25e",2)
	shape(Vector3(0,.15,0),Vector3(5.95,.07,5.95),"583934",2)
	var colors={"d":["794638","8a5037","603634"],"s":["dcaa62","efc77c","eabe72"],"r":["54444a","89787a","655662"],"w":["2a989b","30a0a7","399e9a"]}
	var water=[]
	for i in cells:
		var stack=jar.layers[i]
		var start=0
		while start<stack.length():
			var end=start+1
			while end<stack.length() and stack[end]==stack[start]:end+=1
			var p=pos(i)+Vector3.UP*(.18+.041*(start+end))
			var color=pick(colors[stack[start]])
			if stack[start]=="w":
				water.append(i)
				color=Color(color).lerp(Color("164869"),min(.78,(end-start)*.081))
			shape(p,Vector3(.121,.082*(end-start),.121),color)
			start=end
		var top=pos(i)+Vector3.UP*height(i)
		if stack.ends_with("d") and jar.health>0:
			var green=pick(["688638","a4b643","7d9931","597839"]) if slot!=3 else pick(["e3f7ff","b3d9ed"])
			shape(top,Vector3(.122,.055,.122),green)
			if rng.randf()<.38:
				branch(top,top+Vector3(.05,rng.randf_range(.08,.24),.01),.035,green)
				if rng.randf()<.17:shape(top+Vector3.UP*.18,Vector3.ONE*.084,pick(["fff2be","ffaf2d","ff6541"]))
		if stack.ends_with("w") and rng.randf()<.065:
			shape(top,Vector3(.11,.012,.032),"83e2d9")
		if slot==0 and stack.ends_with("d") and rng.randf()<.035:
			shape(top,Vector3(.24,.18,.24)*rng.randf_range(.6,1.8),pick(["827370","524853","a59b89"]),1)
	var n=0
	for item in jar.items:
		var i=int(item[1])
		var p=pos(i)+Vector3.UP*height(i)
		match item[0]:
			"Tree","Seed":tree(p,item[2])
			"Cabin":cabin(p)
			"Rock":shape(p,Vector3(.57,.58,.52),"92807a",1)
			"Koi":
				if jar.health>0 and i in water:
					var body=Node3D.new()
					body.position=p
					world.add_child(body)
					fish.append([body,n,p])
					n+=1
	finish(world)
	for f in fish:
		begin()
		shape(Vector3.ZERO,Vector3(.53,.15,.2),"fff4db",1)
		shape(Vector3(.12,.04,0),Vector3(.2,.12,.18),"ff5822",1)
		shape(Vector3(-.1,.054,0),Vector3(.14,.09,.15),"ec4723",1)
		for side in [-1,1]:
			shape(Vector3(-.28,0,.06*side),Vector3(.19,.036,.084),"ff9345",0,Vector3(0,side*.52,0))
			shape(Vector3(.04,0,.12*side),Vector3(.1,.026,.11),"ffb971")
			shape(Vector3(.19,.052,.068*side),Vector3.ONE*.036,"241e29")
		finish(f[0])
	glass(3.025,3.02,5.69,"abecff10")
	glass(2.6,6.08,.46,"b8f4ff25",3.025)
	glass(2.6,6.45,.31,"ddffff24")
	for y in [.22,5.85,6.32,6.58,6.65]:
		glass(3.04 if y<6 else 2.68,y,.045,"e2fffbb0")
	begin()
	for side in [-1,1]:
		shape(Vector3(3.026*side,3,0),Vector3(.029,5.66,.035),"c6e3dcaa")
		for x in [2.85,2.94]:
			shape(Vector3(side*x,4.33,sqrt(9.16-x*x)),Vector3(.065 if x<2.9 else .026,1.72,.035),"e2fffbaa")
			shape(Vector3(side*x,3.24,sqrt(9.16-x*x)),Vector3(.04,.19,.03),"e2fffbaa")
	finish(world)
	dirty=false
func notify(msg):
	status=msg
	until=time+4
func sync_ui():
	if web:
		JavaScriptBridge.get_interface("window").hud(JSON.stringify([slot,gold,roundi(jar.health),roundi(jar.wet),mode,status if time<until else "",ambient,jars.map(func(j):return [j.unlocked,j.items.size(),int(j.health)]),weather]))
func command(args):
	var cmd=str(args[0])
	pressed=false
	if cmd.begins_with("jar"):
		var s=int(cmd.right(1))
		if not jars[s].unlocked:
			if gold<20:
				notify("Grow a healthy habitat to earn more coins")
				sync_ui()
				return
			gold-=20
			jars[s].unlocked=true
		open_jar(s)
	elif cmd=="Watch":
		ambient=!ambient
		mode="View"
	elif cmd=="Undo":
		clear_drops()
		if previous.size():
			jar=previous.pop_back()
			jars[slot]=jar
			rebuild()
	elif cmd=="Clear":
		remember()
		clear_drops()
		jar=fresh(1)
		jars[slot]=jar
		rebuild()
		mode="Soil"
	elif cmd=="Mist":
		jar.wet=min(100.,jar.wet+16)
		notify("Misted the soil")
	elif cmd=="Sky":weather=(weather+1)%3
	else:
		mode=cmd
		until=0
	save()
	sync_ui()
func remember():
	previous.append(jar.duplicate(true))
	if previous.size()>12:previous.pop_front()
func clear_drops():
	for d in drops.get_children():d.queue_free()
	falling.clear()
func target_at(screen):
	var origin=cam.project_ray_origin(screen)
	var dir=cam.project_ray_normal(screen)
	var p=origin+dir*((.18-origin.y)/dir.y)
	for k in 145:
		var q=p-dir*(7.2-.05*k)
		var i=index(q)
		if q.length_squared()-q.y*q.y<8.45 and neighbours.has(i) and q.y<=height(i)+.026:return i
	return -1
func _input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pressed=event.pressed
		point=event.position
		if pressed and ambient:
			ambient=false
			pressed=false
			sync_ui()
		elif pressed and mode!="View":
			remember()
			apply_tool()
		elif not pressed:save()
	if event is InputEventMouseMotion and pressed:
		if mode=="View":
			angle-=(event.position.x-point.x)*.012
			pitch=clamp(pitch+(event.position.y-point.y)*.008,.12,1.36)
			camera()
		point=event.position
	if event is InputEventKey and event.pressed and not web:
		var keys=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_SPACE,KEY_M,KEY_Z]
		if event.keycode in keys:command([["View","Sand","Soil","Water","Rock","Seed","Tree","Cabin","Koi","Dig","Watch","Mist","Undo"][keys.find(event.keycode)]])
func apply_tool():
	last=time
	var i=target_at(point)
	if i<0:
		notify("Aim at the ground inside the jar")
		return
	var stack=jar.layers[i]
	if mode in ["Sand","Soil","Water","Gravel","Dig"]:
		var radius=3 if mode=="Dig" else 4
		begin()
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				var j=i+x+z*N
				if not neighbours.has(j) or pos(i).distance_to(pos(j))>STEP*radius+.001:continue
				if mode=="Dig":
					jar.layers[j]=jar.layers[j].left(-1)
					jar.items=jar.items.filter(func(a):return int(a[1])!=j)
					dirty=true
				elif jar.layers[j].length()<36:
					shape(pos(j)+Vector3.UP*randf()*.78,Vector3.ONE*.105,{"Sand":"eaba71","Soil":"8a5239","Water":"50bfc9","Gravel":"80727a"}[mode])
		if mode!="Dig":
			var node=Node3D.new()
			drops.add_child(node)
			node.position.y=5.4
			finish(node)
			falling.append([node,time,i,{"Sand":"s","Soil":"d","Water":"w","Gravel":"r"}[mode],height(i)])
		return
	if jar.items.size()>=40:
		notify("Jar full · Dig to remove an object")
		return
	if mode=="Koi" and not stack.ends_with("www"):
		notify("Koi need at least three layers of water")
		return
	if mode in ["Seed","Tree"] and not stack.ends_with("dd"):
		notify("Plant in at least two layers of soil")
		return
	if mode=="Cabin" and (stack.is_empty() or stack.ends_with("w") or pos(i).length()>1.91):
		notify("Choose dry land nearer the centre")
		return
	if mode in ["Seed","Tree"] and pos(i).length()>1.8:
		notify("Leave room for branches near the glass")
		return
	jar.items.append([mode,i,.15 if mode=="Seed" else 1.])
	if jar.health<=0:jar.health=35.
	dirty=true
func settle():
	var changed=false
	for i in cells:
		var a=jar.layers[i]
		if a.is_empty():continue
		var m=a[-1]
		var lower=i
		for j in neighbours[i]:
			if jar.layers[j].length()<jar.layers[lower].length():lower=j
		if a.length()-jar.layers[lower].length()>(1 if m=="w" else 2 if m=="s" else 3):
			jar.layers[i]=a.left(-1)
			if m!="w" and jar.layers[lower].ends_with("w"):
				jar.layers[lower]=m+jar.layers[lower]
			else:jar.layers[lower]+=m
			changed=true
	return changed
func ecology():
	jar.age+=1
	jar.wet=clampf(jar.wet+(.6 if weather==1 else -.09),0,100)
	var life=0
	var risk=""
	for a in jar.items:
		var stack=jar.layers[int(a[1])]
		if a[0]=="Koi":
			life+=1
			if not stack.ends_with("www"):risk="Koi need deeper water"
		elif a[0] in ["Tree","Seed"]:
			life+=1
			if not stack.ends_with("dd"):risk="Roots need exposed soil"
			elif jar.wet<20:risk="Dry roots · Use Mist"
			elif jar.wet>90:risk="Too wet · Switch to clear skies"
			elif a[2]<1 and jar.health>0:
				a[2]=min(1.,a[2]+.025)
				dirty=true
	if life and jar.health>0:
		jar.health=clampf(jar.health+(1 if risk=="" else -2),0,100)
		if risk!="":notify(risk)
		elif jar.health>=70:
			jar.coins+=min(life,5)
			if jar.coins>=24:
				gold+=1
				jar.coins-=24
		if jar.health==0:
			jar.items=jar.items.filter(func(a):return a[0] not in ["Koi","Seed","Tree"])
			dirty=true
	if jar.health==0:notify("Habitat lost · Replant to start again")
	if int(jar.age)%5==0:save()
func _process(dt):
	time+=dt
	if ambient:
		angle+=dt*.075
		camera()
	if pressed and mode in ["Soil","Sand","Gravel","Water","Dig"] and time-last>.115:apply_tool()
	for d in falling.duplicate():
		d[0].position.y=5.4-34*pow(time-d[1],2)
		if d[0].position.y<=d[4]:
			for j in cells:
				if pos(j).distance_to(pos(d[2]))<.481 and jar.layers[j].length()<36:
					jar.layers[j]+=d[3]
			d[0].queue_free()
			falling.erase(d)
			if falling.is_empty() and not pressed:save()
			dirty=true
	for f in fish:
		var t=time*.66+f[1]*2.7
		var q=f[2]+Vector3(.8*sin(t),0,.35*cos(t))
		var i=index(q)
		if neighbours.has(i) and jar.layers[i].ends_with("w"):
			q.y=height(i)+.044
			f[0].rotation.y=atan2(.35*sin(t),.8*cos(t))+.13*sin(t*12)
			f[0].position=q
	tick+=dt
	if tick>.125:
		tick-=.125
		if not ambient and time-last_eco>=1:
			last_eco=time
			ecology()
		if dirty:
			for step in 6:
				if not settle():break
			rebuild()
			dirty=settle()
		particles()
		room.clock=time
		room.night=.5-.5*cos(time*.033)
		RenderingServer.global_shader_parameter_set("daylight",1.-room.night)
		room.queue_redraw()
		sync_ui()
func particles():
	for child in motes.get_children():child.queue_free()
	begin()
	for chimney in effects:
		for k in 8:
			var t=fmod(k*.125+time*.36,1.)
			shape(chimney+Vector3(.22*sin(t*5+time)+.16,t*1.53,0),Vector3.ONE*(.06+.14*sin(t*PI)),"decbb9",1)
	for f in fish:
		for k in 7:
			var a=k*.897
			var t=fmod(time*.58,1.)
			shape(f[0].position+Vector3(cos(a)*(.26+.26*t),-.034,sin(a)*(.24+.15*t)),Vector3(.075,.018,.025),"94e2dd")
	for k in (18 if weather==0 else 100):
		var a=k*37.72
		var p=Vector3(sin(a),0,cos(a))*(.3+fmod(k*1.492,2.35))
		var rain=weather==1
		var snow=weather==2 or (slot==3 and weather==0)
		p.y=5.82-fmod(k*2.328+time*(5.8 if rain else .48),5.82)
		if p.y<height(index(p)):continue
		if not rain:p.x+=.2*sin(time+a)
		shape(p,Vector3(.025,.22,.025) if rain else Vector3(.071,.049,.045),"abd5e7" if rain else "f3fdffaa" if snow else ["ff9a36","ffc4cd","f9f892","ffffff"][slot],0,Vector3(0,time,a))
	finish(motes)
