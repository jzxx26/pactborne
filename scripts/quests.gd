extends RefCounted
## Story definitions: steps, places and dialogue. No scene, UI or save code.
## Progress owns the state and enforces the order; this file only describes it.
const COMPLETE = "done"
# "talk" is the conversation that a step's site or place opens.
const PROLOGUE = [
	{"id":"arrive","goal":"Meet Master Ivara at her lodge.","site":"mentor","talk":"arrive"},
	{"id":"spar","goal":"Win a practice bout at the training arena.","site":"arena"},
	{"id":"patrol","goal":"Follow the crying beyond the bridge.","place":"hollow"},
	{"id":"ask","goal":"Ask Maren at the infirmary about the black wound.","site":"heal","talk":"ask"},
	{"id":"moss","goal":"Gather moonmoss along the town side of the river (%d/3).","place":"moss"},
	{"id":"poultice","goal":"Bring the moonmoss to the young serpent.","place":"hollow","talk":"poultice"},
	{"id":"night","goal":"Return to Maren before dark.","site":"heal","talk":"night"},
	{"id":"stones","goal":"Light the waystones: \"Water wakes, the sun calls, the roots answer.\" (%d/3)","place":"stones"},
	{"id":"bloom","goal":"Take the Lanternbloom. Stay out of the guardian's sight, or fight it.","place":"bloom","talk":"bloom"},
	{"id":"brew","goal":"Carry the Lanternbloom to Maren.","site":"heal","talk":"brew"},
	{"id":"heal","goal":"Bring the medicine to the young serpent.","place":"hollow","talk":"heal"},
	{"id":"hatch","goal":"Keep the egg warm."},
	{"id":"assess","goal":"Take your companion to the research lab.","site":"lab","talk":"assess"}
]
## "What the Sentinel Kept": opens once the Sentinel has fallen.
const RUIN = [
	{"id":"tell","goal":"Tell Master Ivara about the Sentinel.","site":"mentor","talk":"tell"},
	{"id":"gate","goal":"Look behind the Sentinel's ring of stones.","place":"gate"},
	{"id":"vault","goal":"Explore the vault beneath the thorns.","place":"gate"},
	{"id":"debrief","goal":"Tell Orrin what you found.","site":"lab","talk":"debrief"}
]
## Chapter Two, "What the River Remembers".
const TIDE = [
	{"id":"call","goal":"Orrin has worked something out. See him at the lab.","site":"lab","talk":"call"},
	{"id":"sluice","goal":"Find the old drain behind the reeds, south of the bridge.","place":"sluice"},
	{"id":"drown","goal":"Explore the hall beneath the river.","place":"sluice"},
	{"id":"ashore","goal":"Tell Orrin what happened under the river.","site":"lab","talk":"ashore"}
]
## Chapter Three, "What the Roots Answer".
const ROOTS = [
	{"id":"scratch","goal":"Something is scratching at Maren's door.","site":"heal","talk":"scratch"},
	{"id":"hill","goal":"Follow the young serpent to the Root Stone.","place":"cave"},
	{"id":"cave","goal":"Find the guardian serpent in the cave by the Root Stone.","place":"cave"},
	{"id":"lamp","goal":"Show Orrin the broken lamp.","site":"lab","talk":"lamp"}
]
## Chapter Four, "What the Bell Counts".
const BELL = [
	{"id":"term","goal":"A bell is ringing. Ask Ivara why.","site":"mentor","talk":"term"},
	{"id":"line","goal":"See Orrin before the trial.","site":"lab","talk":"line"},
	{"id":"yard","goal":"Join the others in the academy yard.","place":"yard","talk":"yard"},
	{"id":"trial","goal":"Go into the Trial Hall with Tova.","place":"hall"},
	{"id":"marks","goal":"Hear the results in the yard.","place":"yard","talk":"results"},
	{"id":"dry","goal":"See whether Orrin is all right.","site":"lab","talk":"dry"}
]
const YARD = Vector2(655,452)
const HALL = Vector2(655,344)
const BENCH = Vector2(548,612)
const BELL_NEEDS = {"b_in":[],"b_plates":["b_in"],"b_arch":["b_plates"],"b_trial":["b_arch"],"b_alone":["b_trial"],"b_vane":["b_alone"],"b_goat":["b_vane"],"b_ram":["b_goat"],
	"b_seen":["b_ram"],"b_awake":["b_seen"],"b_hum":["b_awake"],"b_short":["b_hum"],"b_pell":["b_hum"],"b_wound":["b_pell"],"b_chest":["b_wound"],
	"b_gate":["b_hum"],"b_faced":["b_gate"],"b_proctor":["b_faced"],"b_pass":["b_proctor"]}
const CAVE = Vector2(2324,1812)
const ROOTS_NEEDS = {"e_roots":[],"e_root":["e_roots"],"e_slab":["e_root"],"e_met":["e_slab"],"e_stoneback":["e_met"],"e_awake":["e_stoneback"],"e_quiet":["e_awake"],
	"e_fetch":["e_quiet"],"e_nook":["e_quiet"],"e_coil":["e_nook"],"e_chest":["e_coil"],"e_stone":["e_quiet"],"e_wedge":["e_stone"],
	"e_faced":["e_wedge"],"e_warden":["e_faced"],"e_bit":["e_warden"],"e_rest":["e_bit"]}
# The way the young serpent leads, from Maren's step to the hill.
const LEAD = [Vector2(1010,1150),Vector2(1092,1116),Vector2(1094,950),Vector2(1170,852),Vector2(1510,850),Vector2(1930,842),Vector2(2176,866),Vector2(2166,1120),Vector2(2196,1350),Vector2(2150,1600),Vector2(2160,1800),Vector2(2262,1822)]
const SLUICE = Vector2(1160,1050)
const TIDE_NEEDS = {"t_gate":[],"t_husk":["t_gate"],"t_seal1":["t_husk"],"t_stalker":["t_gate"],"t_seal2":["t_stalker"],"t_chest":["t_gate"],
	"t_awake":["t_seal1","t_seal2"],"t_warden":["t_awake"],"t_stranger":["t_warden"]}
const GATE = Vector2(2768,290)
const VAULT_NEEDS = {"v_gate":[],"v_thorn1":["v_gate"],"v_thorn2":["v_gate"],"v_lit":["v_thorn1"],"v_sentry":["v_lit"],"v_hollow":["v_sentry"],"v_map":["v_hollow"],"v_watch":["v_thorn2"],"v_chest":["v_watch"],"v_camp":["v_thorn1"]}
const HOLLOW = Vector2(1500,1330)
const GLADE = Vector2(2900,1890)
const MOSS = [Vector2(1196,470),Vector2(1190,1240),Vector2(1200,1600)]
# In the order the rhyme gives.
const STONES = [
	{"id":"wave","name":"Wave Stone","desc":"Flowing water is carved here.","at":Vector2(1680,700)},
	{"id":"sun","name":"Sun Stone","desc":"A rising sun is carved here.","at":Vector2(3030,860)},
	{"id":"root","name":"Root Stone","desc":"Tangled roots are carved here.","at":Vector2(2310,1860)}
]
const DAYS = {"stones":2,"bloom":2,"brew":2,"heal":3,"hatch":3,"assess":3}
const DUSK = {"night":.75,"bloom":1.0,"brew":1.0}
const NAMES = {"ivara":"Master Ivara","maren":"Maren","researcher":"Orrin","mother":"Guardian serpent","stranger":"Man in grey","warden":"Hollow Warden","tova":"Tova","osric":"Osric Tallow","pell":"Pell","proctor":"The Proctor"}

static func find(id:String) -> Dictionary:
	for step in PROLOGUE+RUIN+TIDE+ROOTS+BELL:
		if step.id==id: return step
	return {}

static func order(id:String) -> int:
	for i in range(PROLOGUE.size()):
		if PROLOGUE[i].id==id: return i
	return PROLOGUE.size()

static func after(id:String) -> String:
	var i=order(id)+1
	return PROLOGUE[i].id if i<PROLOGUE.size() else COMPLETE

static func after_in(list:Array,id:String) -> String:
	for i in range(list.size()-1):
		if list[i].id==id: return list[i+1].id
	return COMPLETE

