extends RefCounted
## Habitat visitors are transient, illustrated observations, not purchased/owned animals.
## Requirements use real mature plants and actual habitat conditions. Time never uses boosts.
const Eco=preload("res://ecology.gd")
const Genome=preload("res://genetics.gd")
const FLOWERS=["Daisy","Tulip","Lavender","Sunflower","Cosmos","Bluebell","Poppy","Iris","Orchid","Strawberry","Heather","Daffodil","Snowdrop","Clover"]
const WATER_PLANTS=["Lily","Lotus","Reeds","Water hyacinth"]
const RULES=[
	{"id":"Ladybird","rank":"Common","seconds":900.,"hint":"One mature, healthy flower"},
	{"id":"Butterfly","rank":"Uncommon","seconds":2700.,"hint":"Two different mature flowering species"},
	{"id":"Bee","rank":"Uncommon","seconds":1800.,"hint":"Mature lavender, sunflower or clover"},
	{"id":"Dragonfly","rank":"Rare","seconds":3600.,"hint":"Mature pond plant, 140 water cells and clean water"},
	{"id":"Firefly","rank":"Rare","seconds":7200.,"hint":"Mature moss or fern, humidity above 65%, light below 45%"}
]
const VISIT_LENGTH=600.
const COOLDOWN=86400.
static func ensure(j:Dictionary):
	if not j.has("visitors"):
		j.visitors={"progress":{},"eligible":{},"history":{},"active":{}}
	for field in ["progress","eligible","history","active"]:
		if not j.visitors.has(field):j.visitors[field]={}
static func mature_cells(j:Dictionary,names:Array)->Dictionary:
	var found={}
	for a in j.items:
		if a[0] in names and a.size()>=4 and float(a[2])>=1. and float(a[3].get("health",0))>=80.:
			if Eco.root_ok(a[0],j.layers[int(a[1])]):found[a[0]]=int(a[1])
	return found
static func site(j:Dictionary,n:String)->int:
	if not j.get("exhibited",false) or j.get("vacant",false) or float(j.get("health",0))<80.:return -1
	var plants={}
	match n:
		"Ladybird":
			plants=mature_cells(j,FLOWERS)
		"Butterfly":
			plants=mature_cells(j,FLOWERS)
			if plants.size()<2:return -1
		"Bee":
			plants=mature_cells(j,["Lavender","Sunflower","Clover"])
		"Dragonfly":
			if float(j.env.get("quality",0))<70. or float(j.env.get("oxygen",0))<60.:return -1
			plants=mature_cells(j,WATER_PLANTS)
			if plants.is_empty():return -1
			var water=0
			for s in j.layers:water+=s.count("w")
			if water<140:return -1
		"Firefly":
			if float(j.env.get("humidity",0))<65. or float(j.env.get("light",100))>=45.:return -1
			plants=mature_cells(j,["Moss","Fern","Bracken"])
	if plants.is_empty():return -1
	return int(plants.values()[0])
static func qualified(j:Dictionary)->Dictionary:
	var result={}
	for rule in RULES:result[rule.id]=site(j,rule.id)>=0
	return result
static func advance(j:Dictionary,seconds:float,stamp:float,offline:bool=false,prior:Dictionary={})->Dictionary:
	ensure(j)
	var data:Dictionary=j.visitors
	var changed=false
	var arrivals=[]
	if not data.active.is_empty():
		data.active.remaining=maxf(0.,float(data.active.remaining)-seconds)
		if data.active.remaining<=0. or site(j,str(data.active.item[0]))<0:
			data.active={}
			changed=true
	var best={}
	var best_score=-1.
	for r in RULES:
		var n:String=r.id
		var p=site(j,n)
		data.eligible[n]=p>=0
		var last=float(data.history.get(n,{}).get("last",-1000000000.))
		var cooldown=stamp-last<COOLDOWN
		if cooldown:
			data.progress[n]=0.
			continue
		if p<0 or (not prior.is_empty() and not prior.get(n,false)):
			data.progress[n]=0.
			continue
		var progress=minf(float(r.seconds),float(data.progress.get(n,0.))+maxf(0.,seconds))
		data.progress[n]=progress
		# Prefer overdue rare habitats when multiple visitors are ready simultaneously.
		if progress>=float(r.seconds) and float(r.seconds)>best_score:
			best={"name":n,"cell":p,"rank":r.rank}
			best_score=float(r.seconds)
	if data.active.is_empty() and not best.is_empty():
		var n:String=best.name
		var historical:Dictionary=data.history.get(n,{"first":stamp,"count":0})
		historical.last=stamp
		historical.count=int(historical.count)+1
		historical.offline=offline
		data.history[n]=historical
		data.progress[n]=0.
		data.active={"item":[n,best.cell,1.,{"health":100.,"hunger":100.,"roots":[],"issue":"","age":0.,"gene":Genome.base()}],"remaining":VISIT_LENGTH}
		arrivals.append({"name":n,"rank":best.rank,"stamp":stamp,"offline":offline})
		changed=true
	return {"changed":changed,"arrivals":arrivals}
static func actor_items(j:Dictionary)->Array:
	ensure(j)
	return [] if j.visitors.active.is_empty() else [j.visitors.active.item]
static func report(j:Dictionary,stamp:float)->Dictionary:
	ensure(j)
	var d:Dictionary=j.visitors
	var rows=[]
	for r in RULES:
		var h:Dictionary=d.history.get(r.id,{})
		var last=float(h.get("last",-1000000000.))
		rows.append({"name":r.id,"rank":r.rank,"hint":r.hint,"seconds":r.seconds,"progress":d.progress.get(r.id,0.),"eligible":d.eligible.get(r.id,false),"seen":h.get("count",0),"last":h.get("last",0),"offline":h.get("offline",false),"rest":maxf(0.,COOLDOWN-(stamp-last))})
	return {"rows":rows,"active":"" if d.active.is_empty() else d.active.item[0],"remaining":0. if d.active.is_empty() else d.active.remaining,"exhibited":j.get("exhibited",false)}
