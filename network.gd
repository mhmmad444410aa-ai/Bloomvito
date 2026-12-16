extends RefCounted
const D=[-5,1,5,-1]
var ports={}
var need={}
var source=10
var supply=0
var valves={}
var drain=-1
var lost=false

var tanks={}
var moves=0

func turn(i):
	if valves.has(i):
		valves[i]=not valves[i]
	elif rotatable(i):
		ports[i]=(ports[i]*2)%15
	else:
		return
	moves+=1

# The HUD and the simulator use the same read-only search. A pulse only commits
# its endpoint. A failed search also returns one *reachable* broken edge.
func trace(start):
	if lost or (start!=source and not tanks.has(start)):
		return {"path":[],"reason":"lost","focus":start}
	if tanks.get(start,supply)<=0:
		return {"path":[],"reason":"empty" if tanks.has(start) else "dry","focus":start}
	var queue=[start]
	var prev={start:-1}
	var waiting=-1
	var issue={}
	var fallback={}
	while queue.size():
		var i=queue.pop_front()
		if i!=start:
			if i==drain or need.get(i,0)>0:
				return route(prev,i,"leak" if i==drain else "plant")
			if tanks.has(i):
				if tanks[i]==0 and waiting==-1:waiting=i
				elif tanks[i]>0 and fallback.is_empty():fallback=route(prev,i,"full")
				continue
			if need.has(i) or i==source:
				if need.has(i) and fallback.is_empty():fallback=route(prev,i,"satisfied")
				continue
		for k in 4:
			var j=i+D[k]
			if prev.has(j) or abs(j%5-i%5)>1 or not ports.has(j):continue
			if tanks.has(i) and inlet[i]==j: continue
			if tanks.has(j) and inlet[j]!=i: continue
			if not ports[i]&(1<<k):continue
			if not ports[j]&(1<<((k+2)%4)):
				if issue.is_empty() and rotatable(j):
					issue=route(prev,i,"gap",j)
				continue
			if not valves.get(j,true):
				if j!=drain and issue.is_empty():issue=route(prev,i,"valve",j)
				continue
			prev[j]=i
			queue.append(j)
	if waiting!=-1:return route(prev,waiting,"tank")
	if not issue.is_empty():return issue
	if not fallback.is_empty():return fallback
	return route(prev,prev.keys().back(),"blocked")

func route(prev,i,reason,focus=-1):
	var segment=[]
	if focus==-1:focus=i
	while i!=-1:
		segment.push_front(i)
		i=prev[i]
	return {"path":segment,"reason":reason,"focus":focus}

func rotatable(i):
	return ports.has(i) and ports[i]!=15 and i!=source and not valves.has(i) and not need.has(i) and not tanks.has(i)

func pulse(start):
	var result=trace(start)
	if result.reason not in ["leak","plant","tank"]:return []
	var i=result.focus
	if start==source:supply-=1
	else:tanks[start]=0
	if i==drain:lost=true
	elif need.has(i):need[i]-=1
	else:tanks[i]=1
	return result.path

func won():
	return not lost and need.values().max()==0


