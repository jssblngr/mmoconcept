# Gawky and the three behind him

*25 December 2026, asked for by the creator:* "Keep the confused looking frog, but add a earth, moon, and sun behind him. Use Google Nano Banana for the art for this."

![The loading screen, and choosing a traveller](screens.jpg)

- **Gawky is the game's own,** drawn from his model by [tools/splash.gd](../../../tools/splash.gd) as before. Nothing of him was painted over: against the old picture no part of him differs by more than 1 step in 255.
- **The Sun, the Moon and the Earth** are [one painting](lenders.jpg) by Google's Nano Banana. The tool hangs it on the cloth behind him.
- **The Earth isn't ours.** The first try had Africa and the Americas on it. This one has a crooked green island of its own, made up for the picture. It is no map of anything in the game.
- **They stand close to his head,** because he moves over for the sign-in panel. It covers about a fifth of the Earth there at 1280 × 720.

## How it was made

| File | What it is |
| --- | --- |
| [layout.png](layout.png) | Where the three go and how large, drawn by script |
| [study.jpg](study.jpg) | A small try that was chosen |
| [lenders.jpg](lenders.jpg) | The painting, 2720 × 1530, from the two above |
| [lenders.json](lenders.json) | The words, the model, the references and their hashes |

Five pictures were made, for about 18 cents. The tool that asks for them is `tools/banana.py` on `claude/youthful-heisenberg-hcnzq7`. Only the project's own pictures were sent.

To make the splash again, from `game/`:

```sh
xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 -s ../tools/splash.gd
```

## Terms

Read on 25 December 2026. Google [claims no ownership](https://aistudio.google.com/docs/terms) of what it makes, and nothing read forbids using it in a game. Its [general API terms](https://developers.google.com/terms) restrict passing on content "returned from the APIs" and don't say whether that means generated pictures. Its [use policy](https://policies.google.com/terms/generative-ai/use-policy) forbids passing it off as made only by a person, so [CREDITS](../../../game/CREDITS.md) says how it was made. Not legal advice: ask somebody who knows before the game is sold.
