extends RefCounted
## Routes are computed from actual occupied water voxels; land paths use supported adjacent columns.
const Sim=preload("res://granular.gd")
const Eco=preload("res://ecology.gd")
const Genome=preload("res://genetics.gd")
static func water_at(sim,p:int)->int:
	if p<0 or p>=Sim.PLANE or not sim.bounds[p]:return -1
	var t=sim.tops[p]
	while t>0 and sim.grid[p+(t-1)*Sim.PLANE]==Sim.ICE:t-=1
	if t<3:return -1
	for h in range(t-1,-1,-1):
		if sim.grid[p+h*Sim.PLANE]!=Sim.WATER:break
		if h>0 and h<t-1 and sim.grid[p+(h-1)*Sim.PLANE]==Sim.WATER:
			return p+h*Sim.PLANE
	return -1
static func wet(sim,i:int)->bool:
	return sim.valid(i) and sim.grid[i]==Sim.WATER
static func neighbours(sim,i:int,aquatic:bool)->Array:
	var out=[]
	if aquatic:
		if not wet(sim,i):return out
		for n in sim.horizontal(i)+[i-Sim.PLANE,i+Sim.PLANE]:
			if wet(sim,n):out.append(n)
	else:
		if not sim.valid(i) or sim.surface(i) in [0,Sim.WATER]:return out
		for n in sim.horizontal(i):
			if sim.surface(n) not in [0,Sim.WATER] and absi(sim.tops[i]-sim.tops[n])<=3:out.append(n)
	return out
static func route(sim,start:int,aquatic:bool,seed:int,forward:Vector3=Vector3.ZERO,food:int=-1)->Array:
	if start<0:return []
	var rng=RandomNumberGenerator.new()
	rng.seed=seed
	var q=[start]
	var parent={start:-1}
	var depth={start:0}
	var best=start
	var score=-1000.
	while not q.is_empty() and parent.size()<150:
		var cell:int=q.pop_front()
		if depth[cell]>=9:continue
		var ns=neighbours(sim,cell,aquatic)
		for n in ns:
			if parent.has(n):continue
			parent[n]=cell
			depth[n]=depth[cell]+1
			q.append(n)
			var direction=(location(sim,n,aquatic)-location(sim,start,aquatic)).normalized()
			var rank=float(depth[n])*1.1+direction.dot(forward)*2.+rng.randf_range(-1.3,1.3)
			if aquatic:
				var h=int(n/Sim.PLANE)
				var p=n%Sim.PLANE
				if h==sim.tops[p]-1:rank-=1.5
				if not wet(sim,n-Sim.PLANE):rank-=.9
			if food>=0:
				var goal=location(sim,food,aquatic)
				rank-=location(sim,n,aquatic).distance_to(goal)*4.
			if rank>score:score=rank;best=n
	var path=[]
	var k=best
	while k!=start and k>=0:
		path.push_front(k)
		k=parent[k]
	return path
static func location(sim,i:int,aquatic:bool)->Vector3:
	var p=i%Sim.PLANE
	var y=(int(i/Sim.PLANE)+.5) if aquatic else float(sim.tops[p])
	return Vector3((p%Sim.N-24)*.12,.18+y*.082,(int(p/Sim.N)-24)*.12)
static func within_same_pond(sim,a:int,b:int,limit:int=10000)->bool:
	if not wet(sim,a) or not wet(sim,b):return false
	var q=[a]
	var found={a:true}
	while not q.is_empty() and found.size()<=limit:
		var i:int=q.pop_back()
		if i==b:return true
		for n in neighbours(sim,i,true):
			if not found.has(n):found[n]=true;q.append(n)
	return false
static func breed(j:Dictionary,sim)->Array:
	# At most one offspring per mature pair per species per real day.
	var babies=[]
	if j.health<85. or j.env.oxygen<65. or j.env.quality<70.:return babies
	var eligible={}
	for a in j.items:
		if a[0] not in Eco.FISH:continue
		var d:Dictionary=a[3]
		if d.health<94. or d.hunger<65. or d.age<86400. or d.get("breed_cooldown",0.)>j.age:continue
		if not eligible.has(a[0]):eligible[a[0]]=[]
		eligible[a[0]].append(a)
	for name_id in eligible:
		var parents:Array=eligible[name_id]
		var chosen=parents.filter(func(a):return a[3].get("breeding",false))
		if j.items.any(func(a):return a[0]==name_id and a[3].get("breeding",false)):parents=chosen
		if parents.size()<2 or j.items.size()+babies.size()>=72:continue
		var a=parents[0]
		var b=parents[1]
		var from=water_at(sim,int(a[1]))
		var to=water_at(sim,int(b[1]))
		if from<0 or to<0 or not within_same_pond(sim,from,to):continue
		# Require spare water volume and a free deep cell in the same connected pond.
		var fish_count=j.items.filter(func(k):return k[0] in Eco.FISH and k[3].health>0).size()
		if sim.count[4]<maxi(200,(fish_count+1)*100):continue
		for p in Eco.nearby(int(a[1]),4):
			var target=water_at(sim,p)
			if target<0 or j.items.any(func(k):return int(k[1])==p) or not within_same_pond(sim,from,target,1500):continue
			a[3].breed_cooldown=j.age+86400.
			b[3].breed_cooldown=j.age+86400.
			a[3].offspring+=1
			b[3].offspring+=1
			babies.append([name_id,p,1.,{"health":100.,"roots":[],"issue":"","age":0.,"hunger":85.,"offspring":0.,"breed_cooldown":j.age+86400.,"juvenile":true,"gene":Genome.cross(Genome.get_gene(a),Genome.get_gene(b),hash([int(j.age),a[1],b[1],name_id,a[3].offspring]))}])
			break
	return babies
