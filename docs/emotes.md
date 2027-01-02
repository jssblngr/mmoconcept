# Emotes

*The spec, and what is built of it. Version 0.117.0, protocol 108.*

**Creator direction, 2 January 2027.** "you're tasked with an incredibly important feature: emotes. please spec and build some basic emotes for our players to use to express themselves and their characters."

Everything below that isn't in those words is a choice made for the prototype. The ones most worth a second opinion are [at the end](#for-the-creator).

![All twelve](art/interface/emotes.jpg)

## What they are for

Friends in this game stand about a good deal: by the font, on a pier, round somebody who has fallen. Until now they could only type. An emote should be quicker than typing, be understood at play zoom without reading anything, and suit a Knott as well as a Halfling.

Four rules follow, and a new one has to keep them:

1. **The body says it, and words only confirm it.** If it can't be told apart from the next one at the usual camera distance, it isn't done.
2. **One or two presses,** or one line of chat.
3. **They are company and nothing else.** No emote helps, harms, protects, opens or teaches anything. One that does a little of it is soon done for that and no longer means what it says.
4. **They never get in the way.** You can laugh at a run. A blow ends whatever you are showing. The bar keeps its place and its numbers.

## The twelve

Two rows of six. What stands below another is its other half, so six places have to be learned and not twelve.

| | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | --- | --- | --- | --- | --- | --- |
| T held, and | Wave | Nod | No | Laugh | Cheer | Sit |
| And Shift | Bow | Shrug | Point | Weep | Clap | Dance |

| Emote | What it looks like | Seconds | Typed |
| --- | --- | ---: | --- |
| Wave | One arm up, the whole of it swinging | 2.0 | `/wave` `/hi` `/hello` `/bye` |
| Nod | Down, and down again less far | 1.5 | `/nod` `/yes` `/agree` |
| No | The head shakes, and so does a raised hand | 1.7 | `/no` `/shake` `/disagree` |
| Laugh | Head back, then doubled over with both hands on the belly | 2.6 | `/laugh` `/lol` `/haha` |
| Cheer | Two hops with both fists up, sword and all | 2.2 | `/cheer` `/hooray` |
| Sit | On the ground with the knees up, for as long as you like | – | `/sit` `/rest` |
| Bow | From the hips, one arm across and the other out | 2.3 | `/bow` `/thanks` `/curtsy` |
| Shrug | Shoulders, and both palms up | 1.7 | `/shrug` `/dunno` |
| Point | At somebody, or where your pointer is | 2.0 | `/point` `/there` `/look` |
| Weep | Bent, with the face in both hands | 3.4 | `/weep` `/cry` `/sad` |
| Clap | In front of the chest | 2.4 | `/clap` `/applaud` `/bravo` |
| Dance | Sixteen beats: heels, swaying, once round. For as long as you like | – | `/dance` `/jig` |

**Dancers keep time with each other** on any one screen, whoever began first.

## Doing one

![The panel, and four friends by the font](art/interface/emotes-panel.jpg)

- **They have a panel of their own** at the lower left. T opens it, and so does **Emotes**, the button beside Chat and Activity. Click one. The panel stays for the next, also at a run or in a fight, until T, Esc, its cross or the button closes it. What is said and what happens goes on above it.
- **In a hurry, hold T and press a number,** with Shift for the lower row. The panel is there for as long as you hold T, to read them off, and goes when you let go. One that was open stays.
- **The bar is left alone.** 1 to 6 are yours as ever, whether the panel is open or not.
- **They are for somebody if you have selected them** and they are within 16 metres. Your traveler turns to them, and it says "for Thorn" at the top of the panel. Otherwise they are for whoever is near.
- **Typed, they can have a name:** `/wave Thorn`. `/emotes` lists them.
- **For everything else there is `/me`.** `/me looks out to sea` is told as "Mara looks out to sea", in the chat and above their head. It is heard as far as speech is, and a game master's gaol muffles it in the same way.
- **Nearby people read it too,** in the chat: "Mara waves to you." That is for whoever had their back turned.
- **Sitting and dancing go on** until you walk, strike, are hurt, change places with somebody, mend somebody, take up a piece of work or ask for the same again. You can wave and laugh meanwhile.
- **Sitting, dancing and bowing stop you first.** The other nine go on top of a walk or a run.
- **What is in your hand** goes away while that hand is needed, and comes back. That is only a picture: you hold it all along. A torch never goes away, because others see by it, and you wave with the other hand.
- **Alone** they work in the same way. Nobody reads of them.

**When it isn't possible:** after a fall, as a light, in a canoe, at a piece of work, with the bow drawn, aboard the Marigold, or unseen as a game master. A friend who is down can still be wept for.

## Who decides

The server does. Your own client shows your own emote at once and asks the server, which tells the others.

- **It checks who asks, what for, and whom it is for.** At most one a second each. Somebody too far away, on another floor or unseen is nobody: you wave, but at no one, and nothing says why. So an emote never gives away a game master whom nobody is meant to see.
- **Nothing is saved.** Sign out and you get up.
- **It costs five bytes,** once for each emote, to those who have you in sight. Whoever comes by later sees you sitting, and isn't told that you waved an hour ago.

[How it is built](technical-architecture.md#0117--emotes)

## The panel

*The creator, 2 January: "emotes should be in their own panel probably?"* At first the twelve stood in the bar's place, on its numbers, until one was chosen. That took the bar away from whoever had pressed T in the wrong moment, and a second wave took two presses more.

- **Why the numbers need T held.** In an open panel they would be the emotes', and then the sword isn't on 1 for as long as it is open. Now a number never means two things.
- **Why there and not among the windows at the right.** Those turn to glass on the run and can't be clicked then, and two of them fill a small screen. This one is small, and it is next to what people say.
- **What it took:** the row of buttons no longer says your own name beside "Enter to speak". There was no room for both.

## Left out on purpose

| Not built | Why |
| --- | --- |
| Sound: a laugh, hands clapping | It carries further than a gesture does and tires sooner. Worth trying next, with the ears at hand on a Mac |
| Faces | A face is a few pixels wide at play zoom |
| Residents who answer | The best of the ideas here, and the next one I would build. A wave to Tarn that Tarn returns costs little. It needs a say on who would and who wouldn't |
| Emotes to be bought or earned | They would be worth having, which breaks the third rule as soon as something else depends on them. The twelve are everybody's in any case |
| Two people at once: a handshake, a dance together | Both have to agree and stand just so. It needs the experience with these first |
| Kneeling, sleeping, a salute | More of the same. Each is about twenty lines now |
| Lucids, and aboard the Marigold | A lucid does as it is told. Aboard nobody else is there |

## For the creator

1. **Are these the twelve?** One can be changed for another in an hour. Their places are harder to change once people's fingers know them.
2. **T as the key,** by itself for the panel and held for the quick way. It was free, and "tell" begins with it. Nothing else had to move.
3. **Should it be read in the chat as well?** It helps whoever looks away. In a crowd of twenty it may be too much, and then it should only be read by the one it is for.
4. **Weep for a friend who is down:** touching, or a mockery? It stays either way unless you say so.