static func tide_goal(marks:Dictionary) -> String:
	if marks.get("t_warden",false)==true: return "Someone is here."
	if marks.get("t_awake",false)==true: return "Defeat the Tide Warden. Break its shell with Tide."
	var seals=int(marks.get("t_seal1",false)==true)+int(marks.get("t_seal2",false)==true)
	if seals==2: return "The inner gate is open. Go north."
	return "Wake both seals to open the inner gate (%d/2)." % seals

static func cave_goal(marks:Dictionary) -> String:
	var has=func(key): return marks.get(key,false)==true
	if has.call("e_rest"): return "Get out into the daylight."
	if has.call("e_bit"): return "Give the core back to the Hollow Warden."
	if has.call("e_warden"): return "Someone is behind the fallen rocks."
	if has.call("e_wedge"): return "The gate is down. Go north."
	if has.call("e_stone"): return "Two slabs, two lips. Get {beast} to the wedge behind the gate."
	if has.call("e_quiet"): return "Open the north gate. Stand on a slab, then send {beast} where you can't fit."
	if has.call("e_stoneback"): return "Go to the basin."
	if has.call("e_met"): return "Get past Stoneback to the old basin, in the west."
	if has.call("e_slab"): return "Find the guardian serpent."
	if has.call("e_root"): return "Find a way past the fallen slab."
	return "Clear the way north."

static func hall_goal(marks:Dictionary) -> String:
	var has=func(key): return marks.get(key,false)==true
	if has.call("b_proctor"): return "It has stopped."
	if has.call("b_gate"): return "The north gate is up. Somebody is waiting behind it."
	if has.call("b_hum"): return "Fill both jars at once, to open the north gate."
	if has.call("b_seen"): return "Follow the passage back to the middle of the hall."
	if has.call("b_ram"): return "Wait for Tova."
	if has.call("b_goat"): return "Deal with the goat."
	if has.call("b_vane"): return "Cross to the middle, then call to Tova."
	if has.call("b_alone"): return "Find the way round, in the west."
	if has.call("b_arch"): return "Pass the test on the trial floor."
	if has.call("b_plates"): return "The gate is up. Go north."
	return "Two plates, two people. Ask Tova to stand on one."

## How far along the lead this spot is, and the point at any distance.
static func lead_length() -> float:
	var sum=0.0
	for i in range(LEAD.size()-1): sum+=LEAD[i].distance_to(LEAD[i+1])
	return sum

static func lead_at(distance:float) -> Vector2:
	for i in range(LEAD.size()-1):
		var part=LEAD[i].distance_to(LEAD[i+1])
		if distance<=part: return LEAD[i].lerp(LEAD[i+1],maxf(0.0,distance)/part)
		distance-=part
	return LEAD[-1]

static func lead_near(p:Vector2) -> float:
	var best=INF
	var found=0.0
	var before=0.0
	for i in range(LEAD.size()-1):
		var q=Geometry2D.get_closest_point_to_segment(p,LEAD[i],LEAD[i+1])
		if p.distance_to(q)<best:
			best=p.distance_to(q)
			found=before+LEAD[i].distance_to(q)
		before+=LEAD[i].distance_to(LEAD[i+1])
	return found

static func after_ruin(id:String) -> String:
	for i in range(RUIN.size()-1):
		if RUIN[i].id==id: return RUIN[i+1].id
	return COMPLETE

static func vault_goal(marks:Dictionary) -> String:
	if marks.get("v_map",false)==true: return "Leave the vault and find Orrin."
	if marks.get("v_hollow",false)==true: return "Offer fire to the empty basin."
	if marks.get("v_sentry",false)==true: return "Follow the open passage north."
	if marks.get("v_lit",false)==true: return "Defeat the Vault Sentry."
	if marks.get("v_thorn1",false)==true: return "Keep all three braziers burning at once. The order matters."
	return "Burn a way through the thorns."

static func moss_count(marks:Dictionary) -> int:
	var n=0
	for i in range(MOSS.size()):
		if marks.get("moss%d" % i,false)==true: n+=1
	return n

static func stones_lit(marks:Dictionary) -> int:
	return clampi(int(marks.get("stones",0)),0,STONES.size())

static func goal(id:String,marks:Dictionary) -> String:
	var text:String=find(id).get("goal","")
	if id=="moss": return text % moss_count(marks)
	if id=="stones": return text % stones_lit(marks)
	return text

## Everything the player can use in the world for this step.
static func places(id:String,marks:Dictionary) -> Array[Dictionary]:
	var list:Array[Dictionary]=[]
	match find(id).get("place",""):
		"hollow":
			var fight:bool=id=="patrol" and marks.get("guarded",false)!=true
			list.append({"id":"q_hollow","type":"quest","at":HOLLOW,"name":"A cry for help" if fight else "Young serpent","desc":"A Thornback is circling something small." if fight else "He is watching you.","verb":"Protect" if fight else "Approach","icon":"sword" if fight else "heal"})
		"moss":
			for i in range(MOSS.size()):
				if marks.get("moss%d" % i,false)!=true: list.append({"id":"q_moss%d" % i,"type":"quest","at":MOSS[i],"name":"Moonmoss","desc":"Cool, wet and faintly silver.","verb":"Gather","icon":"pouch"})
		"stones":
			for i in range(stones_lit(marks),STONES.size()):
				var stone=STONES[i]
				list.append({"id":"q_"+stone.id,"type":"quest","at":stone.at,"name":stone.name,"desc":stone.desc,"verb":"Light","icon":"ember"})
		"gate":
			var open:bool=marks.get("v_gate",false)==true
			list.append({"id":"q_gate","type":"quest","at":GATE,"name":"Buried steps" if open else "Wall of dead thorns","desc":"Cold air rises from below." if open else "No blade has ever cut it.","verb":"Go down" if open else "Burn","icon":"door" if open else "ember"})
		"sluice":
			var ajar:bool=marks.get("t_gate",false)==true
			list.append({"id":"q_sluice","type":"quest","at":SLUICE,"name":"Old drain","desc":"Wet air breathes out of it." if ajar else "A low stone door, green with age.","verb":"Go in" if ajar else "Open","icon":"door"})
		"cave":
			var cleared:bool=marks.get("e_roots",false)==true
			list.append({"id":"q_cave","type":"quest","at":CAVE,"name":"Cave mouth" if cleared else "Curtain of dead roots","desc":"Level ground, and daylight a good way in." if cleared else "Only something small could slip through.","verb":"Go in" if cleared else "Look","icon":"door" if cleared else "ember"})
		"yard":
			list.append({"id":"q_yard","type":"quest","at":YARD,"name":"Academy yard","desc":"Ivara has a list." if id=="yard" else "Ivara has a wet list.","verb":"Join","icon":"talk"})
		"hall":
			list.append({"id":"q_hall","type":"quest","at":HALL,"name":"Trial Hall","desc":"Two people in. Two people out.","verb":"Go in","icon":"door"})
		"bloom":
			list.append({"id":"q_bloom","type":"quest","at":GLADE,"name":"Lanternbloom","desc":"It glows like a held breath.","verb":"Take","icon":"pouch"})
	return list

## Who can be found around the academy, and when.
static func academy(step:String,marks:Dictionary,met:bool,over:bool) -> Array[Dictionary]:
	var list:Array[Dictionary]=[]
	if not met:
		list.append({"id":"q_notice","type":"quest","at":Vector2(770,372),"name":"Notice board","desc":"One sheet of paper, a little faded.","verb":"Read","icon":"talk"})
	if marks.get("b_pass",false)==true and step!="marks":
		list.append({"id":"q_hall","type":"quest","at":HALL,"name":"Trial Hall","desc":"Quiet, until the end of the year.","verb":"Go in","icon":"door"})
	if over:
		list.append({"id":"q_tova","type":"quest","at":BENCH,"name":"Tova","desc":"And Pigeon, who is watching {beast}.","verb":"Talk","icon":"talk"})
		list.append({"id":"q_osric","type":"quest","at":Vector2(812,470),"name":"Osric Tallow","desc":"He is studying the sky very hard.","verb":"Talk","icon":"talk"})
		list.append({"id":"q_pell","type":"quest","at":Vector2(510,440),"name":"Pell","desc":"Doorstop is having a walk. It's hard to tell.","verb":"Talk","icon":"talk"})
	return list

