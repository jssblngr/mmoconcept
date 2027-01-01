# The Marigold by night

*1 January 2027, asked for by the creator:* "Please rebuild the Marigold splash screen after you go to your bunk in the opening/tutorial area. Looks a little poor artistically. Use Nano Banana to make a really nice introductory image to the game."

![As it is in the game](../asleep.jpg)

It is what a new traveller sees between lying down at sea and waking in port. Until now it was a [picture of the game itself](before.jpg), dimmed by a third.

## What is in it, and why

- **"You sleep, and the Marigold doesn’t."** So it is night, she is under way, and the only one awake is Hesper Rudd, at the wheel. At sunset she said she would bring you in.
- **The lighthouse** is the [first thing anyone sees from the Marigold](../../../lore.md), with its ochre band and its flaking lime. Pebblewick lies under it with the font and the pier, and the land goes on behind.
- **She is the ship you have just walked about on:** two masts with two square sails each, the marigold on the after one, teal and ochre, five windows at the stern. Her flags fly forward, because the wind that fills her sails comes from behind.
- **It promises no hour.** She is still at sea, so it fits whether you land at noon or at midnight.
- **It is no map.** The bluff stands on the right side of the town, but much closer, and the hills are higher than they are.

## How it was made

![Five studies, and the first large one](studies.jpg)

| File | What it is |
| --- | --- |
| [studies.jpg](studies.jpg) | Five small tries, and the first large painting at the lower right |
| [layout.png](layout.png) | The fifth try made smaller, with more sea below it for the words, and the flags turned by script |
| [first.json](first.json) | How the large one was asked for |
| [painting.jpg](painting.jpg), [painting.json](painting.json) | That one once more, with a light in every window, the sails glowing, and no cottage beside the lighthouse |
| [flag.png](flag.png) | The flag at the stern from another take. In the painting it had a hole |

[tools/landfall.py](../../../../tools/landfall.py) puts the whole flag in, lets the lamplight ashore spread a little, and writes `game/art/landfall.jpg`. Eight pictures were asked for, for about 32 cents. Only the project's own pictures were sent.

**What was learned.** Words alone did not move the ship up the page, in two tries. A layout with the sea already added did, at once. But given a layout it then left out three of the six changes asked for in the same breath. A last request with nothing but those changes got them.

To see it in the game, from the project's folder:

```sh
xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 -s tests/voyage_views.gd -- out=/tmp/voyage asleep=3,8
```

## Terms

As for [the loading screen](../../splash/README.md#terms). [CREDITS](../../../../game/CREDITS.md) says how it was made.
