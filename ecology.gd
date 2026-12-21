extends RefCounted
## Deterministic, deliberately simplified terrarium ecology. All rates are real seconds.
const N=49
const Genome=preload("res://genetics.gd")
const ROOT_MEDIA=["d","m","o","s","a"]
# [germination seconds, total maturity seconds, ideal moisture %, ideal temperature C]
const SPECIES={
	"Moss":[60,1200,72,19],"Grass":[120,1800,55,21],"Daisy":[300,3600,58,21],
	"Tulip":[300,3600,59,18],"Lavender":[300,5400,40,22],"Sunflower":[300,7200,55,25],
	"Fern":[600,10800,72,21],"Toadstool":[900,7200,78,18],"Cactus":[1200,21600,25,28],
	"Lily":[600,7200,85,22],"Aloe":[900,14400,30,25],"Cosmos":[300,3600,55,22],
	"Reeds":[600,10800,82,21],"Maple":[7200,172800,63,18],"Cherry":[10800,259200,57,19],
	"Oak":[3600,172800,59,19],"Pine":[3600,86400,43,15],"Ginkgo":[7200,172800,53,20],
	"Jacaranda":[3600,129600,60,26],
	"Birch":[3600,172800,62,16],"Willow":[3600,172800,82,20],"Spruce":[3600,86400,55,13],"Cypress":[3600,172800,45,23],
	"Cedar":[7200,172800,49,17],"Wisteria":[3600,129600,63,20],"Dogwood":[7200,172800,59,18],"Palm":[3600,129600,67,28],
	"Baobab":[7200,259200,32,29],"Bonsai":[21600,604800,56,19],
	"Succulent":[600,14400,30,25],"Bluebell":[300,3600,60,18],"Poppy":[300,3600,46,20],"Iris":[600,7200,60,21],
	"Orchid":[1800,21600,74,24],"Lotus":[900,10800,86,24],"Bamboo":[1800,43200,67,25],"Clover":[120,1800,57,20],
	"Strawberry":[600,10800,60,21],"Bracken":[600,10800,70,19],"Heather":[600,21600,48,16],"Daffodil":[600,7200,58,17],
	"Snowdrop":[600,7200,65,9],"Water hyacinth":[600,10800,86,25],"Fescue":[120,2400,46,18],"Button mushroom":[900,7200,79,18]
}
const FISH=["Koi","Goldfish","Tetra","Guppy","Betta","Loach","Shubunkin","Neon tetra","Minnow","Shrimp"]
const INSECTS=["Bee","Butterfly","Ladybird","Dragonfly","Firefly"]
const LAND=["Rabbit","Fox","Frog","Snail","Turtle","Gecko","Crab","Beetle","Hedgehog"]
const CLIMATES=[20.,20.,26.,9.,28.,32.]
static func duration(n:String)->float:return float(SPECIES.get(n,[0,3600])[1])
static func germination(n:String)->float:return float(SPECIES[n][0])/duration(n)
static func ensure(j:Dictionary):
	if not j.has("env"):
		j.env={"temperature":20.,"humidity":62.,"light":70.,"fertility":80.,"oxygen":100.,"quality":100.,"waste":0.,"drainage":0.,"issues":[],"night":false}
	for a in j.items:
		if living(a[0]):
			if a.size()<4:a.append({"health":clampf(float(j.get("health",100.)),0.,100.),"roots":[],"issue":"","age":float(a[2])*duration(a[0]) if SPECIES.has(a[0]) else 0.,"hunger":80.,"offspring":0.})
			var d=a[3]
			if not d.has("gene"):d.gene=Genome.base()
			for key in {"health":100.,"roots":[],"issue":"","age":0.,"hunger":80.,"offspring":0.}:
				if not d.has(key):d[key]={"health":100.,"roots":[],"issue":"","age":0.,"hunger":80.,"offspring":0.}[key]
static func living(n:String)->bool:return SPECIES.has(n) or n in FISH or n in INSECTS or n in LAND
static func root_ok(n:String,stack:String)->bool:
	while stack.ends_with("n"):stack=stack.left(-1)
	if n in ["Lily","Lotus","Water hyacinth"]:return stack.ends_with("w") or stack.ends_with("wi")
	if n in ["Aloe","Cactus","Lavender","Succulent","Baobab"]:return not stack.is_empty() and stack[-1] in ["s","a","d","o"]
	if n=="Reeds":return not stack.is_empty() and stack[-1] in ["w","d","m","o"]
	if n=="Moss":return not stack.is_empty() and stack[-1] in ["d","m","o","r","1","2","3","4","5","6","7","8","A","B","C","D","E","F","G","H"]
	if stack.length()<2:return false
	return stack[-1] in ["d","m","o"] and stack[-2] in ["d","m","o","r"]
static func nearby(p:int,r:int)->Array:
	var out=[]
	var x=p%N
	var z=int(p/N)
	for dz in range(-r,r+1):
		for dx in range(-r,r+1):
			if dx*dx+dz*dz>r*r or x+dx<0 or x+dx>=N or z+dz<0 or z+dz>=N:continue
			out.append(p+dx+dz*N)
	return out