const TOVA_CHATS = 5
## Her chats go round in order, and each ends where the player can say what
## they like about the two of them. It never changes anything but her lines.
static func tova_choice(close:bool) -> Array:
	if close: return ["choice",[["Stay until the lamps are lit","b_stay","","She leans against your shoulder and says nothing at all. You've been told that never happens."],["\"I think we were better as friends.\"","b_friend","tova","All right. Thank you for saying it, and not just going quiet at me. Same bench tomorrow?"]]]
	return ["choice",[["\"See you tomorrow, then.\"","b_later","tova","Number four on the list. Bring bread."],["\"I don't come here for the wind.\"","b_love","tova","Oh. I was going to say that. I had a longer one, with more weather in it. Sit down. No, closer. It's a small bench."]]]

# --- The guardian of the glade --------------------------------------------
# It paces and pauses. Its sight reaches ahead, never behind.
const ELDER_FROM = Vector2(2780,1745)
const ELDER_TO = Vector2(3080,1745)
const ELDER_WALK = 5.0
const ELDER_REST = 2.6
const SIGHT = 270.0
const SIGHT_COS = .74
const NOTICE = .75

static func elder(clock:float) -> Dictionary:
	var t=fposmod(clock,2.0*(ELDER_WALK+ELDER_REST))
	var back=t>=ELDER_WALK+ELDER_REST
	if back: t-=ELDER_WALK+ELDER_REST
	var u=clampf(t/ELDER_WALK,0.0,1.0)
	var a=ELDER_TO if back else ELDER_FROM
	var b=ELDER_FROM if back else ELDER_TO
	return {"at":a.lerp(b,u),"face":-1.0 if back else 1.0,"walking":u<1.0}

static func sees(watcher:Dictionary,p:Vector2) -> bool:
	var to=p-watcher.at
	if to.length()<62.0: return true
	return to.length()<SIGHT and to.normalized().x*watcher.face>SIGHT_COS