# Routes use row-major letters a..y. Each entry lists the connected routes,
# closed valves, tanks, demand per flower and reversed setup turns.
const LEVELS=[
	# Garden 1
	["klmno","","","1","l"],
	["wrmlk","","","1","rl"],
	["fghmns","","","2","hm"],
	["klmno mhc","","","11","lmh"],
	["bglmrst lqp","","","12","grq"],
	["upqlmhij mrs","","","21","qirr"],
	["afglqrsx lmhcd","","","12","fglrsh"],
	["kfgbcdinsx glqp no","","","121","fcdlq"],
	# Garden 2
	["klmrst mhcd","rh","","11","lmmmscc"],
	["chmlqp mnij","ln","","12","mqqiii"],
	["upklghinsx hmno","gi","","21","pklhhsmm"],
	["ejihmlqv mrst hg","ilr","","112","jhmmqs"],
	["fklmrwx lgb rsto","gs","","121","kllmmrwwt"],
	["wrsnidc rqlk","nq","","22","ssiddlll"],
	["abcdinotsrqpk chm hg","iph","","121","bcdnotsrq"],
	["klmhc mrw lqpu rstoj","hqrs","","2121","llptto"],
	# Garden 3
	["klmnidejotsrqp","dj","m","1","lnnnieeeotttsrq"],
	["bglmrst mhij","","l","22","gggrrrshhi"],
	["afglmnsx mhc lqp","n","m","212","fffgglllshqq"],
	["upqrmhij rw","h","qr","32","pppmi"],
	["ejinmrqlk mhcb rsty","qh","nr","211","jjilccstt"],
	["wrmhgf mnidej gb rqp","niq","mh","1211","gggdddeee"],
	["klghcdinotsx hmrw lqp","isr","gn","221","hhccddootmqq"],
	["upklghcdijotsx hmn mrw lqv","isq","gm","2122","pkccdddot"],
	# Garden 4
	["wrmnsty mlghijo lqvup","qg","rn","122","hijjsssttuuuvvv"],
	["bglmnstyxwrqv nijo ih","qw","lr","212","gjjjmssstttxyyy"],
	["klghmrqvu hcdije gfab","va","jf","321","cccdddiiilllmqqqrrr"],
	["fglqpu qrwxst rmnidej","mn","li","122","dddeeegggppswwxxx"],
	["vupklghmnidejo hcb gfa","un","lk","211","cccdddeeefffijmmmp"],
	["edcbafklqpu qrwxst lgh","sa","fc","121","bdgggkkkppprrwwwxxx"],
	["ojedchgbafklmrq rst hi","bs","je","122","aacccdfgggkkklmmm"],
	["afghinmlkpqvu not idej","fp","gm","311","dddeeehkkkloooqqqvvv"],
	# Garden 5
	["chmlgfa lqvupk mnsr nijed","uj","hgq","3121","eeefffiiipssvvv"],
	["bglkpuvw lmrq mhinot idej","pro","ghk","3112","dddeeennnuuuv"],
	["jedchgba glkpu lmnsrqv hi","qpb","edc","1131","kkkmnnnrss"],
	["kfglqvu vwxsrmn gbchid ba","sxc","flq","3112","hhhiiimmmrrrw"],
	["afglkp lmrqvw rsno mhcdije","dkc","fgh","1131","iiijjnnnqqqsssvvv"],
	["tonidej dcbgfkl ghmrqp rsx","sim","ckf","1322","bbbeeehhhnnnoooq"],
	["jihmlgfab lqpuv qrsxy mnot","sgu","hir","2113","aaafffnooopppxxx"],
	["fglmrqpuv rsxyt snij mhcde","xnh","qld","2322","cccgggiiippuuuyyy"],
	# Garden 6
	["vqlmrsxw mhinojed hgba lkf kp","bji","qnge","22312","ooorrrsssxxx"],
	["abghmlqpu mnsrwv nijot je hcd","slr","gboc","21113","iiipppqqqwww"],
	["bchinmlkfa kpq notsxw xy ojed","fljp","chim","21211","eeesssttt"],
	["jinsrmlghcb gfk lqp rwvu styx","qwhv","inmt","12231","ccfffyyy"],
	["fgbchmlqp mnsrwvu stoj nide ba","hrqo","cgvw","32212","dddilllttt"],
	["ejinmhgbaf glkp mrqvw rsxy not","vsxk","jiaq","21312","bbbhhlllooo"],
	["abghmlqpk mnsrwv styx nije hcd","wjyp","bgcl","22231","iiqqqrrrttt"],
	["chinmrqlkfgb qvup rsxy not oje","skvj","ihux","32122","fffggglllmmm"],
]
const COUNT=48
const SPILLS={
	10:"cb",
	12:"jo",
	14:"wv",
	15:"af",
	16:"kf",
	18:"gf",
	20:"uv",
	22:"rs",
	24:"kf",
	25:"wx",
	26:"bc",
	27:"vw",
	28:"fk",
	29:"vw",
	30:"sn",
	31:"on",
	32:"ab",
	33:"jo",
	34:"bc",
	35:"jo",
	36:"st",
	37:"ab",
	38:"ty",
	39:"je",
	40:"fk",
	41:"vu",
	42:"sx",
	43:"bg",
	44:"jo",
	45:"fk",
	46:"ed",
	47:"af",
	48:"vw",
}
# Switch each gold elbow once at this cumulative flower delivery count.
# This drives the reference plan only. The player can turn it at any time.
const SPLITS={
	6:{"m":1},
	8:{"g":2},
	14:{"r":2},
	16:{"m":4},
	18:{"m":2},
	21:{"m":1},
	23:{"l":1},
	24:{"l":2,"h":5},
	25:{"m":1,"l":3},
	26:{"n":2,"i":3},
	27:{"g":5,"h":3},
	28:{"q":1,"r":3},
	29:{"g":3,"h":2},
	30:{"l":3,"q":1},
	31:{"h":3,"r":1},
	32:{"i":4,"n":3},
	33:{"m":4,"l":3,"n":6},
	34:{"l":3,"m":4,"i":5},
	35:{"h":5,"g":1,"l":2},
	36:{"g":4,"b":5,"v":3},
	37:{"l":1,"m":5,"r":2},
	38:{"d":1,"g":4,"r":6},
	39:{"m":4,"l":2,"q":3},
	40:{"m":7,"r":2,"s":5},
	41:{"l":7,"m":2,"k":8,"h":4},
	42:{"h":5,"m":2,"n":3,"j":4},
	43:{"n":3,"o":6,"k":2,"x":5},
	44:{"s":8,"r":5,"l":3,"g":1},
	45:{"b":8,"m":3,"n":7,"s":5},
	46:{"n":7,"m":3,"r":6,"g":2},
	47:{"h":9,"m":2,"n":6,"s":4},
	48:{"n":6,"o":8,"r":5,"q":3},
}
var stage=0
var splits={}
var inlet={}
var solution=[]
var initial={}

