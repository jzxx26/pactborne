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
const NAMES = {"ivara":"Master Ivara","maren":"Maren","researcher":"Orrin","mother":"Guardian serpent","stranger":"Man in grey"}

static func find(id:String) -> Dictionary:
	for step in PROLOGUE+RUIN+TIDE:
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
		"bloom":
			list.append({"id":"q_bloom","type":"quest","at":GLADE,"name":"Lanternbloom","desc":"It glows like a held breath.","verb":"Take","icon":"pouch"})
	return list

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
	]
}
const MEMORIES = {"open":" My son says you held out an empty hand.","wait":" My son says you put down your blade and sat with him."}

const TRUST = {"beside":"And the reading jumped the moment you put your hand down. Not when the cores opened. Before.","asked":"And the reading jumped when you gave {beast} the choice. Not when the cores opened. Before."}

## Things Vesper says while walking around, once there is a door.
const BARKS = {
	"town":["Maren gave me a fish. Then she said it was for the cat. There is no cat.","Everyone here is very tall.","That chimney is warm. I checked.","Orrin talks to his cups. They don't answer. I listened.","Can we live here? We do? Good."],
	"wilds":["I was born near here. I don't remember it. I was an egg.","That tree looks like a bigger tree.","Something is watching us. It's a squirrel.","I'm not scared. I'm just walking close.","You walk loudly.","Do Thornbacks taste like thorns?"],
	"vault":["It's quiet here. The good kind and the bad kind.","My head is on that wall. Lots of my heads.","It smells like nobody."],
	"tide":["Still wet.","The water says hello. It says it very slowly.","I could swim. I just don't want to."]
}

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
	var words={"kindness":kindness,"hollow":hollow,"husk":husk,"player":player,"beast":beast,"memory":memory,"trust":trust}
	return _fill(TALKS.get(id,[]),words)

static func _fill(value,words:Dictionary):
	if value is String: return value.format(words)
	var out=[]
	for entry in value: out.append(_fill(entry,words))
	return out