# --- Dialogue ---------------------------------------------------------------
# [speaker, text]. "" narrates, "you" is the player, "day" is a title card and
# "choice" offers [label, mark, reply speaker, reply]. Choices change what
# people remember, never whether the story continues.
const TALKS = {
	"arrive":[
		["ivara","You're {player}? You're late. Or the bell is early. Either way, stand up straight."],
		["ivara","Everyone in Brackenreach walks with a beast at their side. You have a sword and a borrowed cloak. That's no insult. It's only the place you start from."],
		["you","How do people usually find a companion?"],
		["ivara","Most buy an egg. Some catch something small and hope it grows. But in the good bonds, the beast chooses too. Nobody can sell you that."],
		["ivara","First, learn to stay alive by yourself. Go to the training arena and beat the construct. Guard just before it hits you."]
	],
	"sent":[
		["ivara","Good. You looked before you swung. Most don't."],
		["ivara","Now something real. The night watch heard crying beyond the bridge. Not a person, they say. Something small."],
		["ivara","Go and look. If it's dangerous, come back and tell me. If it's hurt, use your own judgment. I'd like to see what that is."]
	],
	"cry":[
		["","A thin, broken sound comes from the hollow. A young serpent lies curled in the leaves, his side torn open. A Thornback is circling him."],
		["you","Hey! Over here!"]
	],
	"found":[
		["","The Thornback crashes away through the brush. The little serpent tries to crawl under a root, and can't."],
		["you","You're a long way from anyone, aren't you?"],
		["choice",[["Kneel and hold out an open hand","open","","He watches your hand for a long time. Then he rests his chin on your fingers. He weighs almost nothing."],["Put the sword down and wait","wait","","You lay your sword in the leaves and sit. Minutes pass. At last he creeps out and curls against your boot."]]],
		["","The wound is black at the edges, and the scales around it are hot. This is more than a bite."],
		["you","I know someone who can help. Stay hidden. I'll come back. I promise."]
	],
	"ask":[
		["maren","Boots off my clean floor. Who's bleeding? You? No? Then why do you look like that?"],
		["you","There's a young serpent in the Wilds. His wound has gone black."],
		["maren","Black at the edges, hot to the touch? That's thornrot. Thornbacks carry it under their claws. A grown beast shrugs it off. A small one gets about three days."],
		["maren","I can't cure it. But I can teach you a poultice to slow it. Moonmoss draws the heat out. It grows on our side of the river, where the stones stay wet."],
		["maren","Three good clumps. And, {player}? Most people who find a hurt beast out there see a core with nobody guarding it. I'm glad you came here instead."]
	],
	"poultice":[
		["","You press the cool moss to the wound. The young serpent shivers, goes still, and breathes out."],
		["","Then the light changes. Something very large has moved between you and the sun."],
		["mother","Step away from my son."],
		["choice",[["\"I'm not here to hurt him.\"","spoke","mother","So every hunter says. But hunters do not bring moss."],["Step back, hands where she can see them","yielded","mother","You give ground without being asked twice. That is rare in your kind."]]],
		["mother","I hid him here while I searched for a cure. Two days, and I have found nothing that holds the rot. Yet he breathes easier now."],
		["you","The moss only buys him time. Let me find the cure."],
		["mother","A promise. I have outlived a great many of those."],
		["mother","Go, then. I will be here, counting the nights."]
	],
	"night":[
		["maren","You're back, with both arms. How is he?"],
		["you","Better, for now. I met his mother. She's... large."],
		["maren","You met the guardian? There are people here who've searched for her all their lives and only found tracks. Sit down before you fall down."],
		["maren","My teacher kept notebooks on everything that grows out there. I'll go through them tonight. You sleep."],
		["day","Day 2","It rained before dawn. Maren's lamp never went out."],
		["maren","Found it. Lanternbloom. It cures thornrot down to the root. My teacher saw it once in her whole life."],
		["maren","It only opens while the three old waystones in the Wilds are burning. She wrote down how to wake them: \"Water wakes, the sun calls, the roots answer.\""],
		["you","So the order matters."],
		["maren","With old things, it always does. And be careful in that glade. She wrote \"it has a guardian\", and underlined it three times."]
	],
	"lit":[
		["","The third stone catches. Off to the east, where the forest is thickest, a pale light climbs between the trees."],
		["you","The Lanternbloom. And something heavy, walking up and down beside it. If I stay behind it, it might never know I was there."]
	],
	"bloom":[
		["","The flower is warm, like a hand. Its light goes on shining through your fingers."],
		["you","Hold on, little one. I've got it."]
	],
	"brew":[
		["maren","Is that... Put it on the table. Gently. I've copied her drawing a hundred times, and I had the petals wrong."],
		["maren","It has to steep until morning. Nothing we do will hurry it, so go and lie down."],
		["day","Day 3","The medicine cooled at sunrise, the colour of honey."],
		["maren","All of it, slowly. And tell him he's been a very good patient, for someone I've never met."]
	],
	"heal":[
		["","The young serpent drinks. For a while nothing happens. The whole forest seems to hold still with you."],
		["","Then the black edge fades to grey, and the grey to new scales. He lifts his head. He slides one wobbling circle around your boots, and then another."],
		["mother","He is well."],
		["mother","You said you would come back, and you came back.{memory}"],
		["mother","I have kept something for a long time. I found it in a chamber beneath the old stones, where no element reaches. No fire, no water, no breath of wind. Only this, waiting."],
		["you","An egg?"],
		["mother","I do not know what will come of it. Perhaps nothing remarkable. I have hidden it from those who would want a weapon. You never once asked what my son was worth."],
		["mother","It is not payment. Refuse it, and I will still be grateful."],
		["you","I'll look after it. Whatever it turns out to be."]
	],
	"assess":[
		["researcher","Orrin, research. Set {beast} on the plate, please. Don't worry. It only hums."],
		["researcher","Rank F. Perfectly normal for a hatchling. Affinity... hm. One moment."],
		["researcher","Serpents are Earth. Always. But there's no Earth here. There's nothing here at all. I've run it three times."],
		["","Someone waiting in line laughs. \"Three days in the woods, for a garden snake?\""],
		["choice",[["\"{beast} has nothing to prove.\"","proud","researcher","No. I don't believe so either."],["Say nothing, and pick {beast} up","quiet","","{beast} winds twice around your wrist, and holds on."]]],
		["researcher","The form only has boxes for the elements. I'm going to write \"unclassified\". Not \"none\". There's a difference, and I would like to know what it is."],
		["researcher","If you ever find a Fire core, bring it to me. I have a theory. It may be a bad one."],
		["day","The Serpent's Debt","{beast} has no power at all, and you have a great deal to learn. You begin together."]
	],
	"theory":[
		["researcher","You found one! A Fire core, still warm. Set it down there. No, not near the papers."],
		["researcher","I told you I had a theory. Here it is. Every beast hatches like a cup that's already full. Earth, Water, Fire. There's no space to pour in anything else."],
		["researcher","{beast}'s cup is empty. Everyone who reads that writes \"nothing\". I think it means \"room\"."],
		["you","You think {beast} could learn Fire?"],
		["researcher","I think {beast} could be offered it. I've read all I need from this core, so keep it. Bring me two, and a bond strong enough that {beast} trusts you when things get hot."],
		["researcher","And win something out there together first. I'd like both of you steady on your feet before I set fire to anything."]
	],
	"trial":[
		["researcher","Two cores, one plate, one very brave snake. I've moved everything that burns. Twice."],
		["researcher","When the cores open, the fire looks for somewhere to go. If {beast} wants it, it goes in. If not, it goes out. Nobody can force this part. Not me, and not you."],
		["","{beast} looks at the two cores, and then at you."],
		["choice",[["Rest your hand beside {beast}","beside","","{beast} leans against your palm, and doesn't look away from the light."],["\"Only if you want to.\"","asked","","{beast} is still for a moment. Then, slowly, {beast} slides onto the plate alone."]]],
		["researcher","Opening them now. Whatever you two are thinking, keep thinking it."]
	],
	"ember":[
		["","{beast} coughs. A spark the size of a fingernail lands on Orrin's notes, and they catch."],
		["researcher","My notes! No, leave them, leave them. Look at {beast}! Is that... were there two heads this morning? I'd have written down two heads."],
		["researcher","A serpent with Fire. There isn't a book in this building that says that can happen. It worked. My terrible theory worked!"],
		["researcher","{trust} Somebody write that down. Not me. My notes are on fire."],
		["researcher","It's a small flame, so be patient with it. Practise together. When it stops growing, bring me more Fire cores and we'll make room for more."],
		["you","If there was room for Fire..."],
		["researcher","...then there may be room for something else. Yes. I haven't slept since I thought of it."],
		["researcher","Keep this between us for now, would you? Not everyone who hears \"empty core\" will be as happy for {beast} as I am."]
	],
	"tell":[
		["ivara","Don't tell me. I heard it from here. So did half the valley."],
		["ivara","You're both standing. Good. Sit down anyway."],
		["you","It never left that ring of stones. Not once, not even when it was losing."],
		["ivara","I've watched that thing for forty years, and it has never taken one step past them. I used to think it was only stubborn."],
		["ivara","But nothing stands in one spot for that long unless it's standing in front of something. Go back. Look behind it."],
		["you","There's nothing there but a wall of dead thorns."],
		["ivara","Steel won't touch those. I tried, when I was young and knew everything. But you have something I didn't."]
	],
	"burned":[
		["","{beast} breathes in. The thorns have been dry for longer than the town has had a name. They go up all at once."],
		["","Behind them, steps lead down into the dark. The air that rises is cold, and perfectly still."]
	],
	"enter":[
		["","The walls are cut so cleanly that the joints barely show. Nobody in Brackenreach builds like this."],
		["you","Stay close, {beast}. You're the only light we've got."]
	],
	"mural1":[
		["","A carving. People in long robes tip jars over a row of sleeping beasts. Fire pours from one jar, water from the next. Others are too worn to name."],
		["","The last beast in the row is a serpent. Nobody is pouring anything over it. They have all stepped back, as if to give it room."]
	],
	"mural2":[
		["","The same serpent, coiled around a door. A stone beast stands in front of it, looking outward."],
		["you","So the Sentinel wasn't keeping something in. It was keeping people out."]
	],
	"camp":[
		["","A bedroll, a cold lamp, and a crate with the maker's mark scraped off. The boot prints around it are weeks old, not years."],
		["","The crate is full of cores, but they are black, and as light as eggshell. Something has been drawn out of them."],
		["you","The thorns were never cut. So how did they get in here?"],
		["choice",[["Take one for Orrin","took","","It weighs nothing. {beast} won't go near the hand that is holding it."],["Leave them where they are","left","","You wipe your hands on your cloak, though they are clean. {beast} seems relieved."]]]
	],
	"waking":[
		["","All three flames stand up straight. The draught stops."],
		["","By the far door, a stone beast you had taken for a statue opens two blue eyes."]
	],
	"hollow":[
		["","A Thornback is lying against the basin, or what's left of one. Its eyes are open. There is nothing behind them."],
		["you","Its core is gone. Somebody took it... and it's still breathing."],
		["","It gets up."]
	],
	"map":[
		["","{beast} lowers both heads and breathes into the basin. The fire doesn't settle. It runs."],
		["","Lines of flame race across the floor and up the wall, over a great carved serpent with more heads than you can count."],
		["","It's a map. This room is one small mark on it. There are many others, with a thin line tying each to the next."],
		["you","That's the bridge. That's the river... and there's one right underneath it."],
		["","One mark has no line at all. It has been carved apart from the others, with a small round shape inside it."],
		["you","An egg. {beast}, I think that's where she found you."],
		["","{beast} looks at it for a long time. The nearest line runs from the fire under your feet to the river. There, the stone is wet."]
	],
	"call":[
		["researcher","I've worked out how you'll breathe down there! You won't. You'd drown. I did the sums four times."],
		["researcher","So I asked Maren about the river instead, and she said, \"Do you mean the old drain?\" There's a door, {player}. It's been behind the reeds this whole time."],
		["researcher","If the first room belonged to Fire, this one should belong to Water. Every beast in that carving was given one thing. I think {beast} has room for two."],
		["you","And if somebody's already down there?"],
		["researcher","Then be very polite, and very quick. Oh, and don't fight water with fire. I tried it once. I own one fewer kettle."]
	],
	"open_drain":[
		["","Behind the reeds is a low stone door, green with age. It should have rusted shut. Somebody has oiled the hinges."]
	],
	"enter_tide":[
		["","Water everywhere: dripping, running, breathing in the dark. Old wheels stand beside the channels, made to raise the river and let it go."],
		["","{beast} tastes the air and pulls both heads back."],
		["you","I know. Me neither. We'll be quick."]
	],
	"basin":[
		["","The water in this basin is perfectly still. It doesn't show your face. It shows {beast}'s."],
		["you","You don't have to do this. We can just go home."],
		["choice",[["Say nothing, and wait","waited","","{beast} looks at you, and then at the water. A long moment passes. Then both heads lean down to drink."],["\"I'm right here.\"","here","","{beast} presses against your side, just for a moment. Then both heads go under."]]]
	],
	"words":[
		["","Silence. Then, somewhere just behind your own thoughts, somebody else is thinking."],
		["beast","Wet."],
		["you","...{beast}?"],
		["beast","You can hear me! You never hear me. I've been saying things the whole time."],
		["you","What kind of things?"],
		["beast","Hungry. Mostly hungry. Also, your boots smell."],
		["beast","{kindness}"],
		["you","What was it like, before?"],
		["beast","Like shouting in a house with no doors. Now there's a door. It's you."],
		["beast","There's something big behind us. It's been there for a while. I thought you knew."]
	],
	"grey":[
		["","The Warden sinks, and the water lets it go. From the far side of the room comes the sound of one person clapping."],
		["stranger","Two. It has taken in two, and it's still one animal. Do you know how many we've ruined, trying for that?"],
		["you","You're the one who's been emptying cores."],
		["stranger","I'm one of the ones who does it tidily. That Thornback under the thorns was somebody else's work. I'd apologise to it, but it wouldn't notice."],
		["beast","He smells like the black ones. I don't like him."],
		["choice",[["\"Stay away from {beast}.\"","warned","stranger","Of course. It's what I'd say too, if it were mine."],["\"What do you want?\"","asked_why","stranger","What everybody wants. For the right beast to end up in the right hands. We'd only disagree about whose."]]],
		["stranger","Keep it fed. Keep it growing. We're all so interested to see what comes third."],
		["","His lamp goes out. When {beast} lights the room again, there is one wet footprint, and nobody standing in it."],
		["beast","Next time I'm going to bite him."]
	],
	"ashore":[
		["researcher","It talks? To you? In words? What did it say first? This is history, so be exact."],
		["you","\"Wet.\""],
		["researcher","...I'll write down something grander."],
		["beast","Tell him his hair looks like a nest. A good nest."],
		["you","{beast} likes your hair."],
		["researcher","Oh! Well. Thank you. Now, the man in grey. He isn't looking for the rooms, is he? He's waiting for {beast} to finish them for him."],
		["beast","What's a hollow one? He said it wouldn't notice."],
		["you","It's a beast with nothing left inside."],
		["beast","I had nothing inside."],
		["you","No. You had room. Nobody took anything from you, and nobody is going to."],
		["beast","Okay."],
		["beast","I'm still hungry."],
		["day","What the River Remembers","Two rooms are awake. The map beneath the thorns shows many more."]
	],
	"scratch":[
		["maren","There's a snake on my step, {player}. He's ruined the paint. I think he's asking for you."],
		["","The young serpent looks up. He is longer than he was, and there isn't a mark on him. He puts his chin on your boot and leaves it there."],
		["beast","That's the one who got better. You told me about him."],
		["maren","He's been there since dawn. Fish, milk, my good stew. He won't eat, and he won't leave."],
		["you","Where's your mother?"],
		["beast","He says she went in and didn't come out. He doesn't say it in words. He says it in worried."],
		["choice",[["\"We're going. Now.\"","e_now","maren","Then take the bandages. No, all of them. Go on."],["\"Show us where.\"","e_show","","He is off the step before you finish the sentence. At the corner he stops, and looks back to see if you're coming."]]],
		["maren","That serpent has kept out of everybody's way for longer than I've been alive. If she's in trouble, it's real trouble. Be careful, all three of you."]
	],
	"root_stone":[
		["","The Root Stone stands at the foot of a low, rocky hill. Behind it is a cave, closed off by a curtain of dead roots. The young serpent slips between two of them and looks out at you."],
		["you","\"Water wakes, the sun calls, the roots answer.\" Maren's teacher thought that was about a flower."],
		["beast","It's about me, isn't it?"],
		["you","I think it might be."],
		["beast","It could have just said."],
		["you","Can you manage the roots? Only the dead ones."],
		["beast","They're all dead ones. I'll be polite."]
	],
	"enter_cave":[
		["","No steps, no door. The ground goes straight in, packed earth and loose stone, and the daylight goes in with you. It smells of rain."],
		["beast","Nobody built this."],
		["you","No. But look at the walls."],
		["","Grooves run along the rock at the height of your chest, worn smooth. Something very large has been going in and out of here for a very long time."],
		["beast","There's a grumpy one up ahead. It has roots in it."]
	],
	"wedge":[
		["","A slab of the roof has come down across the way. Beside it there is a crack, about as wide as your hand."],
		["","The young serpent looks at it, breathes out, and pours himself in."],
		["beast","He fits. I don't fit. I'm not upset."],
		["you","Can he see what's holding it up?"],
		["","Something scrapes on the far side. A stone pops loose. The slab leans, thinks about it, and lies down flat."],
		["beast","He says it was easy. He's showing off."]
	],
	"holding":[
		["","The guardian serpent is wound around a cracked column of rock in the middle of the cave. Whenever she breathes, grit runs down it."],
		["mother","You again. You do keep coming back."],
		["mother","{came}"],
		["you","Are you hurt?"],
		["mother","I am holding up the roof. If I let go, it comes down."],
		["mother","One of my line has guarded this cave since before your town had walls. She stopped answering me. I came in to shout at her. She did not know my voice."],
		["you","Let go, and we'll run."],
		["mother","She is still under it."],
		["","Past the column, a great slab has been dropped across the way north. A wedge of rock holds it there, deep in a crack no wider than two fingers."],
		["mother","There is a basin to the west, with something bad-tempered asleep in front of it. What it holds would let your small one be smaller still. But ask first. Nobody should take in a thing like that because I am tired."]
	],
	"offer":[
		["","The basin is dry. A man in grey is sitting on the edge of it, dusting off his coat. The lamp beside him glows brown and gold."],
		["stranger","Before you ask, it wasn't me. A colleague of mine was in a hurry. I'm only here so it isn't wasted."],
		["you","That's her core. The guard's."],
		["stranger","Hundreds of years of Earth, already out of the shell. Why use up that little one you're carrying?"],
		["beast","That's hers."],
		["stranger","Has it started talking to you yet? Ours did, at two. At three they all went quiet. I've always wondered if yours would."],
		["choice",[["\"We don't have to do this today.\"","e_today","beast","I know. You always say that. That's why I can."],["\"What do you mean, quiet?\"","e_asked","stranger","I mean I sat up with them. I asked how they were, and wrote down the answers, until there weren't any."]]],
		["beast","Everybody else got this one for free. I want to see what it's like."],
		["","{beast} goes past the lamp without looking at it, to the core the two of you won together."]
	],
	"quiet":[
		["","The light sinks into the black scales and stays there. Under your feet, something that has always been a little loose isn't loose any more."],
		["you","{beast}? What's it like?"],
		["","{beast} looks at you."],
		["you","Say something. Say you're hungry."],
		["","Nothing. It's like calling into a house and hearing only the house."],
		["stranger","Ah."],
		["","He writes it down. He doesn't look pleased. Then he picks up his lamp and walks on, by some way through the rocks that you can't see."],
		["you","That's all right. We'll keep going. I'll do the talking."],
		["","{beast} draws in, smaller and smaller, until you could close your hand around all of it. Then {beast} waits, for you to say where."]
	],
	"left":[
		["you","There should be a loose rock on your left. If you can hear me."],
		["","Nobody answers. The rock moves."]
	],
	"gate":[
		["","The wedge comes out. The whole slab drops into the floor, with a noise you feel in your teeth."],
		["you","That was you. That was all you."],
		["","{beast} comes back along the wall and sits on your boot. That's the only answer there is."]
	],
	"facing":[
		["","She has the guardian serpent's shape, and twice the size. Her eyes are open, with nothing behind them."],
		["","{beast} has stopped moving."],
		["you","{beast}, look at me. You had room. She was robbed. It isn't the same thing."],
		["","{beast} looks at you for a long moment. Then the floor begins to shake."]
	],
	"bit":[
		["","She goes still. She isn't dead. She has only stopped, the way a clock stops."],
		["","On the far side of the fallen rocks, a brown and gold light is moving away. You can see him between the stones. You can't get to him."],
		["stranger","Thank you. She would have followed me home."],
		["you","That's hers! Give it back!"],
		["","You look down. {beast} isn't beside you. At the foot of the rocks there is a crack, two fingers wide."],
		["","Somebody yelps. Glass breaks."],
		["beast","Bit him."],
		["you","...{beast}?"],
		["beast","I said I would."],
		["you","You stopped talking. I thought you were gone."],
		["beast","It's heavy, Earth. I was holding it. I can't hold it and talk. I can now."],
		["beast","{held}"],
		["beast","He tastes like coins."],
		["","He got away. He left a broken lamp, one glove, and a core the colour of turned earth, still warm."]
	],
	"give":[
		["","You carry the core to her, and set it down where her breath should be. For one breath, she is herself again."],
		["warden","You are late, little one."],
		["","The answer comes from the other end of the cave, from somebody who can't let go of a column."],
		["mother","I am. I'm here now."],
		["warden","Are they awake?"],
		["mother","Not all of them."],
		["warden","Good. Then I can put my head down."],
		["","She lays it on her own coils, and then she is stone. It happens slowly, from the tail up. It doesn't look as if it hurts."],
		["","Behind you, the column cracks from top to bottom."]
	],
	"roof":[
		["mother","That is the roof. Out. All of you, out!"],
		["","She can't hold it by herself any more. You can see that, and so can {beast}."],
		["beast","Everybody go. I'm doing something."],
		["","{beast} stops being small, and then doesn't stop. Black coils fill the cave from wall to wall, until the roof is lying on {beast}'s back."],
		["beast","I'm big now. I don't like it. My tail is outside."],
		["you","Can you hold it?"],
		["beast","For a bit. Run faster."],
		["","You run for the daylight. The guardian serpent pushes her son ahead of her. Behind you, the hill sits down."]
	],
	"outside":[
		["","Out on the grass, everybody counts everybody. Then a snake comes out of the dust, black and ordinary-sized."],
		["beast","I was big. Did you see? Did everyone see?"],
		["you","Everyone saw."],
		["mother","She kept that cave alone. I should have come sooner, and I will think about that for a long time."],
		["mother","She taught me one thing about our duty. You have woken three of the rooms, so you should have it too."],
		["mother","We were not set here to protect the rooms from thieves. We were set here so that nobody would ever wake them all."],
		["you","What happens if somebody does?"],
		["mother","She did not know. She only knew that the ones who told her were afraid."],
		["beast","I've had three."],
		["you","I know. We'll decide about the next one together. We'll decide if there is a next one."],
		["mother","Then you are already more careful than whoever came for her. Go home, {player}. My son is going to sleep for a week."]
	],
	"lamp":[
		["researcher","You brought me a lamp! It's broken. You brought me a broken lamp. Sit down, and start from the snake on the step."],
		["","Orrin turns it over. The crate in the vault had its maker's mark scraped off. This one doesn't."],
		["researcher","I know this stamp. It's on the street lamps. It's on my lamp."],
		["you","Then who makes them?"],
		["researcher","I don't know. I've lit that thing every night for eleven years, and I never once turned it over."],
		["researcher","And he said his others went quiet at three. They went quiet, and they stayed quiet. I think nobody was waiting for them to come back."],
		["beast","You kept talking to me. It was mostly about rocks."],
		["you","It's what there was."],
		["researcher","Nobody was ever meant to wake them all. Then before anyone looks for a fourth, I'd like to know what is burning in there."],
		["beast","That lamp is looking at us."],
		["day","What the Roots Answer","Three rooms are awake. Tonight, every lamp in Brackenreach looks a little different."]
	],
	"debrief":[
		["researcher","Slowly. Start again from \"the floor caught fire\"."],
		["researcher","Rooms under the whole valley, all joined together. And a guard that stood outside until it had forgotten why. Oh, I'm never going to sleep again."],
		["researcher","{husk}"],
		["researcher","{hollow}"],
		["researcher","Say nothing in town. If somebody else is looking for these rooms, I'd rather they didn't know that we are too."],
		["you","The nearest one is under the river."],
		["researcher","Water. Fire and water, in one small snake. I'd call that impossible, but I said that last time, and lost my notes."],
		["researcher","Give me time to work out how you'll breathe down there. And, {player}? Whoever carved that map wanted it to be followed. Let's find out why before we follow it too far."],
		["day","What the Sentinel Kept","The river has always been there. Tonight it sounds as if it's waiting."]
	],
	"term":[
		["","Somewhere above the rooftops, a bell is ringing. You have been in Brackenreach all this time, and you have never heard it."],
		["ivara","There. Now it's on time. I told you it was early."],
		["you","I thought that bell was broken."],
		["ivara","It was resting. So was the academy. The long recess ended this morning, and the students are back. You never asked me what the big shuttered hall by the fountain was."],
		["you","I thought somebody would tell me."],
		["ivara","I'm telling you. Anyone who walks with a beast and wants work on a road or a wall sits the trial. I take nobody under eighteen. I have enough to carry."],
		["ivara","Today is only the mock trial. It counts for nothing, so they'll all behave as if it counts for everything. Two people go in. Two people come out. Nobody goes alone."],
		["ivara","The town thinks the Sentinel fell over. I told them so. It was old, and there had been a lot of rain. I'd like to go on telling them that."],
		["choice",[["\"It was very old.\"","b_old","ivara","Good. You lie like a fence post, but you lie in the right direction."],["\"Why tell them that?\"","b_why","ivara","Because people leave a small snake alone. They don't leave a big one alone. Ask anything that was ever big."]]],
		["ivara","On paper, {beast} is still F rank. Look ordinary in there. Both of you."],
		["beast","I'm very ordinary. I have two heads about it."],
		["ivara","See Orrin before you go. He has been asking people about lamps, and he has been asking loudly."]
	],
	"line":[
		["researcher","Shut the door, would you? There's a draught. Also, it's a secret."],
		["researcher","I asked the Compact's office who makes the street lamps. Very politely. A man behind a desk asked me, very politely, how to spell my name."],
		["you","What did you say?"],
		["researcher","I spelled it! I panicked! Then I walked home past forty-one lamps. I've never counted them before."],
		["researcher","But never mind me. Your trial. That hall is older than the academy. They built the school around it, because it already had benches. And there's copper in it. It runs from the bell, down through the roof, and straight into the floor."],
		["you","You think it's one of the rooms."],
		["researcher","I think it's the fourth one. I think people have been sitting exams in it for two hundred years."],
		["beast","I don't want a fourth one today."],
		["you","Then we won't. We go in, we pass, and we come out."],
		["researcher","I like that plan. I'd like it even more with somebody listening. There's an old speaking tube from the bell tower to the floor of the hall. I'll be at the top of it, with a flask."],
		["beast","There's a storm coming. He's going to sit next to a big metal bell."],
		["researcher","I know there's a storm coming. I've thought about the storm, and the bell, and I've decided to stop thinking about them."]
	],
	"yard":[
		["","The shutters are down. The yard is full of people who already know each other, and the clouds are piling up behind the bell tower."],
		["ivara","Pairs. I've made them for you, so nobody has to be brave about it."],
		["osric","That's the one from the night watch. The one with the snake."],
		["osric","It grew a second head, and the office still wrote F. Two heads, and nothing in either of them."],
		["","A few people laugh. It's the sort of laugh that looks around first, to see who else is laughing."],
		["choice",[["\"Did you practise that?\"","b_quip","osric","I don't need to practise. Osric Tallow. It'll be on the board, above yours."],["Say nothing. {beast} yawns, twice","b_yawn","osric","Osric Tallow. You'll want to remember it. It'll be on the board, above yours."]]],
		["beast","There's lots in them. One of them has a song."],
		["ivara","Tallow, you're with Pell. You go first, since you're already warm."],
		["pell","Hello. This is Doorstop. He's a tortoise. I'm sorry about all of that."],
		["ivara","{player}, you're with Selwick."],
		["tova","Tova. And this is Pigeon."],
		["","There's a kestrel on her arm. It is looking at {beast} the way you'd look at a loose bootlace."],
		["you","Pigeon?"],
		["tova","He's a kestrel. I was six."],
		["beast","I like her."],
		["tova","People say he's too small, and I talk too much. So when she read your name out, I thought: good. Somebody else with something to prove."],
		["you","I don't have anything to prove."],
		["tova","Then you can borrow mine. Come on. It's starting to rain."]
	],
	"enter_hall":[
		["","The doors close, and the noise of the yard goes out like a candle. Grey light comes down through a glass roof. Everything is slate and old copper, and all of it smells like a coin."],
		["tova","No teachers. No lanterns. Just a hall that knows when you've got something right. My cousin cried in here."],
		["beast","It's humming."],
		["you","Can you hear that? The humming?"],
		["tova","That's the rain. I think that's the rain."],
		["tova","First gate. Two plates, and it only listens when there's somebody on both. Tell me which one you want me on. I'm good at standing."]
	],
	"arch":[
		["","A stone arch stands across the way, with copper set into it and a small bell at the top. Pigeon flies through first. It rings, once, as clear as a glass."],
		["tova","That's the count. It rings once for every power your beast carries. He has Air, so it's one. Everybody gets one."],
		["","You walk through, with {beast} around your shoulders. For a moment, nothing happens at all."],
		["","Then it rings. And again. And again. Right over the roof the storm breaks, and the thunder rolls across the top of everything."],
		["tova","Thunder."],
		["you","Thunder."],
		["tova","Three times. In the same note."],
		["beast","I was trying so hard to be ordinary."],
		["","Out on the trial floor, something built of timber and stone gets up onto its feet."],
		["tova","That one's supposed to happen! That's the test! Guard just as it hits you, and Pigeon will do the rest!"]
	],
	"alone":[
		["","Somebody is running. Osric Tallow comes down from the north passage with a silver lynx at his heels. The gate drops shut behind them."],
		["osric","It's broken. The doors are moving by themselves. Get out of my way."],
		["you","Where's Pell?"],
		["osric","Behind me. I told him to keep up."],
		["","There's nobody behind him. There's only the gate."],
		["tova","You're supposed to come out with two."],
		["osric","It's a mock trial. It doesn't count."],
		["","He goes. The lynx stops under the arch and looks back. Then it goes too."],
		["tova","So that way's shut. There's another way round on the west side. I've seen the drawing. I didn't like the drawing."]
	],
	"vane":[
		["","The floor ends. It isn't broken. It was built to end. Far below, rain is falling into black water."],
		["","Two short bridges hang over the drop, on copper wheels. Between them stands a wind vane, in a room with no wind."],
		["tova","Right. Pigeon? Go and be some weather."],
		["","The kestrel drops off her arm and beats the vane round. With a long rattle, the near bridge slides out. Somewhere past it, the far one slides in."],
		["tova","While he keeps it turning, you can get to the middle. When he stops, you can get from the middle to the other side."],
		["you","And he only does it for you. So you have to stay here."],
		["tova","So you'd better come back round and get me. Shout when you want him to stop."]
	],
	"goat":[
		["","Somebody lives up here. There's a great heap of straw, and half a bench, and most of a coat."],
		["tova","It's only the goat! Everybody knows about the goat! It lives on the steeple!"],
		["","It lifts its head. It's a ram, as big as a hay cart. Its wool is standing on end, and small blue sparks are climbing around its horns."],
		["you","That is not a goat!"],
		["beast","She can see us from over there. If I do things, she'll see all of them."],
		["you","I know. Do them anyway."]
	],
	"seen":[
		["","The ram sits down. It looks surprised, and then thoughtful. It coughs, like an old man in church, and something rolls out across the floor: violet, and white at the edges, and humming."],
		["","It isn't the ram's own core. It's what you get, perhaps, after two hundred years of licking a lightning rod. The ram turns round in its straw three times, and goes back to sleep."],
		["","Wheels rattle. Tova comes across both bridges without once looking down."],
		["tova","That was fire."],
		["you","Yes."],
		["tova","Then that was water. Then you were a rock for a bit."],
		["beast","That was me. All of that was me."],
		["tova","When he said that thing in the yard, I felt sorry for {beast}. I'd like to take that back, please. All of it."],
		["choice",[["\"Can you keep it to yourself?\"","b_keep","tova","I've been keeping it since the arch. It was thunder. I was there."],["\"You should know what you're standing next to.\"","b_know","tova","I can see what I'm standing next to. It's about this long, and it's trying to eat my bootlace."]]],
		["tova","Just one question. Is somebody looking for you, because of it?"],
		["you","Yes."],
		["tova","All right. Then I didn't see anything, and I'm still coming with you."]
	],
	"doors":[
		["","A round room, with a pit in the middle. High above it, in the dark, hangs the bell. Copper runs down every wall and across the floor to the edge of the pit, and all of it is trembling."],
		["","Behind you a gate comes down. The one in front of you already has."],
		["researcher","Hello? Is this the right end? It's Orrin. I'm very wet."],
		["you","Orrin! The doors just shut!"],
		["researcher","Yes, I think I can see why! It's been struck four times, and it hasn't let any of it go. It's all still in the walls."],
		["tova","Who's Orrin?"],
		["you","He's in the bell tower."],
		["tova","Why is he in the bell tower?"],
		["researcher","I've been asking myself that! Listen. When the walls are full, it'll go to ground, through whatever is standing on the floor. I'd get off the floor, if there were anything else."],
		["beast","It only wants somewhere to go."],
		["you","We said not today."],
		["beast","We said we'd decide together. So I'm asking. Can I?"],
		["choice",[["\"Only if you want it. Not because we're stuck.\"","b_want","beast","I want it a bit because we're stuck. Mostly because it's been shouting for so long, and nobody ever said \"come in\"."],["\"I'll be right here. I'll talk the whole time.\"","b_talk","beast","Not about rocks, please."]]],
		["","You set the ram's core down on the edge of the pit. {beast} doesn't wait for it to open."]
	],
	"humming":[
		["","Every light in the room goes out. Then one comes back, and it's {beast}."],
		["beast","Hello. Hello hello hello. I can hear the bell thinking. I can hear your knees. Why does everybody stop between words?"],
		["you","{beast}? You're talking very fast."],
		["beast","No. You're all very slow. It's fine. I'll wait. I'm waiting. I've finished waiting."],
		["tova","Is {beast} saying something? That tongue's going like a bee."],
		["you","{beast} says we're slow."],
		["tova","I've had that from teachers."],
		["beast","Oh. It's settling down. That's nicer. Hello."],
		["beast","{mine}"],
		["researcher","It's gone dark up here! Is that good? Will somebody please tell me if that's good?"],
		["you","It's good!"],
		["researcher","Then the gates will want feeding. The copper in the floor goes to two jars, by the north door. Give them a little at a time. They don't hold it for long."],
		["beast","I can do a little one. Watch."]
	],
	"pell":[
		["","The gate goes up. It doesn't have far to go. There's a tortoise underneath it."],
		["pell","Oh, good. Hello. Is it finished?"],
		["you","How long have you been standing there?"],
		["pell","Since it came down. Doorstop got his shell in the way, so it couldn't shut. I didn't like to leave him holding it by himself."],
		["tova","Osric told us you were right behind him."],
		["pell","Did he? Well. I was, for a bit."],
		["pell","There's another of those big ones back there, in front of a chest. It hasn't moved. I thought, if I were a chest, I'd want to be left alone."]
	],
	"count":[
		["","At the end of the hall there's a high seat for the examiner. What's in it isn't sitting."],
		["tova","That's only the Proctor. It gives you your slip. My cousin said it just nods!"],
		["","It has no face. It has a bell, where a face would be. It turns toward {beast}, and the bell rings, though nothing has touched it."],
		["proctor","One."],
		["proctor","Two."],
		["proctor","Three."],
		["","It waits. You can feel the waiting in your teeth."],
		["proctor","Four."],
		["beast","It isn't angry. It was told to do something a long time ago, if somebody came in with too many."],
		["tova","It's counting out loud! One blow, then two, then three! I don't know what four is!"],
		["you","I think I do. {beast}, when it starts to hum, be quick."]
	],
	"pass":[
		["","The Proctor stops. It lifts its rod one more time. Then it sets it down, quite gently."],
		["proctor","Four."],
		["","The bell tilts, as if it's checking that against something very old."],
		["proctor","Not nine."],
		["","It steps aside. All over the hall, gates go up. In the arm of the examiner's seat, a little drawer slides open, and there's a slip of paper in it, already stamped."],
		["proctor","Pass."],
		["tova","Not nine? What happens at nine?"],
		["beast","It would have stopped me. It would have tried. That's what it's for. The exams were just something it did while it was waiting."],
		["tova","What did {beast} say?"],
		["you","That we passed."]
	],
	"results":[
		["","You come out under the arch, and it rings. One, for Pigeon. Then four more. There's no thunder this time."],
		["","It's still raining. Nobody in the yard has gone home. Ivara is holding a wet list, and she talks straight over the last note."],
		["ivara","Tallow. First out, and out alone. That isn't a pass. That's a walk."],
		["osric","The hall was broken! You can't mark me on a broken hall!"],
		["pell","{pell}"],
		["ivara","Selwick and {player}. Two in, two out. Pass. I'm told the kestrel was magnificent."],
		["pell","He was. There was a lot of light, and then there was the bird."],
		["osric","So that's how it's done. You bring a garden snake, and let somebody else's bird do the work."],
		["choice",[["\"He did most of it.\"","b_modest","tova","He's very shy about it. Look at him. He's furious."],["Say nothing, and scratch Pigeon's head","b_scratch","","Pigeon allows it. He looks at {beast} the whole time, to make sure {beast} is watching."]]],
		["","The lynx has gone to sit beside Pell. Osric has to click his fingers twice before it gets up."],
		["ivara","{player}. A word. Selwick is good, and so is her bird. He isn't that good."],
		["ivara","I'll tell them it was the thunder."]
	],
	"dry":[
		["researcher","I was not struck. I'd like that written down first. I was next to it, and it was struck, four times."],
		["","He's wearing two blankets and holding a cup in both hands. Tova has followed you in. She is looking at the burnt patch on the ceiling."],
		["researcher","You're the one who asked why I was in the tower. Come in, sit down. You're part of this now. I'm so sorry. There are biscuits."],
		["tova","I said I didn't see anything. I never said I'd stop asking."],
		["you","It counted us. It said \"Four.\" And then it said, \"Not nine.\""],
		["researcher","Nine. So there are nine. And somebody left a guard, to see that nobody ever brought all nine in through one door."],
		["researcher","The serpent told you nobody was ever meant to wake them all. I thought that was a warning. It wasn't. It was an order."],
		["beast","It rang four when we came out. There wasn't any thunder."],
		["you","{beast} says it rang when we came out. Out loud. In front of everyone."],
		["researcher","Did anybody say anything?"],
		["tova","No. They were all laughing at something Osric said."],
		["tova","Nearly all. There was somebody at the back, with an umbrella. I thought they were counting the rain."],
		["","Nobody says anything for a moment. {beast} climbs into the biscuit tin."],
		["beast","I've been fast all day. I'd like to be slow now."],
		["day","What the Bell Counts","Four rooms are awake. Across the yard, somebody shakes out a wet umbrella, and writes down a number."]
	],
	"osric0":[["osric","If this is about the trial, I've asked for it to be marked again. By somebody dry."]],
	"osric1":[["","His lynx is asleep on Pell's coat. Osric is standing where he can pretend he hasn't noticed."]],
	"osric2":[["osric","What? I'm only standing here. People can stand."],["beast","He said \"people\". I think he meant us too."]],
	"pell0":[["pell","Doorstop has a dent in his shell now. He's quite proud of it. He shows everyone. It takes a while."]],
	"pell1":[["pell","Osric said, \"There you are.\" He said it nearly nicely. I think that was him saying sorry."]],
	"pell2":[["pell","I'm going to sit it again at the end of the year. There's a stair in there with a chain across it. I'd like to know what it's for."],["beast","I wouldn't."]],
	"tova0":[
		["tova","I keep a list of places with good wind. This is number four. The fountain makes its own."],
		["tova","Pigeon found a ribbon, and he gave it to {beast}. I think it's a peace treaty. Or it might be bait."],
		["beast","It was a good ribbon. I ate it."]],
	"tova1":[
		["tova","Ivara made me polish the arch. I knocked on it, and it rang once. I went round the other side and knocked again. Once."],
		["tova","I felt a bit small. Then I thought about what it would be like to hear it ring four, and know it was me. And I felt quite all right again."],
		["beast","It's fine. You get used to it. Tell her."],
		["you","{beast} says you get used to it."]],
	"tova2":[
		["tova","I want a weather post. Up in the high passes, just me and Pigeon and a stove. You tell everyone down below when to bring the washing in."],
		["you","That's what you want to do? With a pass?"],
		["tova","People laugh. Then they bring the washing in."]],
	"tova3":[
		["tova","Osric and I shared a bench, the first year. He was funny. He was actually funny. Then his family sent him a better coat, and he started living up to it."],
		["you","Do you miss him?"],
		["tova","I miss the bench. He always brought the good bread."]],
	"tova4":[
		["tova","Are you frightened? About nine?"],
		["you","A bit."],
		["tova","Good. I'd worry if you weren't. I'm only saying, if there's a five, and it has wind in it, you know where I sit."]]
}
const MEMORIES = {"open":" My son says you held out an empty hand.","wait":" My son says you put down your blade and sat with him."}