func cell(c):
	return c.unicode_at(0)-97

func _init(level=0):
	stage=level
	var data=LEVELS[level]
	source=cell(data[0][0])
	var index=0
	for route in data[0].split(" "):
		for n in range(1,route.length()):
			var i=cell(route[n-1])
			var j=cell(route[n])
			ports[i]=ports.get(i,0)|(1<<D.find(j-i))
			ports[j]=ports.get(j,0)|(1<<D.find(i-j))
			inlet[j]=i
		var last=cell(route[-1])
		need[last]=int(data[3][index])
		supply+=need[last]
		index+=1
	if SPILLS.has(level+1):
		var spur=SPILLS[level+1]
		var root=cell(spur[0])
		drain=cell(spur[1])
		ports[root]|=1<<D.find(drain-root)
		ports[drain]=1<<D.find(root-drain)
		valves[drain]=true
		solution.append(drain)
	for letter in SPLITS.get(level+1,{}):
		var split=cell(letter)
		var incoming=1<<D.find(inlet[split]-split)
		var first=incoming|(incoming*8)%15
		assert((first|(first*2)%15)==ports[split])
		ports[split]=first
		splits[split]=SPLITS[level+1][letter]
	initial=need.duplicate()
	for c in data[2]: tanks[cell(c)]=0

	for letter in data[1]:
		var valve=cell(letter)
		valves[valve]=false
		solution.append(valve)
	for letter in data[4]:
		var i=cell(letter)
		assert(rotatable(i) and not splits.has(i))
		ports[i]=(ports[i]*8)%15
		solution.append(i)

# Full reference actions from the start of this stage. A spring or tank tap
# sends one pulse, any other tap is a rotation or valve change.
func plan() -> Array:
	var replay=get_script().new(stage)
	var steps=replay.solution.duplicate()
	for i in steps:replay.turn(i)
	var delivered=0
	var flips=replay.splits.duplicate()
	for tick in 80:
		if replay.won():return steps
		for i in flips.keys():
			if delivered==flips[i]:
				steps.append(i)
				replay.turn(i)
				flips.erase(i)
		var origin=replay.primary()
		var path=replay.pulse(origin)
		if path.is_empty() or replay.lost:return []
		steps.append(origin)
		if replay.need.has(path.back()):delivered+=1
	return []

func par():
	return solution.size()+splits.size()

func copy():
	var other=get_script().new()
	other.stage=stage
	for name in ["ports","need","valves","tanks","initial","inlet"]:
		other.set(name,get(name).duplicate())
	other.drain=drain
	other.lost=lost
	other.moves=moves
	other.source=source
	other.splits=splits
	other.solution=solution
	other.supply=supply
	return other

# Prefer releasing water already stored. An explicit tap on a spring or tank
# can always override this recommendation.
func primary():
	var full=-1
	for i in tanks:
		if tanks[i]==0:continue
		if full==-1:full=i
		if trace(i).reason=="plant":return i
	if full!=-1:return full
	return source

# Holding is safe only while the next chain ends at a thirsty flower.
# This dry run never consumes real water or sends a drop to the drain.
func can_run():
	if lost or won():return false
	var probe=copy()
	for step in tanks.size()+1:
		var start=probe.primary()
		var reason=probe.trace(start).reason
		if reason=="plant":return true
		if reason!="tank":return false
		probe.pulse(start)
	return false
