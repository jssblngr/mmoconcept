extends RefCounted

const SOUTH = preload("res://motion.gd").SOUTH
const REACH := 2.65
const PEOPLE := {
	"quay":{"title":"Tarn  ·  Sailmaker","place":Vector2(39,SOUTH-22),"cut":"host","size":Vector3.ONE,
		"hello":"Welcome to Gullcross. Four roads, three good shirts between us. The carriers are out east again. Some take the pump, some the willow.",
		"topics":{}},
	"ash":{"title":"Iri  ·  Keeper of the drying frames","place":Vector2(247,SOUTH-26),"cut":"reed","size":Vector3.ONE,
		"hello":"I hang red wool where the light gets through. Vey still thinks I use beetles. Will you take a little secret home?",
		"topics":{"What makes that red?":"The roots."}},
	"care":{"title":"Sella  ·  Well tender","place":Vector2(46.55,22.7),"cut":"care","size":Vector3(.96,.94,.96),
		"hello":"A moment by the water? You look as though you’ve been somewhere with teeth.",
		"topics":{"Who lives here?":"West for Kettlewick and work at the inn. Bram teaches by the yard. Go south past him for Gullcross and the tide clock."}},
	"master":{"title":"Bram  ·  Road guard","place":Vector2(37.7,18.65),"cut":"","size":Vector3(1.19,1.08,1.19),
		"hello":"Pick up two ranks at a time. Open your ledger with L to start. Fitness ends at rank four. Renewal slowly heals you.",
		"topics":{"Where are the specialists?":"South of me. Kest and Orla train Fighters to the west. Ena and Tovin teach Healers to the east."}},
	"guard":{"title":"Kest  ·  Fighter drills","place":Vector2(33,15),"cut":"factor","size":Vector3.ONE,
		"hello":"Keep your feet under you. Take a lesson, then press L to start. Come back after two ranks.","topics":{}},
	"captain":{"title":"Orla  ·  Fighter captain","place":Vector2(37,15),"cut":"reed","size":Vector3.ONE,
		"hello":"Vanguard trains Balance, recovery, aim, damage, dodge and Health together. Finish Bram’s Fitness first. Press L to train.","topics":{}},
	"spring":{"title":"Ena  ·  Healer reserves","place":Vector2(42,15),"cut":"loom","size":Vector3.ONE,
		"hello":"Deepen your reserves or learn to fill them faster. Press L to train. Return after two ranks.","topics":{}},
	"hospice":{"title":"Tovin  ·  Healer practice","place":Vector2(46,15),"cut":"care","size":Vector3.ONE,
		"hello":"Stewardship favours Spirit and its recovery, with a little Mending and Health. Take a lesson and press L to begin.","topics":{}},
	"host":{"title":"Orris  ·  The Copper Kettle","place":Vector2(29.5,26.00),"cut":"host","size":Vector3(1.29,.97,1.24),
		"hello":"Pull up a stool. The short one’s mine. The shorter one used to be mine.",
		"topics":{"Any work?":"Three fewer rats in the malt house and I’ll pay three glints, once. East past the well. Nib buys any sound barley.",
			"Why the empty malt house?":"When the kiln sank, we heard a bell under the floor. There’s no cellar. We brew in copper up here now.",
			"Who stitched that hem?":"Someone who likes the sound of the surf more than the sound of my customers. Look for purple thread."}},
	"factor":{"title":"Nib  ·  Malt factor","place":Vector2(40.3,23.2),"cut":"factor","size":Vector3(1.13,.89,1.13),
		"hello":"Barley for the kettle. Silk for the sieve. If you fancy a little brasswork, I make that too.",
		"topics":{}},
	"loom":{"title":"Vey  ·  Clothier","place":Vector2(22.75,22.55),"cut":"loom","size":Vector3(.94,1.05,.94),
		"hello":"I cut mantles for Iri’s carriers. Look for red wool beyond the eastern river. The road south past Bram leads to Gullcross.",
		"topics":{"What’s a glint?":"A brass flake stamped with the well ring. Orris pays in them. So does Nib, if you have barley or silk."}},
	"reed":{"title":"Ula  ·  Salt dyer","place":Vector2(12.8,12.5),"cut":"reed","size":Vector3(.96,1.1,.96),
		"hello":"Salt sets the purple. The wind takes the smell. The tails? Those are so the swallows know you’re kin.",
		"topics":{"The bell below the kiln":"You heard it too? How odd. It’s hanging out beyond the breakers."}},
}

static func nearest(p: Vector2) -> String:
	var best := REACH
	var result := ""
	for id in PEOPLE:
		var distance := p.distance_to(PEOPLE[id].place)
		if distance<best:
			best = distance
			result = id
	return result