const TRUST = {"beside":"And the reading jumped the moment you put your hand down. Not when the cores opened. Before.","asked":"And the reading jumped when you gave {beast} the choice. Not when the cores opened. Before."}

## Things Vesper says while walking around, once there is a door.
const BARKS = {
	"town":["Maren gave me a fish. Then she said it was for the cat. There is no cat.","Everyone here is very tall.","That chimney is warm. I checked.","Orrin talks to his cups. They don't answer. I listened.","Can we live here? We do? Good."],
	"wilds":["I was born near here. I don't remember it. I was an egg.","That tree looks like a bigger tree.","Something is watching us. It's a squirrel.","I'm not scared. I'm just walking close.","You walk loudly.","Do Thornbacks taste like thorns?"],
	"vault":["It's quiet here. The good kind and the bad kind.","My head is on that wall. Lots of my heads.","It smells like nobody."],
	"tide":["Still wet.","The water says hello. It says it very slowly.","I could swim. I just don't want to."],
	"cave":["It's warm in here. Not fire warm. Ground warm.","He keeps looking back to see if we're coming.","I can hear her. She's being quiet on purpose.","That rock is just a rock. I asked."],
	"hall":["It smells like a coin in here.","The roof is crying. That's what it looks like from underneath.","Pigeon keeps looking at me. I'm too big to be a worm. Mostly.","Something in here is counting. It's very patient about it.","Tova talks even more than I do. And everyone can hear her."]
}
## The same, once Chapter Three is over.
const BARKS_AFTER = {
	"town":["I can fit in Orrin's cup now. He was still using it.","That lamp is looking at us.","I was big once. Nobody here saw it. You have to tell them.","Maren painted her door. Then she looked at me. It wasn't me."],
	"wilds":["I'm a normal snake. And also the other things.","He's still scared of the dark. I told him I'm not. That was a lie.","I could be bigger than that tree. I'm not going to."],
	"cave":["I went inside the wall. It's mostly wall.","It's lower than it was. It holds.","She's still here. She's just not busy any more."]
}