static func water_depth(stack:String)->int:
	var depth=0
	while stack.ends_with("i"):stack=stack.left(-1)
	for y in range(stack.length()-1,-1,-1):
		if stack[y]!="w":break
		depth+=1
	return depth
static func roots(a:Array,layers:Array)->Array:
	# Actual connected substrate cell coordinates [column, height]. Keep bounded per plant.
	var n:String=a[0]
	if n in ["Moss","Lily","Reeds","Lotus","Water hyacinth"] or a[2]<germination(n)*.5:return []
	var p=int(a[1])
	var s:String=layers[p]
	if s.is_empty():return []
	var start=s.length()-1
	while start>=0 and not s[start] in ROOT_MEDIA:start-=1
	if start<0:return []
	var limit=clampi(int(2+float(a[2])*(42 if duration(n)>86400 else 23)),2,44)
	var visited={}
	var q=[Vector2i(p,start)]
	var result=[]
	while not q.is_empty() and result.size()<limit:
		var here:Vector2i=q.pop_front()
		var h=here.y
		var stack:String=layers[here.x]
		if visited.has(here) or h<0 or h>=stack.length() or not stack[h] in ROOT_MEDIA:continue
		visited[here]=true
		result.append([here.x,h])
		q.append(Vector2i(here.x,h-1))
		for z in nearby(here.x,1):
			if z!=here.x:q.append(Vector2i(z,h))
	return result
static func habitat(p:int,layers:Array,wet:float)->Dictionary:
	var soil=0
	var water=0
	var gravel=0
	var fertile=0
	var occupied=0
	for k in nearby(p,2):
		var s:String=layers[k]
		for c in s:
			if c==".":continue
			occupied+=1
			if c=="w":water+=1
			if c in ["d","m","o","s","a"]:soil+=1
			if c in ["d","o","m"]:fertile+=2 if c=="o" else 1
			if c in ["r","p"]:gravel+=1
	var local=clampf(wet+minf(40.,water*1.4)-minf(18.,gravel*.12),0.,100.)
	return {"moisture":local,"drainage":clampf(gravel*100./maxi(1,occupied),0,100),"fertility":clampf(float(fertile)*95./maxi(1,soil),0,100),"depth":water_depth(layers[p]),"root_space":soil}
static func state(h:float)->String:
	if h<=0:return "Dead"
	if h<18:return "Critical"
	if h<45:return "Unhealthy"
	if h<72:return "Stressed"
	if h<94:return "Healthy"
	return "Thriving"
static func stage(a:Array)->String:
	if a[3].health<=0:return "Dead"
	var n:String=a[0]
	if not SPECIES.has(n):return state(a[3].health)
	if a[2]<germination(n)*.65:return "Seed"
	if a[2]<germination(n):return "Germinating"
	if a[2]<.25:return "Seedling"
	if a[2]<.74:return "Growing"
	if a[2]<1.:return "Budding" if n not in ["Moss","Grass","Fern","Toadstool"] else "Establishing"
	return "Mature"
