extends RefCounted
const Catalog=preload("res://catalogue.gd")
const Eco=preload("res://ecology.gd")
const Workshop=preload("res://workshop.gd")
const STOCK_START={"Pebbles":4,"Daisy":5,"Moss":5,"Grass":6,"Fern":3,"Clover":3,"Fescue":3,"Bluebell":2,"Button mushroom":2}
const STAGE_KITS=[
	STOCK_START,
	{"Lily":3,"Reeds":3,"Snail":2,"Butterfly":2,"Tulip":3,"Lavender":3,"Basalt":2,"Sandstone":2,"Lotus":2,"Orchid":2,"Granite":2,"Dragonfly":2,"Beetle":2,"Clover":2},
	{"Koi":3,"Goldfish":2,"Frog":2,"Maple":2,"Pine":2,"Cherry":2,"Cairn":2,"Birch":2,"Willow":2,"Betta":2,"Shrimp":2,"Rose quartz":2},
	{"Cabin":2,"Cottage":2,"Lodge":1,"Tea house":1,"Windmill":1,"Bridge":2,"Dock":2,"Lantern":4,"Campfire":2,"Pagoda":1,"Gazebo":1,"Bench":3,"Barrel":3,"Signpost":3},
	{"Pine":3,"Fern":3,"Moss":3,"Lodge":1,"Basalt":2}
]
const CONTRACTS=[
	{"id":"meadow","customer":"Mira Holt","title":"Little meadow","text":"Two mature plant species; 85% health for 10 minutes.","tier":0,"seconds":600.,"reward":12,"rep":1,"plants":2,"fish":0,"home":false,"spring":false},
	{"id":"still","customer":"Hana Watanabe","title":"Still water","text":"Mature lily, snail and 90% health for 15 minutes.","tier":1,"seconds":900.,"reward":22,"rep":2,"plants":1,"fish":0,"home":false,"spring":false,"specific":["Lily","Snail"]},
	{"id":"koi","customer":"Elliot Reed","title":"Koi keeper","text":"Two healthy koi, a spring and 90% health for 30 minutes.","tier":2,"seconds":1800.,"reward":40,"rep":3,"plants":1,"fish":2,"home":false,"spring":true,"specific":[]},
	{"id":"cottage","customer":"Nora Finch","title":"A small retreat","text":"A cabin, three mature species, and 90% health for an hour.","tier":3,"seconds":3600.,"reward":65,"rep":4,"plants":3,"fish":0,"home":true,"spring":false,"specific":[]}
]
static func prices(n:String)->int:
	if n in ["Pebbles","Moss","Grass","Daisy"]:return 1
	if n in Workshop.ARCH:return 2 if n in Catalog.DECOR else 4 if n in ["Bridge","Dock"] else 8 if n in ["Cabin","Cottage","Porch hut"] else 12
	if n in Eco.FISH:return 5 if n=="Koi" else 3
	if Eco.SPECIES.has(n):return 4 if Eco.duration(n)>86400 else 2
	if Eco.living(n):return 2
	return 2
static func grant(stock:Dictionary,stage:int):
	for n in STAGE_KITS[clampi(stage,0,4)]:
		stock[n]=int(stock.get(n,0))+int(STAGE_KITS[clampi(stage,0,4)][n])
static func stock_item(n:String)->bool:
	return Eco.living(n) or n in Workshop.ARCH or n in Catalog.ROCKS or n in ["Pebbles","Basalt","Jade","Sandstone","Amethyst","Aquamarine","Quartz","Cairn"]
static func commission(id:String)->Dictionary:
	for c in CONTRACTS:
		if c.id==id:return c
	return {}
static func eligible(j:Dictionary,c:Dictionary)->bool:
	if not j.get("exhibited",false) or j.health<(85. if c.tier==0 else 90.) or not j.env.issues.is_empty():return false
	var mature={}
	var fish=0
	var home=false
	var found={}
	for a in j.items:
		if Eco.SPECIES.has(a[0]) and a[2]>=1. and a[3].health>=85.:
			mature[a[0]]=true;found[a[0]]=true
		elif a[0] in Eco.FISH and a[3].health>=90.:
			fish+=1 if a[0]=="Koi" else 0;found[a[0]]=true
		elif Eco.living(a[0]) and a[3].health>=85.:found[a[0]]=true
		elif a[0] in Workshop.ARCH and a[0] not in Catalog.DECOR and a[0] not in ["Bridge","Dock","Waterwheel"] and (a.size()<4 or a[3].get("structure",{}).get("health",100.)>=70.):home=true
	if mature.size()<int(c.plants) or fish<int(c.fish) or (c.home and not home) or (c.spring and j.springs.is_empty()):return false
	for n in c.get("specific",[]):
		if not found.has(n):return false
	return true
static func advance(contract:Dictionary,j:Dictionary,seconds:float):
	if contract.is_empty():return
	var c=commission(contract.id)
	if c.is_empty():return
	if eligible(j,c):contract.held=minf(float(c.seconds),float(contract.held)+seconds)
	else:contract.held=0.
static func sale_price(j:Dictionary)->int:
	if not j.get("exhibited",false) or j.health<70. or Workshop.maturity(j)<1.:return 0
	return maxi(5,floori(8.+Workshop.hourly(j)*5.+minf(20.,j.items.size()*.8)))
