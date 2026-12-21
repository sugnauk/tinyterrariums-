extends RefCounted
## Compact 3D lattice, independent of the renderer. A cell is one conserved quantity.
const N=49
const H=64
const PLANE=N*N
const SIZE=PLANE*H
const CHUNK=8
const MATERIALS=[".","s","r","d","w","c","m","o","a","p","1","2","3","4","5","6","7","8","n","i","A","B","C","D","E","F","G","H"]
const NAMES=["Air","Sand","Gravel","Soil","Water","Clay","Mud","Compost","Coarse sand","Charcoal","Pebbles","Basalt","Jade","Sandstone","Amethyst","Aquamarine","Quartz","Cairn","Snow","Ice","Granite","Limestone","Slate","Obsidian","Rose quartz","Malachite","Pumice","Agate"]
const COLORS=["000000","d9b16c","7c7776","805238","328b9a","a96b54","62493b","54372b","c19b6d","30363d","92878c","425062","709361","edb286","ab7ddd","6be0da","d9d8e0","6c79a3","e8f3fa","acd4df","a39c96","d3c3a6","546374","3c3349","e7b2c7","42947e","bbb4a3","c19778"]
const REPOSE=[0,1,2,3,0,6,1,3,2,3,99,99,99,99,99,99,99,99,2,99,99,99,99,99,99,99,99,99]
const WATER=4
const SNOW=18
const ICE=19
const ROCK_IDS=[10,11,12,13,14,15,16,17,20,21,22,23,24,25,26,27]
var grid=PackedByteArray()
var bounds=PackedByteArray()
var tops=PackedInt32Array()
var active={}
var changed={}
var chunks={}
var count=PackedInt32Array()
var rng=RandomNumberGenerator.new()
var wet_cells={}
var rocks=[]
var rock_of={}
var steps=0
var processed=0
var time_us=0
var time_budget_us=8500
var dirty_meshes=0

func _init():
	grid.resize(SIZE)
	bounds.resize(PLANE)
	tops.resize(PLANE)
	count.resize(MATERIALS.size())
	for z in N:
		for x in N:
			if Vector2(x-24,z-24).length()*.12<2.91:bounds[x+N*z]=1
	rng.seed=17420
func valid(i:int)->bool:
	return i>=0 and i<SIZE and bounds[i%PLANE]!=0
func col(i:int)->int:return i%PLANE
func y(i:int)->int:return i/PLANE
func horizontal(i:int)->Array:
	var p=i%PLANE
	var a=[]
	if p%N>0 and valid(i-1):a.append(i-1)
	if p%N<N-1 and valid(i+1):a.append(i+1)
	if p>=N and valid(i-N):a.append(i-N)
	if p<PLANE-N and valid(i+N):a.append(i+N)
	return a
func chunk_of(i:int)->Vector2i:
	var p=i%PLANE
	return Vector2i((p%N)/CHUNK,(p/N)/CHUNK)
func wake(i:int):
	if valid(i) and grid[i]!=0:active[i]=true
func around(i:int):
	wake(i)
	wake(i+PLANE)
	wake(i-PLANE)
	for j in horizontal(i):
		wake(j)
		wake(j+PLANE)
		wake(j-PLANE)
func mark(i:int):
	var p=col(i)
	changed[p]=true
	chunks[chunk_of(i)]=true
	for j in horizontal(i):chunks[chunk_of(j)]=true
func update_top(p:int):
	var h=tops[p]
	while h>0 and grid[p+(h-1)*PLANE]==0:h-=1
	tops[p]=h
func put(i:int,m:int):
	if not valid(i):return false
	var old=grid[i]
	if old==m:return false
	count[old]-=1
	count[m]+=1
	grid[i]=m
	if old==WATER:wet_cells.erase(i)
	if m==WATER:wet_cells[i]=true
	var p=col(i)
	if m!=0:tops[p]=max(tops[p],y(i)+1)
	elif y(i)+1==tops[p]:update_top(p)
	mark(i)
	around(i)
	return true
func swap(i:int,j:int):
	var a=grid[i]
	var b=grid[j]
	put(i,b)
	put(j,a)
func load_columns(layers:Array):
	grid.fill(0)
	tops.fill(0)
	count.fill(0)
	count[0]=SIZE
	active.clear()
	wet_cells.clear()
	rocks.clear()
	rock_of.clear()
	chunks.clear()
	changed.clear()
	for p in PLANE:
		if not bounds[p]:continue
		var s=str(layers[p])
		for h in mini(H,s.length()):
			var m=MATERIALS.find(s[h])
			if m<=0:continue
			var i=p+h*PLANE
			grid[i]=m
			if m==WATER:wet_cells[i]=true
			count[m]+=1
			count[0]-=1
			tops[p]=h+1
			active[i]=true
		chunks[chunk_of(p)]=true
