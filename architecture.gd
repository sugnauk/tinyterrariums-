extends RefCounted
const Catalog=preload("res://catalogue.gd")
const Sim=preload("res://granular.gd")
const BUILDINGS=["Cabin","Cottage","Lodge","Tower","Tea house","Porch hut","Mushroom","Windmill","Bridge","Dock","Lantern","Campfire"]+Catalog.STRUCTURES
const SMALL=["Lantern","Campfire","Bench","Barrel","Fence","Log","Signpost","Stone arch"]
const WATER=["Bridge","Dock","Waterwheel"]
static func size(n:String)->Vector2i:
	if n in SMALL:return Vector2i(2,2)
	if n in WATER:return Vector2i(7,2)
	if n in ["Tower","Windmill","Mushroom"]:return Vector2i(4,4)
	return Vector2i(6,5)
static func support(sim,p:int,n:String,turn:int)->Dictionary:
	var half=size(n)
	var dry=0
	var wet=0
	var count=0
	var low=99
	var high=0
	var left=0
	var right=0
	var corners=[]
	var reason=""
	var x=p%Sim.N
	var z=int(p/Sim.N)
	for dz in range(-half.y,half.y+1,2):
		for dx in range(-half.x,half.x+1,2):
			var d=Vector2i(dx,dz)
			if turn%2:d=Vector2i(-dz,dx)
			var xx=x+d.x
			var zz=z+d.y
			if xx<0 or zz<0 or xx>=Sim.N or zz>=Sim.N or not sim.bounds[xx+zz*Sim.N]:
				reason="Footprint outside jar"
				continue
			var col=xx+zz*Sim.N
			var m=sim.surface(col)
			count+=1
			if m==Sim.WATER:wet+=1
			elif m!=0:
				dry+=1
				low=mini(low,sim.tops[col])
				high=maxi(high,sim.tops[col])
				if dx<-half.x+3:left+=1
				if dx>half.x-3:right+=1
			if absi(dx)>=half.x-1 and absi(dz)>=half.y-1:
				corners.append([col,sim.tops[col]])
	if reason.is_empty():
		if n=="Bridge":
			if wet<2 or left<2 or right<2:reason="Bridge needs two dry banks and water between"
		elif n in ["Dock","Waterwheel"]:
			if wet<2 or (left<2 and right<2):reason="Dock needs a shore and water"
		elif count==0 or float(dry)/maxi(1,count)<.83:reason="Requires a broad dry foundation"
		if reason.is_empty() and high-low>3:reason="Level the foundation first"
	if high==0:high=sim.tops[p]
	return {"ok":reason.is_empty(),"reason":reason,"height":high,"low":mini(high,low),"corners":corners,"wet":wet}
static func ensure(a:Array,sim):
	if a.size()<4:a.append({})
	var d:Dictionary=a[3]
	if not d.has("structure"):
		var p=support(sim,int(a[1]),a[0],0)
		d.structure={"turn":0,"health":100.,"base":p.height,"reason":"","collapsed":false}
static func tick(a:Array,sim,dt:float)->bool:
	ensure(a,sim)
	var state:Dictionary=a[3].structure
	var plan=support(sim,int(a[1]),a[0],int(state.turn))
	var hp=float(state.health)
	var height=int(state.base)
	if not state.collapsed:
		state.base=plan.height
		state.reason=plan.reason
		state.health=clampf(hp+dt*(.8 if plan.ok else -1.2),0.,100.)
		if state.health<=0.:state.collapsed=true
	return height!=state.base or int(hp/10.)!=int(state.health/10.)
