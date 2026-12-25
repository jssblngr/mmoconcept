# Pictures from Nano Banana

*Added 25 December 2026.* Google's Nano Banana paints and edits pictures from words and reference pictures. Any Claude session in the `mmoconcept` cloud environment can use it. It makes flat pictures, not 3D models.

**Creator direction, 25 December.** Test before committing heavily. A little more money is fine if it makes a big difference to the models and development.

## What the first test showed

![Each sheet before and after](art/nano-banana/before-and-after.jpg)

| Picture | Asked for | Result |
| --- | --- | --- |
| [Halfling without her cape](art/nano-banana/halfling-no-cape.jpg) | Take off the cape, show the blouse, neck and shoulders | Natural from both sides. Face, hands, skirt, breeches and feet lie exactly where they did on the sheet |
| [Minou in plain clothes](art/nano-banana/minou-plain-clothes.jpg) | A linen shirt, wool trousers and bare feet in place of the whole outfit | Head, hands and tail stay in place. *Flaws:* hips a little fuller, feet more human than cat, some spots on the arms repainted |
| [Dwarf at the tide marker](art/nano-banana/dwarf-tide-marker.jpg) | A new scene from her sheet and The Tidal Gate | A close likeness: braids, hair pin, brooch, stars, buckle and boots |

"In place" was measured by lining up patches of the old and new sheets. All were within a pixel at the old sheet's size.

**Why it matters.** [Capes were dropped as separate garments](traveler.md) because "the paintings never show the shirts underneath, and the invented ones looked worse". Now a sheet can be painted without the cape. Because the figure doesn't move, the new paint should fit the model the old sheet was projected on.

**Not tried yet.** Nothing here has been put on a model. Smallest next experiment: project the Halfling's new blouse, neck and shoulders on her body in shirt sleeves, and look at it in the game at play zoom. If the shape is wrong as well as the paint, run the new sheet through TRELLIS.2 on the creator's PC, the way the bodies were first made.

## Use it

```sh
python3 tools/banana.py --check        # is the key working? Free
python3 tools/banana.py docs/art/nano-banana/NAME.jpg --prompt words.txt \
    --ref docs/art/concepts/characters/halfling-female.png --ratio 1:1 --size 2K
```

It saves the picture and, beside it, a record with the prompt, references and hashes. Keep the two together. It won't write over a picture that is there.

- **Give `--ratio` the shape of the sheet** (1:1, 4:5, 2:3), or the figure can't stay in place.
- **Say what to change, then "change nothing else"** and list what must stay: framing, pose, face, hands, background.
- **Ask for both views** when the sheet has a front and a back.
- **Look at the result beside the original** before using it.

## Cost

| Size | A picture |
| --- | --- |
| 1K | about 3.4 cents |
| 2K | about 5 cents |
| 4K | about 11 cents |

Prices for `gemini-nano-banana-3`, [from Google](https://aistudio.google.com/docs/pricing) on 25 December 2026. Words, references and thinking add about a cent. The three tests cost about 16 cents together. Try at 1K, finish at 2K, and ask the creator before a batch of more than ten.

## Rules

- **The key stays out of the repository and out of chat.** In the cloud environment it is a network secret, added to requests on their way out. Elsewhere set `GEMINI_API_KEY`.
- **References are sent to Google.** Send only the project's own art. Google says it doesn't use what paid customers send to improve its products.
- **Google claims no ownership** of what it makes, and [its terms](https://aistudio.google.com/docs/terms) forbid passing it off as made only by a person. The two pages read don't say in so many words that pictures may ship in a game. Check Google's general API terms before one does. Every picture carries an invisible SynthID mark.
- **These are studies.** The [current sheets](art/concepts/README.md#character-sheets) stay the reference for likeness until the creator approves a new one.