func write_columns(layers:Array):
	for p in changed:
		var s=""
		for h in tops[p]:s+=MATERIALS[grid[p+h*PLANE]]
		layers[p]=s
	changed.clear()
func units()->int:return SIZE-count[0]
func add(p:int,h:int,m:int)->bool:
	if p<0 or p>=PLANE or not bounds[p]:return false
	h=clampi(h,0,H-1)
	while h<H and grid[p+h*PLANE]!=0:h+=1
	return h<H and put(p+h*PLANE,m)
func surface(p:int)->int:
	if tops[p]==0:return 0
	return grid[p+(tops[p]-1)*PLANE]
func dig(p:int)->bool:
	return tops[p]>0 and not rock_of.has(p+(tops[p]-1)*PLANE) and put(p+(tops[p]-1)*PLANE,0)
func permeable(m:int)->bool:return m in [1,2,8,9]
func tick(budget:int=4500)->int:
	var start=Time.get_ticks_usec()
	var moved=0
	processed=0
	steps+=1
	# Move from a snapshot. Destinations cannot move twice in the same step.
	move_rocks()
	var keys=active.keys()
	var visited={}
	for i in keys:
		if processed>=budget or (processed>0 and processed%48==0 and Time.get_ticks_usec()-start>time_budget_us):break
		if visited.has(i):continue
		active.erase(i)
		if grid[i]==0:continue
		processed+=1
		var m=grid[i]
		if rock_of.has(i):continue
		var level=y(i)
		var p=col(i)
		var below=i-PLANE
		if level>0:
			if grid[below]==0 or (m not in [WATER,SNOW,ICE] and grid[below]==WATER):
				var dest=below
				# Two empty vertical cells per step during free fall.
				if level>1 and grid[below]==0 and grid[below-PLANE]==0:dest=below-PLANE
				swap(i,dest)
				visited[dest]=true
				moved+=1
				continue
			# Gravity-driven drainage through porous substrate into an actual cavity.
			if m==WATER and level>1 and permeable(grid[below]) and grid[below-PLANE]==0 and (steps+i)%4==0:
				swap(i,below-PLANE)
				visited[below-PLANE]=true
				moved+=1
				continue
			# Saturate soil by reacting a water cell into a saturated mud cell.
			# Keep the water cell present; mud is a change of material class, not removal.
			if m==WATER and grid[below] in [3,7]:
				put(below,6)
		var ns=horizontal(i)
		if ns.is_empty():continue
		var offset=(steps+p)%ns.size()
		for k in ns.size():
			var j=ns[(k+offset)%ns.size()]
			var np=col(j)
			if m==WATER:
				# Spill sideways/down where a void exists; a connected surface equalizes.
				# Leave one cell on a flat bed, avoiding perpetual ping-pong.
				if grid[j]==0 and (tops[np]<level or (tops[p]>tops[np]+1 and tops[p]==level+1) or (level>0 and grid[j-PLANE]==0)):
					swap(i,j)
					visited[j]=true
					moved+=1
					break
				if grid[j]==WATER and level>0 and grid[j-PLANE]==0:
					swap(j,j-PLANE)
					wake(i)
					moved+=1
					break
			elif m!=ICE and level>0 and grid[j] in [0,WATER] and grid[j-PLANE] in [0,WATER]:
				var free=0
				var h=level
				while h>0 and grid[np+(h-1)*PLANE] in [0,WATER]:
					free+=1
					h-=1
					if free>=REPOSE[m]:break
				if free>=REPOSE[m]:
					swap(i,j-PLANE)
					visited[j-PLANE]=true
					moved+=1
					break
	if steps%16==0 and count[WATER]>0 and Time.get_ticks_usec()-start<time_budget_us*.65 and (moved>0 or active.size()>0 or steps%64==0):
		moved+=equalize(3500)
	time_us=Time.get_ticks_usec()-start
	return moved

func batch(p:int,mat:int,radius:int,amount:int,from_height:int)->int:
	var x=p%N
	var z=p/N
	var spots=[]
	for dz in range(-radius,radius+1):
		for dx in range(-radius,radius+1):
			if dx*dx+dz*dz>radius*radius:continue
			var xx=x+dx
			var zz=z+dz
			if xx>=0 and xx<N and zz>=0 and zz<N and bounds[xx+zz*N]:
				spots.append(xx+zz*N)
	if spots.is_empty():return 0
	var added=0
	for k in amount:
		var q=spots[rng.randi_range(0,spots.size()-1)]
		if add(q,max(tops[q]+1,from_height+rng.randi_range(-2,2)),mat):added+=1
	return added