static func step(j:Dictionary,seconds:float,season:int,weather:int,boost:float=1.,offline:bool=false)->Dictionary:
	ensure(j)
	var env:Dictionary=j.env
	var layers:Array=j.layers
	var water=0
	var ice=0
	var gravel=0
	var soil=0
	var compost=0
	for s in layers:
		water+=s.count("w")
		ice+=s.count("i")
		gravel+=s.count("r")+s.count("p")
		soil+=s.count("d")+s.count("m")+s.count("o")
		compost+=s.count("o")
	var fish=0
	var plants=0
	var alive=0
	for a in j.items:
		if not living(a[0]) or a[3].health<=0:continue
		alive+=1
		if a[0] in FISH:fish+=1
		if SPECIES.has(a[0]):plants+=1
	var drain=clampf(gravel*100./maxi(1,soil+gravel),0,100)
	var temp=float(j.get("climate",{}).get("target",CLIMATES[season%6]))+(3. if env.light>85 else -2. if env.light<30 else 0.)
	if weather==2:temp-=1.
	if weather==1:temp-=2.
	env.temperature=move_toward(float(env.temperature),temp,seconds*.09)
	env.drainage=drain
	var target_humidity=float(j.get("climate",{}).get("humidity",24.+j.wet*.65))
	env.humidity=move_toward(float(env.humidity),clampf(target_humidity+minf(18.,water*.02)+(10. if weather==1 else 0.),0.,100.),seconds*.12)
	var evaporation=(.00015+maxf(0.,float(env.temperature))*.000012+env.light*.000003)*(1.-env.humidity*.007)
	# Mist and rain are moisture stores, not invented water cells.
	j.wet=clampf(float(j.wet)+seconds*((.024 if weather==1 else 0.)-evaporation+minf(.006,water*.000012)),0,100)
	env.fertility=clampf(55.+compost*.07-plants*.9,15.,100.)
	env.waste=clampf(float(env.waste)+seconds*(fish*.004-(.012+plants*.002 if water>0 else .02)),0,100)
	var capacity=maxf(1.,water/65.)
	env.oxygen=clampf(100.-fish/capacity*27.-env.waste*.6-minf(35.,float(ice)*.04)+minf(15.,plants*2.)+minf(15.,j.get("springs",[]).size()*8.),0,100)
	env.quality=clampf(100.-env.waste*.8-maxf(0.,fish/capacity-1.)*18.,0,100)
	var issues=[]
	var total=0.
	var count=0
	var changed=false
	var matured=0
	var abundance={}
	for a in j.items:
		var n:String=a[0]
		if not living(n):continue
		count+=1
		var d:Dictionary=a[3]
		if d.health<=0:
			d.issue="Remove with Prune" if SPECIES.has(n) else "Remove with Dig"
			continue
		var before=float(d.health)
		var old_stage=stage(a)
		var local=habitat(int(a[1]),layers,j.wet)
		var problem=""
		var severity=0.
		var quality=1.
		d.age+=seconds
		if SPECIES.has(n):
			var spec:Array=SPECIES[n]
			var gene=Genome.get_gene(a)
			d.roots=roots(a,layers)
			var diff=absf(float(local.moisture)-(float(spec[2])+float(gene.moisture)))
			var dormant=season==3 and n in ["Pine","Maple","Cherry","Oak","Ginkgo","Moss","Grass","Birch","Spruce","Cedar","Snowdrop","Heather","Fescue"] and env.temperature<8.
			var td=0. if dormant and env.temperature>=-7. else absf(float(env.temperature)-(float(spec[3])+float(gene.temperature)))
			var competitors=0
			for b in j.items:
				if b==a or not SPECIES.has(b[0]) or b[3].health<=0:continue
				var delta=Vector2(int(a[1])%N-int(b[1])%N,int(a[1])/N-int(b[1])/N)
				if delta.length()<4.:competitors+=1
			if not root_ok(n,layers[int(a[1])]):problem="Unsuitable substrate";severity=1.5
			elif n not in ["Lily","Reeds","Moss","Lotus","Water hyacinth"] and local.moisture>90:problem="Waterlogged roots";severity=1.4
			elif diff>33:problem="Dry roots" if local.moisture<spec[2] else "Excess moisture";severity=1.
			elif td>12:problem="Temperature stress";severity=.8
			elif env.light<22:problem="Insufficient light";severity=.6
			elif local.fertility<15 and n not in ["Moss","Cactus","Lily","Aloe","Lotus","Water hyacinth","Succulent"]:problem="Poor substrate";severity=.7
			elif competitors>3:problem="Overcrowded roots";severity=.6
			elif a[2]>.3 and d.roots.size()<3 and n not in ["Moss","Reeds","Lily","Lotus","Water hyacinth"]:problem="Limited root space";severity=.6
			quality=clampf(1.-diff*.006-td*.012-maxf(0.,competitors-1)*.07,.25,1.)
			quality*=clampf(float(env.light)/65.,.35,1.15)
			quality*=clampf(float(env.fertility)/65.,.35,1.15)
			if dormant:quality*=.18
			if problem.is_empty():
				var old=float(a[2])
				a[2]=minf(1.,old+seconds*boost*quality*float(gene.pace)/duration(n))
				if a[2]>.99999:a[2]=1.
				if int(old*80)!=int(a[2]*80):changed=true
				if old<1. and a[2]>=1.:matured+=1
		else:
			d.hunger=clampf(float(d.hunger)-seconds*.006,0,100)
			if n in FISH:
				if local.depth<3:problem="Needs deeper water";severity=1.6
				elif env.oxygen<38:problem="Low oxygen";severity=1.3
				elif env.quality<45:problem="Poor water quality";severity=1.
				elif env.temperature<((19. if n in ["Betta","Neon tetra","Guppy"] else 6.)+float(d.gene.temperature)) or env.temperature>32+float(d.gene.temperature):problem="Temperature stress";severity=.8
			elif n not in INSECTS and (layers[int(a[1])].is_empty() or local.depth>0):
				problem="Needs dry ground";severity=1.3
			if problem.is_empty() and d.hunger<15:problem="Hungry";severity=.6
		d.issue=problem
		var hp=clampf(before+seconds*(.045 if severity==0 else -.048*severity),0,100)
		if offline and before>0:hp=maxf(minf(before,18.),hp)
		d.health=hp
		total+=hp
		if not problem.is_empty() and not problem in issues:issues.append(problem)
		if old_stage!=stage(a) or int(before/12)!=int(hp/12):changed=true
		if hp>50:abundance[n]=abundance.get(n,0)+1
	j.health=total/maxi(1,count) if count else 100.
	env.issues=issues
	j.age+=seconds
	return {"changed":changed,"matured":matured,"alive":alive,"diversity":abundance.size()}
