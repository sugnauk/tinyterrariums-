extends RefCounted
## Environment presets and physical phase changes. Temperature/humidity are game-scale values.
const Sim=preload("res://granular.gd")
const NAMES=["Autumn","Spring","Summer","Winter","Tropical","Desert"]
const TEMP=[18.,20.,26.,-3.,28.,32.]
const HUMID=[62.,68.,59.,65.,87.,28.]
const WEATHER=[0,1,0,2,1,0]
static func ensure(j:Dictionary):
	var profile=clampi(int(j.get("season",0)),0,5)
	if not j.has("climate"):
		j.climate={"profile":profile,"target":TEMP[profile],"humidity":HUMID[profile],"cycle":86400,"weather":int(j.get("weather",WEATHER[profile])),"automatic":profile==3,"cover":0.,"clock":0.}
static func set_profile(j:Dictionary,p:int):
	ensure(j)
	p=clampi(p,0,5)
	j.season=p
	j.climate.profile=p
	j.climate.target=TEMP[p]
	j.climate.humidity=HUMID[p]
	j.climate.automatic=true
	j.climate.weather=WEATHER[p]
	j.weather=WEATHER[p]
static func weather(j:Dictionary)->int:
	ensure(j)
	if not j.climate.automatic:return int(j.climate.weather)
	var day=int(float(j.age)/1800.)
	var profile=int(j.climate.profile)
	if profile==3:return 2 if day%4!=3 else 0
	if profile==4:return 1 if day%3!=2 else 0
	return 1 if profile in [0,1] and day%4==3 else 0
static func physical(sim,j:Dictionary,seconds:float)->int:
	ensure(j)
	var c:Dictionary=j.climate
	var temp=float(j.env.temperature)
	var changed=0
	# Sweep a deterministic rotating part of the physical lattice, bounded per tick.
	var width=mini(Sim.PLANE,maxi(30,int(seconds*90)))
	var cursor=int(c.clock)%Sim.PLANE
	var sky=weather(j)
	for offset in width:
		var p=(cursor+offset*37)%Sim.PLANE
		if not sim.bounds[p]:continue
		var h=sim.tops[p]
		var m=sim.surface(p)
		if h>0 and m==Sim.WATER and temp<=0.:
			sim.put(p+(h-1)*Sim.PLANE,Sim.ICE);changed+=1
		elif h>0 and m in [Sim.SNOW,Sim.ICE] and temp>1.:
			sim.put(p+(h-1)*Sim.PLANE,Sim.WATER);changed+=1
		# Weather is an explicit external material source, with accumulation capped per column.
		elif sky==2 and temp<1. and h>0 and h<Sim.H-2 and m not in [Sim.WATER,Sim.ICE]:
			var frozen=0
			for k in range(h-1,maxi(-1,h-4),-1):
				if sim.grid[p+k*Sim.PLANE]==Sim.SNOW:frozen+=1
				else:break
			if frozen<2 and (cursor+offset)%19==0 and sim.add(p,h,Sim.SNOW):changed+=1
		elif sky==1 and temp>0. and h>0 and h<Sim.H-3 and (cursor+offset)%53==0:
			if sim.add(p,h,Sim.WATER):changed+=1
	c.clock=(cursor+width)%Sim.PLANE
	c.cover=clampf(float(sim.count[Sim.SNOW]+sim.count[Sim.ICE])/maxi(1,sim.units())*5.,0.,1.)
	return changed
static func offline(j:Dictionary,seconds:float):
	# Coarse phase change on stored columns; fluid dynamics resume when opened.
	ensure(j)
	var temp=float(j.env.temperature)
	var cover=0
	var units=0
	var limit=1 if seconds<900 else 2
	for p in j.layers.size():
		var s:String=j.layers[p]
		if s.is_empty():continue
		units+=s.length()
		if s.ends_with("w") and temp<=0.:s=s.left(-1)+"i"
		elif temp>1.:
			for k in limit:
				if s.ends_with("n") or s.ends_with("i"):s=s.left(-1)+"w"
				else:break
		elif temp<1. and weather(j)==2 and not s.ends_with("w") and not s.ends_with("i") and not s.ends_with("nn") and s.length()<Sim.H-2 and (p+int(j.age))%9==0:s+="n"
		cover+=s.count("n")+s.count("i")
		j.layers[p]=s
	j.climate.cover=clampf(float(cover)/maxi(1,units)*5.,0.,1.)
static func night(j:Dictionary,clock:float)->float:
	ensure(j)
	var cycle=float(j.climate.cycle)
	var phase=fmod(clock,cycle)/cycle if cycle<86400. else fmod(Time.get_unix_time_from_system()+float(Time.get_time_zone_from_system().bias)*60.,86400.)/86400.
	return clampf((cos(phase*TAU)+.18)*.85,0.,1.)