func load_rocks(data:Array):
	rocks.clear()
	rock_of.clear()
	for entry in data:
		var group=[]
		for point in entry:
			var i=int(point)
			if valid(i) and grid[i] in ROCK_IDS:group.append(i)
		if group.size():register(group)
func register(group:Array):
	var id=rocks.size()
	rocks.append(group)
	for i in group:rock_of[i]=id
func rock(p:int,type:int)->bool:
	var xx=p%N
	var zz=p/N
	var radius=2 if type in [0,14] else 3
	var levels=3 if type in [0,10,14] else 5 if type in [8,9,15] else 6
	# Spawn above the highest surface covered by the whole rock, not only the aim point.
	var peak=0
	for z in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			if x*x+z*z>radius*radius:continue
			if xx+x<0 or xx+x>=N or zz+z<0 or zz+z>=N:return false
			var q=xx+x+(zz+z)*N
			if not bounds[q]:return false
			peak=maxi(peak,tops[q])
	var h=maxi(6,peak+3)
	if h+levels>=H:return false
	var group=[]
	for z in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			for k in levels:
				var r=radius+.05-k*.26
				if type in [4,5,6,11,12]:r=1.6-k*.12
				if type==9:r=radius-.08*k
				if type==10:r=radius-.4*k
				if type==15:r=radius-.3*k
				if type==14 and k>0 and (x+z+k)%5==0:continue
				if type==7:r=radius-k*.35
				if Vector2(x,z).length()>r:continue
				if xx+x<0 or xx+x>=N or zz+z<0 or zz+z>=N:continue
				var i=xx+x+(zz+z)*N+(h+k)*PLANE
				if not valid(i) or grid[i]!=0:return false
				group.append(i)
	if group.is_empty():return false
	for i in group:put(i,ROCK_IDS[type])
	register(group)
	return true
func move_rocks():
	for id in rocks.size():
		var group=rocks[id]
		if group.is_empty():continue
		var can_fall=true
		var own={}
		for i in group:own[i]=true
		var displaced=[]
		for i in group:
			var d=i-PLANE
			if not valid(d) or (grid[d]!=0 and grid[d]!=WATER and not own.has(d)):
				can_fall=false
				break
			if grid[d]==WATER:displaced.append(d)
		if not can_fall:continue
		var m=grid[group[0]]
		var vacated=[]
		for i in group:
			if not own.has(i+PLANE):vacated.append(i)
			put(i,0)
			rock_of.erase(i)
		for i in group:
			put(i-PLANE,m)
			rock_of[i-PLANE]=id
		for k in displaced.size():
			put(vacated[k],WATER)
		for k in group.size():group[k]-=PLANE
func remove_rock(p:int)->bool:
	if tops[p]==0:return false
	var i=p+(tops[p]-1)*PLANE
	if not rock_of.has(i):return false
	var id=rock_of[i]
	for j in rocks[id]:
		put(j,0)
		rock_of.erase(j)
	rocks[id]=[]
	return true
func equalize(budget:int=8000)->int:
	# Hydrostatic relaxation inside connected water. Only transfer from an
	# exposed high surface to the lowest accessible void that can support liquid.
	# This permits communicating vessels to rise on both sides of a low tunnel.
	if count[WATER]<8:return 0
	var start=Time.get_ticks_usec()
	var seen={}
	var visited_count=0
	var transfers=0
	for source in wet_cells.keys():
		if visited_count>=budget:break
		if seen.has(source):continue
		var queue=[source]
		seen[source]=true
		var cursor=0
		var highest=-1
		var lowest=-1
		var high=-1
		var low=H
		while cursor<queue.size() and visited_count<budget:
			var i=queue[cursor]
			cursor+=1
			visited_count+=1
			if visited_count%48==0 and Time.get_ticks_usec()-start>time_budget_us*.5:return transfers
			var level=y(i)
			var ns=horizontal(i)
			if level>0:ns.append(i-PLANE)
			if level<H-1:ns.append(i+PLANE)
			if level>high and (level==H-1 or grid[i+PLANE]==0):
				highest=i
				high=level
			for j in ns:
				if grid[j]==WATER:
					if not seen.has(j):
						seen[j]=true
						queue.append(j)
				elif grid[j]==0:
					var h=y(j)
					if h<low and (h==0 or grid[j-PLANE]!=0):
						lowest=j
						low=h
		if cursor<queue.size():break
		if highest>=0 and lowest>=0 and high>low+1:
			swap(highest,lowest)
			transfers+=1
	return transfers
