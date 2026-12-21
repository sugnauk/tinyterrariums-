extends RefCounted
const Catalog=preload("res://catalogue.gd")
const Eco=preload("res://ecology.gd")
const NAMES=["First Bloom","Still Water","Flowing Water","A Little Home","Winter Garden"]
const COSTS=[0,5,15,25,40]
const STARTER=["Gravel","Soil","Pebbles","Moss","Grass","Fern","Daisy","Spoon","Dig","Mist","Inspect","Prune","Light","Boost","Rake","Tamper"]
const POND=["Water","Clay","Compost","Sand","Coarse sand","Charcoal","Drain","Lily","Reeds","Snail","Butterfly","Bee","Ladybird","Tulip","Lavender","Cosmos","Cactus","Aloe","Sunflower","Toadstool","Basalt","Jade","Sandstone","Quartz","Feed"]
const STREAM=["Spring","Koi","Goldfish","Tetra","Guppy","Frog","Turtle","Maple","Cherry","Oak","Pine","Ginkgo","Jacaranda","Amethyst","Aquamarine","Cairn","Rabbit","Fox"]
const ARCH=["Cabin","Cottage","Lodge","Tower","Tea house","Porch hut","Mushroom","Windmill","Bridge","Dock","Lantern","Campfire"]+Catalog.STRUCTURES
static func required(n:String)->int:
	if n=="Select breeder":return 2
	var tier=Catalog.tier(n)
	if tier>=0:return tier
	if n in STARTER:return 0
	if n in POND:return 1
	if n in STREAM:return 2
	if n in ARCH:return 3
	return 0
static func ensure(j:Dictionary,index:int):
	if not j.has("name"):j.name=NAMES[index] if index<NAMES.size() else "Terrarium "+str(index+1)
	if not j.has("exhibited"):j.exhibited=false
	if not j.has("ever_exhibited"):j.ever_exhibited=j.exhibited
	if not j.has("vacant"):j.vacant=false
	if not j.has("credit"):j.credit=0.
	if not j.has("misted"):j.misted=false
	if not j.has("season"):j.season=3 if index==4 else 0 if index==0 else 1 if index==1 else 2 if index==2 else 0
	if not j.has("stage"):j.stage=mini(index,4)
static func maturity(j:Dictionary)->float:
	var count=0.
	for a in j.items:
		if Eco.SPECIES.has(a[0]) and a.size()>=4 and a[3].health>=70. and a[2]>=1.:count+=1.
	return count
static func goals(j:Dictionary,index:int)->Dictionary:
	var gravel=0
	var soil=0
	var water=0
	var rock=0
	for s in j.layers:
		gravel+=s.count("r")
		soil+=s.count("d")+s.count("m")+s.count("o")
		water+=s.count("w")
		for c in "12345678ABCDEFGH":rock+=s.count(c)
	var mature=maturity(j)
	var any_plant=j.items.any(func(a):return Eco.SPECIES.has(a[0]) and a[3].health>0)
	var any_fish=j.items.any(func(a):return a[0] in Eco.FISH and a[3].health>=70.)
	var house=j.items.any(func(a):return a[0] in ARCH and a[0] not in Catalog.DECOR and a[0] not in ["Bridge","Dock","Waterwheel"] and (a.size()<4 or a[3].get("structure",{}).get("health",100.)>=70.))
	var stage=int(j.stage)
	var checks=[
		["Add gravel drainage",gravel>=50],
		["Pour soil",soil>=80],
		["Place a stone",rock>0],
		["Sow a seed",any_plant],
		["Mist the jar",bool(j.misted)],
		["Grow a mature plant",mature>0],
		["Maintain 80% health",float(j.health)>=80.]
	]
	if stage>=1:
		checks=[["Create a pond",water>=140],["Grow a mature plant",mature>0],["Maintain 80% health",float(j.health)>=80.]]
	if stage>=2:
		checks.insert(1,["Keep a healthy fish",any_fish])
		checks.insert(1,["Install a spring",not j.springs.is_empty()])
	if stage>=3:
		checks.insert(0,["Place a miniature home",house])
	if stage==4:
		checks=[["Winter climate",int(j.season)==3],["Grow a mature plant",mature>0],["Maintain 80% health",float(j.health)>=80.]]
	var next=""
	for c in checks:
		if not c[1]:next=c[0];break
	return {"checks":checks,"ready":next.is_empty(),"next":next}
static func hourly(j:Dictionary)->float:
	if not j.exhibited:return 0.
	var species={}
	var ornaments=0
	var fauna=0.
	for a in j.items:
		if Eco.SPECIES.has(a[0]):
			if a[3].health<=0:continue
			var value=float(a[2])*float(a[3].health)/100.
			species[a[0]]=maxf(float(species.get(a[0],0.)),value)
		elif a[0] in Eco.FISH:
			if a[3].health>=70.:fauna+=float(a[3].health)/100.*3.
		elif a[0] in ARCH and (a.size()<4 or a[3].get("structure",{}).get("health",100.)>=70.):ornaments+=1
	if species.is_empty():return 0.
	var sum=0.
	for n in species:sum+=species[n]*(2. if n in ["Moss","Grass","Daisy"] else 4.)
	var diversity=species.size()
	var multiplier=pow(clampf(float(j.health)/100.,0.,1.),2.)
	if not j.env.issues.is_empty():multiplier*=.55
	return (sum+minf(14.,fauna)+minf(12.,ornaments*2.)+minf(8.,j.springs.size()*3.)+maxf(0.,diversity-1)*.8)*multiplier
static func accrue(j:Dictionary,seconds:float)->int:
	j.credit+=hourly(j)*seconds/3600.
	var pay=floori(j.credit)
	j.credit-=pay
	return pay