## More for the town, once the trial is over.
const BARKS_TERM = ["Pigeon brought me a ribbon.","Tova waved. At me, not at you.","I was very fast for a while. Everybody else was so slow. I was a bit lonely.","Doorstop is the oldest person I know. He says hello by blinking.","I asked that bell if it could count to nine. It didn't like the question.","There are forty-one lamps. Orrin told me. Then he told me again."]

static func barks(where:String,marks:Dictionary) -> Array:
	var list:Array=BARKS[where].duplicate()
	if marks.get("b_pass",false)==true and where=="town": list+=BARKS_TERM
	if marks.get("e_rest",false)!=true or where=="hall": return list
	return BARKS_AFTER.cave.duplicate() if where=="cave" else list+BARKS_AFTER.get(where,[])

static func talk(id:String,player:String,beast:String,marks:Dictionary) -> Array:
	var memory=""
	for key in MEMORIES:
		if marks.get(key,false)==true: memory=MEMORIES[key]
	var trust="And the reading jumped before the cores even opened."
	for key in TRUST:
		if marks.get(key,false)==true: trust=TRUST[key].format({"beast":beast})
	var husk="And you're sure you were alone down there? It's only... you said the dust by the door was already disturbed. I don't like that."
	if marks.get("took",false)==true: husk="And this black core you brought me. It isn't burnt out. It's been emptied. I don't know how to do that, and I don't want to meet anyone who does."
	elif marks.get("left",false)==true: husk="And a crate of black, empty cores? You were right not to touch them. Cores don't end up like that by themselves. Somebody emptied them."
	var hollow="Nothing like this is written in any book I own. I've checked. I own a great many books."
	if marks.get("v_hollow",false)==true: hollow="And that Thornback. A beast can't stand up without its core, let alone fight. So either I'm wrong about how beasts work, or somebody has found a way to make them keep going. I'd much rather be wrong."
	var kindness="You always wait for me. I noticed. I didn't have a way to say it."
	if marks.get("here",false)==true: kindness="You said you were right there. I checked. You were."
	elif marks.get("waited",false)==true: kindness="You waited. Everybody else says \"now\". You didn't say anything. I liked that."
	var came="My son brought you. He was told to stay at home."
	if marks.get("e_now",false)==true: came="My son says you did not stop to ask questions. He was told to stay at home."
	elif marks.get("e_show",false)==true: came="My son says you let him lead the way. He was told to stay at home. He is very proud."
	var held="You kept talking. I followed it."
	if marks.get("e_today",false)==true: held="You said we didn't have to do it today. I thought about that a lot, in there."
	elif marks.get("e_asked",false)==true: held="You asked him what quiet was. It isn't empty. It's too full."
	var mine="You didn't make me. You could have. I was going to do it anyway, but it was nice."
	if marks.get("b_talk",false)==true: mine="You said you'd talk the whole time. It was four words. They were good ones. I had a lot of time to think about them."
	elif marks.get("b_want",false)==true: mine="You said only if I wanted it. I did. It's not shouting any more. It was just lonely in there."
	var pell="I got stuck under a gate. Well, Doorstop did. It's all right. It went up by itself in the end."
	if marks.get("b_pell",false)==true: pell="He did tell me to keep up. These two came and got me. I had quite a nice time, considering."
	var words={"mine":mine,"pell":pell,"came":came,"held":held,"kindness":kindness,"hollow":hollow,"husk":husk,"player":player,"beast":beast,"memory":memory,"trust":trust}
	return _fill(TALKS.get(id,[]),words)

static func _fill(value,words:Dictionary):
	if value is String: return value.format(words)
	var out=[]
	for entry in value: out.append(_fill(entry,words))
	return out
