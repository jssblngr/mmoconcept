# Thrice Owed · POC 0.125.0

In short: [What's new](whats-new.md) by version · [Maps](world-map.md), painted and as built.

## After 0.125 · Books left lying about · 2 January

**Creator direction.** "ChatGPT wrote us some beautiful books. [...] Let's figure out where these books might be hidden in the world. [...] Lets be creative. I told ChatGPT to only create the text and images, and leave formatting them into books to you."

**Built and tested on Linux, not tried on a Mac.** **Host and players have to update together:** protocol 118, tile check `e5a53a0fd4b9`. Archive 37 as before, and older saves open as they are. The number stays at 0.125.0 until the next [release](releasing.md).

![Four of them, open](art/books/four.jpg)

- **Seventeen books and letters,** with twenty woodcuts, set page by page. Not a word of them was changed.
- **They are bound as what they are:** books in boards, copies sewn into paper, and letters and witnesses' statements as folded sheets in somebody's handwriting. A play is set as a play.
- **Each lies where somebody put it down,** shut, and looks from above like what it is: three in the Fallow, three in Fort Rostock, eleven elsewhere. [Where, why and what for](lore.md#the-seventeen-books), which gives everything away.
- **For the creator to say:** the places, above all the two furthest out, and whether anybody in the world should ever mention a book.
- [Choices](decisions.md#2-january--books-left-lying-about) · [How it works](technical-architecture.md#after-0125--books-left-lying-about) · [Tests and a Mac route](playtesting.md#after-0125--books-left-lying-about)

## After 0.125 · Two new child faces · 2 January

**Creator direction.** "Two new child faces", asked which should come next for the orphans.

**Built and tested on Linux, not tried on a Mac or a phone.** Looks only: it changes no protocol, archive, tile or save.

![The seven children there are](art/looks/npcs/children.jpg)

- **Three faces go round seven children** in place of one. A girl's of about eleven is Ilse's and Mina's. A round one of about seven, with freckles and ears that stand out, is Fitch's and Osbert's. Tibb, Dot and Hew have Tibb's.
- **Hair, skin, eyes, height and clothes** are as they were.
- **For the creator to say:** whether Dot should have the girl's face too.
- [Who has which, and how they are made](art/looks/npcs/README.md#the-school) · [Choices](decisions.md#2-january--two-new-child-faces) · [Tests and a Mac route](playtesting.md#after-0125--two-new-child-faces)

## After 0.125 · You can't be both · 2 January

**Creator direction.** "no solo - let's build this for production. I trust you to look at the numbers and build a first version with deep consideration of player exploits and abuses. My main ask is that we don't encourage every single fighter to carry their own ember. It should be nearly useless without being heavily aimed at being a healer. Similarly, healers should struggle to become good at fighting." And: "make it clear to the players that what they are training is going to pull from their other experience. Maybe highlighting that skill inside the ledge with a warning or something?"

**On `main` since 2 January,** at the creator's word and before trying it. Built for shared play and solo alike, tested on Linux, not tried on a Mac. **Host and players have to update together:** protocol 117. Archive 37. The number stays at 0.125.0 until the next [release](releasing.md). Older saves open as they are, and nobody loses a lesson by updating. A save written by this can't be opened by 0.125.0, so back up the server first.

![The ledger at home, asking, and as it goes on](art/turning/ledger.jpg)

![Tovin and a Fighter, before and after they ask](art/turning/teacher.jpg)

- **The lock is gone.** Every teacher of Fighters teaches Healers, and the other way round. A Fighter needs an ember first.
- **It costs what you were.** A lesson in the far corner wears away one and a third old ranks, spread over all that lies far off, the furthest fastest. What everybody may learn, and Endurance, costs nothing and never fades. [The rule and the sums](lore.md#as-built)
- **An ember is next to useless until most of what you know is healing.** At half and half it burns at a little under a quarter and raises nobody. A Fighter of 208 ranks takes 50 lessons for a glow, 69 to raise somebody and 133 to be a healer.
- **A Healer who learns to fight gives up their ember for it.** After 60 lessons a Healer of 180 has two thirds of their healing left, an ember at about a quarter, and blows that gain less than a third of what a Fighter's do. What Fighters' teachers teach counts for a fifth until somebody is a fighter.
- **With a friend's lucid, bring what you aren't.** The creator: "that's going to be the most common solo style". A Fighter with a Healer's lucid and a Healer with a Fighter's do about equally well, and nobody in between does as well in the place of either. Nobody forgets anything asleep. [Measured](teachers.md#with-a-friends-lucid)
- **Nobody is surprised by it:** the teacher says what it takes and asks, the ledger marks it in red and asks again, what is fading says so, and the log tells when some has gone.
- **Who notices at once:** Fighters whose ember lived on Mab's lessons. It is hardly more than a glimmer now.
- **For the creator to say:** whether [Mab should go on teaching Healers to fight for nothing](teachers.md#keeping-watch-and-a-healer-alone), whether a quarter at half and half is right, whether those Fighters should get Mab's lessons back, and how the teachers put it.
- [Choices, and the ways round it that are closed](decisions.md#2-january--you-cant-be-both) · [How it works](technical-architecture.md#after-0125--turning) · [Tests and a Mac route](playtesting.md#after-0125--you-cant-be-both) · [Measured with bots](teachers.md#three-embers-or-two-fighters-and-a-healer)

## After 0.125 · Google Play · 2 January

**Creator direction.** Of TestFlight and the release button: "can we implement the same thing on google play and setup a test app there also?"

**Built and tested on Linux. No Android phone has run it, and Google has been sent nothing.** Version and protocol are as in 0.125, so nobody has to update for it.

- **The game builds for Android,** as one app of 953 MB for 64-bit phones with Android 10 or newer. The fingers are the iPhone's. The phone's own way back does what Esc does. [On an Android phone](android.md)
- **The release button builds it too,** and sends it to Google Play's internal testing once GitHub has the keys. Until then it says so, and everything else goes on.
- **The iPhone's page at Apple exists** since 2 January, with Limited Access: only the creator sees it, and it stays that way. The first build, 0.125.0 (20270102.1065), was sent the same day. It hasn't been played on a phone from there yet.
- **Next, with the creator:** the page in Play Console, where free or paid is theirs to say, the key made on their Mac, and the first build given to Google by hand. [The steps](releasing.md#google-play-once)
- [Choices](decisions.md#2-january--one-button-for-a-release) · [How it works](technical-architecture.md#on-an-android-phone-or-tablet) · [Tests](playtesting.md#after-0125--google-play)

## After 0.125 · What people say of the four · 2 January

**Creator direction.** "keep the font and add the license. love your ideas above. Maybe flavor dialog in Pebblewick about people saying how sad they are for the orphans. Long term, I think we find a keepsake from one of the children's parents and return it as a hidden quest."

**Words only,** so nobody has to update for it. Built and tested on Linux, not read on a Mac yet.

- **Pebblewick is sorry for the four in the bunkhouse.** Sella can be asked. Orris, Vey, Varn and Tarn have a line each, and there are four short talks to overhear.
- **At Fort Rostock** Oswin has something in pencil and Brin remembers somebody at the gate.
- **The licence of the books' font is in every copy now,** at the end of the credits, and can be read in the game. The font may be used in a game that is sold.
- **Not built:** a parcel from Oswin, the tune among the trees, somebody who asks after them, and [the keepsake](lore.md#the-keepsake).
- [Choices](decisions.md#2-january--what-people-say-of-the-four) · [Who says what](lore.md#the-children-at-the-school), which is spoilers · [Tests and a Mac route](playtesting.md#after-0125--what-people-say-of-the-four)

## After 0.125 · The Dwarf man's shoulders and his chin · 2 January

**Creator direction.** Of a picture of him in the sun tabard: "see his mouth area where clothing/armor clips through". Then: "show me a comparison of the shoulders how they're painted and with the bug. 5cm is a lot", and "Lower his shoulders".

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. Looks only: version, protocol, archive and tile check as in 0.125.0, no save, and nobody has to update together for it.

![As painted, before and now, and in five outfits](art/clothing/dwarf-shoulders.jpg)

- **One mistake did both:** the tool that makes the bare bodies took his lips for his chin. His shoulders stood at his ears, and in clothes his face ended at his lips.
- **His body is made again, and his clothes to fit it.** He has a neck. All eight faces have their mouth and chin.
- **Long beards are whole on everything he wears,** the sun tabard too. They were [laid on clothes](#after-0125--long-beards-on-clothes--2-january) by another session the same day, and are laid on his lower chest here.
- **The sun tabard's straps lie on the shoulder,** on all fourteen bodies. They stood in the air, 2 to 5 cm up.
- **Under a cloak** one sees what he wears.
- **It takes the place of what went to `main` with 0.123,** which only mended his face.
- [What was wrong, what was done and what is still weak](clothing.md#the-dwarf-mans-shoulders-and-his-chin) · [Tests and a Mac route](playtesting.md#after-0125--the-dwarf-mans-shoulders-and-his-chin)

## After 0.125 · Long beards on clothes · 2 January

**Creator direction.** "a Dwarf man's long beard disappears into the sun tabard below the chin and comes out again lower on the chest. Make long beards lie whole on top of it."

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. Looks only: version and protocol are as in 0.125, and nobody has to update for it.

![Canny and Jovial, before and now](art/looks/beards/on-the-tabard-before.jpg)

- **Every long beard is whole** on the sun tabard, standing and with the head bent, and so are they on plate, mail, shirts and cloaks. Bent heads had lost them in those too.
- **The cause:** they were laid on the painted figure. In clothes the head stands further back over the chest.
- **The Zo and the Halfling man** had the same with their Long beards, and have it mended.
- **For the creator to say:** in a cloak the beard now lies over the strap and the brooch, where the strap cut across it.
- [Choices](decisions.md#2-january--long-beards-on-clothes) · [How a beard lies](art/looks/beards/README.md#how-it-hangs-together) · [Tests and a Mac route](playtesting.md#after-0125--long-beards-on-clothes)

## 0.125 · A school by the pier · 2 January

**Creator direction.** "let's build a school house, between pebblewick and the pier", with "only a few students" of Tibb's size and "a couple teachers inside who give tips for new players", and "a book/document reading screen" with several books: how the islands are tied to the celestial bodies, a manual of training "like an objective scientific manual", and the origin story with "a stark warning about debts". Then: most of the children come from Fort Rostock, and "we should add maybe living quarters or bunk houses outside".

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac or a phone. **Host and players update together.** Version `0.125.0`, protocol 116, archive 36 as before, tile check `0a83e933adc7`. Nothing about a traveller is saved differently.

![A lesson](art/school/room.jpg)

| | | |
| --- | --- | --- |
| ![From the road](art/school/outside.jpg) | ![The manual, open](art/school/book.jpg) | ![The bunkhouse at night](art/school/bunkhouse.jpg) |

- **The school** stands north of the road from the pier to Pebblewick, at about (1363, 3950). One room: a blackboard with the triangle on it, two long desks, a stove, and three books on stands.
- **Three books,** each opened with **E**: *How the Islands Are Tied*, *A Manual of Training* and *The Nobody and the Three Doors*. Two pages at a time, with pictures, over a world that goes on. Walking off closes them.
- **Two teachers.** Comfrey teaches the first day and is there at every hour. Bolt teaches running away. Between them they say what somebody new needs, with the keys.
- **Six children.** Dot is Bram's and Fitch is Tarn's, and they go home in the evening. Ilse, Osbert, Hew and Mina live in **the bunkhouse** across the yard, with four beds in it. They have lessons, a break, supper time and bedtime.
- **People can sit on benches and chairs and lie in beds now,** wherever a spot in `routines.json` says so.
- **Not in this version:** the manual says that training one way makes you forget the far side. The game does that [since](#after-0125--you-cant-be-both--2-january).
- **For the creator to say** then: whether the children should have faces of their own. They have [three](#after-0125--two-new-child-faces--2-january) between them since. The books' font is allowed.
- [Choices](decisions.md#2-january--a-school-by-the-pier) · [How it works](technical-architecture.md#0125--books-and-beds) · [Tests and a Mac route](playtesting.md#0125--a-school-by-the-pier) · [What isn't said there](lore.md#the-children-at-the-school), spoilers

## After 0.124 · One button for a release · 2 January

**Creator direction.** "Lets update that branch and merge, and build an smooth update system for all platforms when we decide to pull a release." And of version numbers: "currently every small feature PR gets a v0.x increment. Open to your input here". For the phone: "activity and emotes window should move further left if it can. also need to have the chat window in the client".

**On `main` since 2 January.** Built and tested on Linux. GitHub has rehearsed a whole release, and its Mac built the iPhone version, unsigned. **Not tried on the creator's Mac or phone since, and nothing has been published or sent to Apple.** Version and protocol are as in 0.124, so nobody has to update for it.

- **The iPhone version is part of the game now,** with everything since 0.107: the newer windows, the emotes, tools in the hands, the ring for fishing. [What fingers do](ios.md)
- **Chat on a phone** has a button to open it, beside Activity and Emotes, and one to speak. All of them begin in line with Health and Balance. The camera gets its room inside the panels.
- **One button makes a release** for Windows, Mac, Linux, the servers and TestFlight. [How, and what Apple needs from you once](releasing.md)
- **A phone that is behind says so,** with a button that opens TestFlight. Everybody else's game updates itself, as since 0.115.
- **Versions that differ only in the last number can play together.** So a small fix doesn't shut phones out while Apple is at it.
- **Only a release raises the version,** since the creator's word on 2 January. [What the numbers mean](releasing.md#what-the-numbers-mean)
- **Apple is told that the encryption needs no papers,** [and why](releasing.md#what-apple-is-told-about-encryption). Still to come: the app's page at Apple, which takes a browser on the creator's Mac.
- [Choices](decisions.md#2-january--one-button-for-a-release) · [How it works](technical-architecture.md#after-0124--releases) · [Tests, and a route for the Mac and the phone](playtesting.md#after-0124--one-button-for-a-release)

## 0.124 · A hand in the barley · 2 January

**Creator direction.** "how will that scale for multiple players? [...] Maybe we can set a recurring random timer for someone getting hurt, and a player can only perform one NPC rescue per in game day (100min irl). We can add some random flavor npcs, maybe farmers in the north and south farms, random hunters, to help accomodate this and ensure that necessary NPCs don't end up getting hurt and impeding progress for others?"

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.124.0`, protocol 115, archive 36 and tile check `d86ef9b6f557`, the last two as in 0.123. Older saves open as they are.

![Dunstan has gone down in his barley, and his light has fetched a Healer](art/healing/fallen-farmer.jpg)

- **It takes the place of "two people are hurt every day"** in 0.122. Nobody whom others need is ever hurt now.
- **Ten new people:** three farmers in North Farms, three in South Farms, four hunters. Each has a day, a voice and two ways of falling. [Who they are](art/looks/npcs/README.md#the-farms-and-the-woods-since-0124)
- **They fall at random times, and only while a Healer is waiting.** Alone that is after one and a half to eight minutes, four on average. With three Healers waiting the first falls after about a minute and a half. Never more of them at once than Healers who wait, and never more than six.
- **They lie there fallen, and a Healer raises them,** as a friend. It takes a moment, so what the quest is about is the walk: between 270 and 800 m.
- **Everybody has a light of their own.** It is the fallen one's, come to the font to fetch help. [A picture of three](art/healing/three-lights.jpg)
- **One a day for each Healer,** worth one lesson. After it their hand passes over the others, who are left for somebody else. Two who raise together have both had theirs.
- **If nobody comes,** neighbours fetch them in after fifty minutes, unseen. With no Healer waiting any more, after three.
- **For the creator to say:** whether the wait is right when you are alone, whether the walk is worth it every day, and whether a Healer who has had theirs should be able to help others all the same, for nothing.
- [Choices](decisions.md#2-january--a-hand-in-the-barley) · [How it works](technical-architecture.md#0124--a-light-for-every-healer) · [Tests and a Mac route](playtesting.md#0124--a-hand-in-the-barley)

## 0.123 · Five more for each people · 2 January

**Creator direction.** "Once you've finished this project and are happy with the outcome, lets start a new nested session for fresh context and add another five hairstyles per race :)"

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. It came with [the hair made again](#0123--hair-like-hair--2-january) and with [the Dwarf man's mouth and chin](clothing.md#the-dwarf-mans-shoulders-and-his-chin). **Host and players update together.** Version `0.123.0`, protocol 114, archive 36 and tile check `d86ef9b6f557`, the last two as in 0.122.

![One picture of each](art/looks/hair/five-more.jpg)

- **How it was read:** five new styles for each people, its own, the same five for its men and its women. That is 25 styles and 50 pieces. The creator has not confirmed this reading.
- **Five crowns for the Frosk women** besides, which is a suggestion. The Frosk men still have none: **a question for the creator.**
- **A Dwarf man's plaits no longer sink into his collar,** the old Forge plaits included.
- **The price:** 21 MB more in the repository, 83 where the hair was 62. The new pieces have 5,300 triangles on average and 8,950 at most, which is no more than the heaviest before, and a townsperson may still be 32,000.
- **Why a version:** an older game or server comes to no harm from the new numbers, but it puts the face's own hair in their place, and a choice made there would be lost without a word.
- **On all eight faces.** The three later ones of every body were looked at in it too.
- **Beards moved to the mirror's second page,** because sixteen hairstyles and a Dwarf's beards no longer fitted on one.
- [Every one of them, how they were made and what is weak](art/looks/hair/README.md#five-more-for-each-people) · [Choices](decisions.md#2-january--five-more-for-each-people) · [Tests and a Mac route](playtesting.md#0123--five-more-for-each-people)

## 0.123 · Hair like hair · 2 January

**Creator direction.** "I'd like for you to improve the overall quality of hair - particularly the long hair styles. They still seem very low quality, blocky, etc. Lets make them much more hair-like. Also the first female halfling hair, the curly hair w/ the headband underneath, doesn't work or look right at all."

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. Only looks change, and it would have needed no version of its own.

![Before, and now](art/looks/hair/before-and-after.jpg)

- **All 118 pieces are made again,** on all ten haired bodies, and the hair of Chum and Tibb. The list, the numbers and what is saved are as they were. The Frosk crowns are untouched.
- **Long hair is about two hundred narrow locks** in place of some eighty broad strips. They fan out from the crown, turn over the head, go over a shoulder together and end in points. Over mail, plate and a tabard too.
- **Gloss runs across the hairs,** a band that moves as they turn.
- **Curls are springs, plaits go over and under, locs are round.** The creator, of the flat curls in an early test: "this one from your test sheet does not look good at all :)"
- **The Kerchief is right:** a band over the hairline, a fringe before it and the curls behind.
- **The price:** hair is 4,800 triangles on average where it was 2,600, all of them drawn at any distance, as before. A whole traveller is at most about 29,700, and a townsperson with a beard and a spear 31,900: the test for them allowed 30,000 and allows 32,000 now. **The M1 Air has to say whether a crowd still runs smoothly.**
- [What was done and what is still weak](art/looks/hair/README.md#hair-by-hair) · [Choices](decisions.md#2-january--hair-like-hair) · [Tests and a Mac route](playtesting.md#0123--hair-like-hair)

## 0.122 · Heard anything? · 2 January

**Creator direction.** "build everything you identified", of [the review below](#after-0120--a-review-of-the-first-hundred-hours--2-january). And of the slate in the inn: "yeah nix the slate thing. neat idea but most mmo players coordinate elsewhere". It isn't built.

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.122.0`, protocol 113, archive 36 and tile check `d86ef9b6f557`, the last two as in 0.121. Older saves open as they are.

![Kest has hurt a knee, and a Healer sees to it](art/healing/hurt-today.jpg)

- **Two people are hurt every day** (replaced in [0.124](#0124--a-hand-in-the-barley--2-january)), one in the village and one further off. A Healer mends them as they would a friend, and learns one lesson's worth from it, once a day however many they mend. Later it goes again, so there is something left for the next Healer.
- **A small light leads Healers there,** the creator's idea. It drifts about the font and looks like any other. A Healer whose ember burns can press **E**, and follow it or leave it be. It keeps a few steps ahead, waits when they stop, and comes back when they go the wrong way. [A picture](art/healing/small-light.jpg)
- **Six innkeepers answer "Heard anything?"** with one of 24 rumours, about somewhere new that wouldn't be the death of you. One a day each. No task and no pay.
- **Corrie asks about the hive's four floors,** after the first job. To have stood there is enough. One lesson's worth each. After the fourth Corrie speaks of the one who lays the eggs. Whoever had a part in her end can say so, for three lessons' worth. While she is dead Corrie sows a row and Orris opens the good barrel.
- **Four small things:** the first direction stays until it has been of use, Tarn asks about the purse, two people a day would like a particular fish, and Linnet says the short sword is quicker and no stronger.
- **No marker, no count, no list of tasks.** What was done before counts where the game remembers it: floors you have stood on, and the Queen if at least three of you were there.
- **For the creator to say:** whether one lesson a day is right for a Healer alone, and whether any of this feels like a theme park.
- [Choices](decisions.md#2-january--heard-anything) · [How it works](technical-architecture.md#0122--hurt-hearsay-and-supper) · [Tests and a Mac route](playtesting.md#0122--heard-anything)

## After 0.120 · A review of the first hundred hours · 2 January

**Requested by the creator,** of two more reports by ChatGPT. A page to read. What it proposed is built in [0.122](#0122--heard-anything--2-january), all but the slate.

- **Agreed:** people come back to try something differently or because somebody is waiting. Most of the report's first list was built in 0.119.
- **Not agreed:** fishing. The big fish isn't too far off, it is too near. After some 8 to 18 hours at the pier nothing is left, and Tarn doesn't even know that you saw the purse.
- **Worst off:** the Healer alone.
- **Proposed first:** four small things, then somebody who is hurt each day.
- [The review](review-0.120-hundred-hours.md), with four questions for the creator

## 0.121 · Hooked in the ring · 2 January

**Creator direction.** "once you hook a fish, your cursor is usually outside of the center of your character. It's a quick thing to fix but feels off." So a ring on the character that fills "over a second or so" in place of E, and "an 8 way direction minigame", "just marginally more challenging".

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.121.0`, protocol 112. Archive 36 and tile check `d86ef9b6f557` as in 0.120.0. Nothing about a traveller is saved differently.

![The ring fills, and then the fish pulls one of eight ways](art/making/fishing_ring.jpg)

- **A bite is hooked by holding the cursor on yourself,** in a ring that fills in 0.9 seconds. The server fills it.
- **The fish pulls one of eight ways,** drawn by lot, never the same twice running. It goes where the arrow points.
- **Each pull stays open about half a second longer.** Without that a slow simulated player lost a third of the fish. Now it lands 89 in a hundred, and it was 94 with left and right. Whoever watches still lands all.
- **Stirring in circles** landed everything at first. An answer now has to be held for a fifth of a second.
- **Fishing pays somewhat less,** because every fish takes a few seconds longer: 11 to 16 glints in a newcomer’s first hour, where it was 15 to 17.
- **To watch on a Mac:** whether the ring is understood at once, and whether slantwise can be told from straight, above all on a trackpad.
- [How it plays, and the numbers](crafting/fishing.md) · [Choices](decisions.md#2-january--hooked-in-the-ring) · [How it works](technical-architecture.md#0121--eight-ways-to-pull) · [Tests and a Mac route](playtesting.md#0121--hooked-in-the-ring)

## 0.120 · Three more of everybody · 2 January

**Creator direction.** "I'd like you to add 3 new faces for each race and gender, for a total of 8 options for each." Of the first pictures: "some of those necks are way messed up." They were the ones [the next section](#after-0119--a-new-shirt-and-faces-for-the-alder-men--2-january) mends, so this is built on top of it, and the three new Alder men got the jaw and the neck the first five got there.

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.120.0`, protocol 111, archive 36 and tile check `d86ef9b6f557`, the last two as in 0.119. Older saves open as they are.

![Forty-two new faces](art/looks/faces/later.jpg)

- **Forty-two new faces,** 6, 7 and 8 for all fourteen bodies, made the way the first seventy were. [Who they are](art/looks/faces/README.md#who-they-are).
- **All that goes on a face goes on them:** hair, beards, crowns, colours, patterns, ornaments, clothes, hats and helms.
- **Nobody who has a face gets another,** and the seventy there were stay as they are.
- **For the creator to say:** whether these are the right forty-two, their names, and what the Dwarves and two of the Frosk women arrive with.
- **Since then, on `main` with 0.123:** the Dwarf man has his mouth and chin back. In any clothes, and bare, all eight of his faces were cut off at the lips. Looks only. [What it was](clothing.md#the-dwarf-mans-shoulders-and-his-chin) · [Tests and a Mac route](playtesting.md#the-dwarf-mans-mouth)
- [Choices](decisions.md#2-january--eight-faces) · [How it works](technical-architecture.md#0120--three-more-faces-for-everybody) · [Tests and a Mac route](playtesting.md#0120--three-more-of-everybody)

## After 0.119 · A new shirt, and faces for the Alder men · 2 January

**Creator direction.** "Male alder faces are all pretty ugly. Also their necks are jacked up still." Then the Human man's and the Alder woman's necks as well. Of the plain shirt: "yeah the shirt model looks awful", and "rebuilding the shirt from scratch for all models is going to be more efficient and produce a better outcome". Of the skirts: "Can we change it so that the shirt is tucked into the waist of the skirts?" Of plaits: "can we fix this hairstyle so it's not floating all silly like that?"

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. Looks only: version, protocol, archive and tile check as in 0.119.0, no save, and nobody has to update together.

![The new shirt on all fourteen bodies](art/clothing/plain-shirt.jpg)

- **The five Alder men were made again.** They had missed what later faces got: [what was done](art/looks/faces/README.md). Their beards were grown again on the new jaws, which the old ones stood up to 13 mm off.
- **Necks:** the Alder man's, the Human man's, the Alder woman's and the Halfling woman's. No collar leaves pale chips of throat out any more, on anybody. The Frosk man's collar lies down under his throat, which used to come through it, and the fine shirt has no painted skin in its open neck.
- **One plain shirt for all fourteen bodies,** under every plain dye and the healer's linen. It goes into the waistband of both skirts.
- **Long hair lies on what is worn:** all the way down on a shirt, part of the way over a cloak, plate or a tabard. Ribbons and beads go along.
- **Hands hang outside the clothes.** "the frosk woman from your sheet has her left hand hidden inside the skirt": hers, and a little of everybody's left one. A flap on her left sleeve is gone too.
- **Still open:** the fine shirt and the quilted coat hang over a skirt as before. The Frosk man's throat still comes through the collars of the quilted coat, the leather and the mail, as it did before. Under a cloak the Alder man's and the Minou man's shirts stand open at the throat.
- [How it was made, and its flaws](clothing.md#the-plain-shirt) · [Tests and a Mac route](playtesting.md#after-0119--a-new-shirt-and-faces-for-the-alder-men)

## 0.119 · There was a whole hill · 2 January

**Creator direction.** "Copper Kettle for sure. Yes build the grumbling and Corrie's first job, and the small repairs as well." These are the first steps of [the review below](#after-0118--a-review-of-goals--2-january).

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.119.0`, protocol 110, archive 36 and tile check `d86ef9b6f557`, the last two as in 0.118.

- **The village grumbles** about the barley it no longer gets: Nib, Orris, Hale and Maud, to you and to each other. Nobody names the hive.
- **Orris can be asked.** Below 35 ranks he says to stay away. From 35 he says where Corrie stands.
- **Corrie would like a dozen fewer.** Any redjaw that still teaches you counts, asked or not. The thanks are one lesson's worth of experience, once, which the amulet doesn't multiply and nothing can swallow. People hear of it by name.
- **No marker and no count.** Ask how it goes and you get an answer in words. The key items (K) say who wants it.
- **The inn is the Copper Kettle** everywhere, and nine more small things from the review are put right.
- **When your training materials run out the log says so,** who has more and whether to look in the ledger, and again each time experience is lost for it. That it is lost stays, at the creator's word.
- [Choices](decisions.md#2-january--there-was-a-whole-hill) · [How it works](technical-architecture.md#0119--the-lost-barley) · [Tests and a Mac route](playtesting.md#0119--there-was-a-whole-hill)

## After 0.118 · A review of goals · 2 January

**Requested by the creator:** people in Pebblewick who complain about the hive, a quest to thin the redjaws, one for the Queen, and other goals, without becoming "a theme park". A page to read. Its first step is built in [0.119](#0119--there-was-a-whole-hill--2-january), and the floors, the Queen, the rumours and the hurt in [0.122](#0122--heard-anything--2-january). The rest is undecided.

- **Where goals run out:** between about 100 and 500 ranks almost nobody says where to go. The hive's four floors fit exactly there.
- **Proposed first:** the village grumbles about its lost barley, and Corrie at the hole wants about twelve redjaws fewer, once, for a lesson's worth of experience. The floors and the Queen come after.
- **A review of the first evening by ChatGPT,** passed on by the creator as things to look at, was checked point by point. Ten small things in it are still true.
- **The beta's amulet hides the first evening.** With it one rat is the first lesson and two mill rats are enough for Varn, so newcomers should be watched without it.
- [The review](review-0.118-goals.md), with four questions for the creator

## 0.118 · How do you feel? · 2 January

**Creator direction.** "you're tasked with an incredibly important feature: emotes. please spec and build some basic emotes for our players to use to express themselves and their characters."

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.118.0`, protocol 109, archive 36 and tile check `d86ef9b6f557`, the last two as in 0.116.1. Nothing is saved.

![The panel, and four friends by the font](art/interface/emotes-panel.jpg)

- **Twelve emotes in a panel of their own,** on T or the button beside Chat and Activity. T held with a number is the quick way, and the bar keeps its numbers. Or typed: `/wave Thorn`.
- **"emotes should be in their own panel probably?"** The creator said so of the first version, which stood in the bar's place. [Why it is as it is](emotes.md#the-panel)
- **For every people and body,** with what they carry, at a walk, at a run and sitting down.
- **For whoever is selected,** or for everybody near. They read of it in the chat.
- **`/me`** for anything there is no gesture for.
- **Only for company.** No emote does anything else, and the server decides who may.
- [The spec](emotes.md), with four questions for the creator · [Choices](decisions.md#2-january--emotes) · [How it works](technical-architecture.md#0118--emotes) · [Tests and a Mac route](playtesting.md#0118--how-do-you-feel)

## After 0.117 · What stands across an edge · 2 January

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. Only the game itself changes, mostly in solo play: version, protocol, archive and tile check as in 0.117, no save, and nobody has to update together.

- **Alone, what reaches over the edge of a map tile is there for everybody** before they come near. Residents at Sinners Refuge walked through a corner by up to 0.87 m where the next tile hadn't been touched. A traveller could as well, but the grass nearly always saved them, by luck.
- **The ground round the traveller is made ready on another processor core,** as far ahead as the server does it. A step costs what it did, and laying out a tile costs the main thread a third.
- **Left alone:** along some shores, where two tiles meet, people stop dead where they would otherwise slide. Older than this, and on the server too.
- How it works: [at an edge](technical-architecture.md#042--the-penobay-reach-stage-1), [read ahead](technical-architecture.md#063--tiles-made-on-another-core) · [Tests and a Mac route](playtesting.md#after-0117--what-stands-across-an-edge)

## 0.117 · Holding on · 2 January

**Creator direction.** "we need to make fighting and healing a bit more sticky. hard to hold your spot against a creature or a player when healing".

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.117.0`, protocol 108. Archive 36 and tile check `d86ef9b6f557` as in 0.116.1.

- **A hand on a friend stays there** while they step about and while the healer points somewhat to one side. A slip of less than 0.4 seconds costs nothing.
- **Pointing right at a friend mends them.** Until now it meant standing still beside them.
- **A creature is held up to 37° to the side,** where it was 15°. Click, the middle of the screen or a clear turn still let go.
- **Made-up players with shaky hands** mend 57 to 100% of the time beside three creatures, where it was 0 to 91%.
- **To watch on a Mac:** whether it holds too much, and whether the fighter minds a healer who is always there. In the simulation one who keeps stepping about landed up to 14% fewer blows.
- [Choices and numbers](decisions.md#2-january--holding-on) · [How it works](technical-architecture.md#0117--holding-on) · [Tests and a Mac route](playtesting.md#0117--holding-on)

## After 0.116.1 · A common dress · 2 January

**Creator direction.** "I'd like you to build a full standard dress for the women of each race. It should be a simple long dress with short sleeves and a low cut. Dye-able. Common dress could be the name."

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. Looks only: version, protocol, archive and tile check as in 0.116.1, no save, and nobody has to update together.

![The common dress on all seven women: undyed, and in madder and woad](art/clothing/dress.jpg)

- **One dress, fitted to all seven women.** To the ankles, sleeves to above the elbow, a round low neck, gathered at the waist. Undyed, in madder and in woad.
- **It is worn where a shirt is.** Trousers or a skirt stay on, and aren't seen until she takes it off.
- **Nobody can come by it yet.** When and how is the creator's to say. To try it, solo: **Shift+F12**, **All clothes**, then the character page.
- **The hide boots everybody starts in no longer come through a long skirt at a run.** They always had, and nobody had noted it.
- [Choices, and what is still open](decisions.md#2-january--a-common-dress) · [How it looks and its flaws](clothing.md#the-common-dress) · [Tests and a Mac route](playtesting.md#after-01161--a-common-dress)

## 0.116.1 · Half for fish · 2 January

**Creator direction.** "lower what Nib pays for fish".

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.116.1`, protocol 107, archive 36 and tile check `d86ef9b6f557` as in 0.116.

- **Fish fetch half.** Ten small ones for a glint, where it was five. An hour of fishing without a pause brings 15 to 33 glints, where it was 30 to 66. A newcomer's hunting brings 10 to 35.
- **Half is a stand-in,** because the creator named no number. It is `lots` in items.json.
- [Choices, and what is still open](decisions.md#2-january--half-for-fish) · [Tests and a Mac route](playtesting.md#01161--half-for-fish)

## 0.116 · A moon for everybody · 2 January

**Creator direction.** A new character had no amulet. Asked whether to keep it for those who choose a path: "we need to give it at the start. Some players choose to be just travellers as a supported playstyle". And: "we should make sure existing characters get their's delivered if they don't have one also".

**On `main` since 2 January,** at the creator's word. Built and tested on Linux, not tried on a Mac. **The published download is 0.115.0**, and this goes out with the next one. **Host and players update together.** Version `0.116.0`, protocol 106, archive 36 and tile check `d86ef9b6f557`, all but the first as in 0.115.1.

- **During a closed beta everybody has the Moonstone amulet,** new travelers from their first step ashore and older ones the next time they sign in. Nobody gets two.
- **It works for a Traveller as for anybody else,** also before they have a teacher: then what they learn is saved.
- **Published, it is the first version players' games fetch by themselves,** so it is also the first real trial of [0.115](#0115--the-last-big-download--2-january) on a Mac.
- [The decision](decisions.md#2-january--a-moon-for-everybody) · [Tests and a route](playtesting.md#0116--a-moon-for-everybody)

## 0.115.1 · What things cost · 2 January

**Creator direction.** "The mantle should represent something important, not just handed out so easily. Same with the capes." "We will spec to include them for specific factions or groups." Ten glints for the madder shirt and the oat pants, fifteen for the surf boots, ten for twenty bait, "maybe 200" for the canvas pack and "maybe 800" for the hide pack.

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.115.1`, protocol 106, archive 36 and tile check `d86ef9b6f557` as in 0.115.

- **Nobody sells or gives away a mantle or a cape.** Whoever has one keeps it. Vey has nothing for sale now, and Ula only maps.
- **Vey pays ten glints for the secret of Iri’s red,** where she gave the Ember mantle. That is a stand-in, not the creator's.
- **Nobody is sold what their people can’t wear.** Halflings and Frosk used to pay for boots and find out afterwards.
- **A pack is a long way off now.** At what a newcomer's hunting brings, 10 to 35 glints an hour without a pause, the canvas pack is 6 to 20 hours and the hide pack 23 to 80.
- [Choices, and what is still open](decisions.md#2-january--what-things-cost) · [Tests and a Mac route](playtesting.md#01151--what-things-cost)

## After 0.115 · Nobody cuts a corner · 2 January

**On `main` since 2 January,** at the creator's word. Built and tested on Linux, not tried on a Mac. Only how residents walk changes, on the server and in solo play: version, protocol, archive and tile check as in 0.115, no save, and nobody has to update together.

- **Residents no longer brush through corners.** The guard did in Pebblewick, about one day in 400, and some people at Sinners Refuge did every time. That turned GitHub's tests red by luck.
- **A day in `tests/folk.gd` has a number** and is the same every time, so what goes wrong can be looked at again.
- **It costs the server no more than before.**
- **Open then:** in solo play something across the edge of a map tile might not stop anybody until that tile had been touched. [Put right since](#after-0117--what-stands-across-an-edge--2-january).
- [How it works](technical-architecture.md#043--the-hour-the-residents-day-and-the-look) · [Tests](playtesting.md#after-0115--nobody-cuts-a-corner)

## 0.115 · The last big download · 2 January

**Creator direction.** "the clients should auto update now correct?" They didn't. Then: "Build auto updates". And, of the server: "we probably don't need to maintain the mac or windows servers now."

**On `main` since 2 January.** Built and tested on Linux, not tried on a Mac or on Windows. **[Published](https://github.com/jssblngr/mmoconcept/releases/tag/v0.115.0) the same day.** The published server and the published Linux game were tried together, and 0.113.0 was updated to it on a pretend rented server. Version `0.115.0`, protocol 105, archive 36 and tile check `d86ef9b6f557`, all but the first as in 0.114.

![The gate, while the game fetches the newer version](art/interface/update.jpg)

- **A player's game follows the server.** It asks at its start which version the server runs, fetches what has changed from this repository's releases page, closes, and opens again. What was installed is never touched: the update is laid over it at each start.
- **How much that is:** 0.8 MB from the published 0.113.0 to 0.114.0, in place of 800.
- **It can't be stuck for long.** Three starts that don't reach the gate, and the installed version comes back and says so. If the server goes back, so can the game, with a button.
- **Every release carries its update.** GitHub makes it from the one before, out of what Git says has changed. Where that can't be done (a new Godot, or a change to `project.godot`, `start.gd` or `start.tscn`) the gate sends people to the download page.
- **Everybody needs one more whole download,** this one.
- **A host can give people time:** `update.sh in 15` tells everybody in the world now, at 5 minutes and at 1, and can be called off.
- **The server is packaged for Linux alone.** Host Kettlewick.command still runs one on a Mac from the project folder.
- [Choices, and what is still open](decisions.md#2-january--games-that-update-themselves) · [How it works](technical-architecture.md#0115--updates) · [Tests and a route](playtesting.md#0115--the-last-big-download) · [For hosts](host-guide.md#how-players-follow)

## After 0.114 · Glass on the run · 2 January

**Creator direction.** "the rats below deck don't make sounds when you attack them". "The marigold splash screen when you sleep has a shaking to it. it gave me a headache. Just make it static :)" And: "if leaving certain panels open, but I'm actively running, the running + cursor should continue over those panels. Also maybe while actively moving, those panels become translucent? And solid if I'm not running and clicking on them?", with "Push back if my ideas aren't sound".

**On `main` since 2 January,** at the creator's word and before trying it. Built and tested on Linux, not tried on a Mac. Only the game itself changes: version, protocol, archive and tile check as in 0.114, no save, and nobody has to update together.

![The map and the satchel, standing and running](art/interface/glass.jpg)

- **Windows left open are glass while you run.** The world shows through, and the pointer steers and clicks through them. A click stops you, as anywhere. Then they are solid, and the next click is for what is in them.
- **The price:** nothing in the satchel can be used on the run any more without stopping first. The bar and its numbers can.
- **Three things that stood in the way of leaving them open are gone.** A number pressed on the run no longer puts what the pointer is on into that place of the bar. The bar can't be rearranged on the run. And a Healer can mend themselves with a window open.
- **The picture while you sleep stands still.**
- **Aboard ship there is something to hear in shared play.** There was nothing at all, no rats, no blade and no steps, and F8, F1 and F2 did nothing. Alone it was always right.
- [Choices, and what is still open](decisions.md#2-january--glass-on-the-run) · [How it works](technical-architecture.md#after-0114--glass-on-the-run) · [Tests and a Mac route](playtesting.md#after-0114--glass-on-the-run)

## 0.114 · A piece of the moon · 2 January

**Creator direction.** For the closed beta: "I'd like to be able to progress to high end within a few days or a week", by a piece of jewellery with "huge exp bonuses". And: "testers do not keep their ranks when the beta ends, and ranks may reset several times throughout the closed beta also in order to test things. After closed beta, they retain their necklace but it no longer gives a bonus." Then, of what it should be: "a small chunk of moon", named Moonstone Amulet.

**On `main` since 2 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.114.0`, protocol 105, archive 36, tile check `d86ef9b6f557`, on top of 0.113. **Once 0.114 has saved a traveler, older versions can't open them.**

![The amulet in the satchel, during the beta and afterwards](art/interface/amulet.jpg)

- **A Moonstone amulet,** worn at the neck. Everybody gets one, once, while the beta lasts (until 0.116 only those with a path). With it on everything teaches many times over, nothing learned is lost, and when a set of lessons runs out it goes on to whatever in the ledger they know least.
- **Off until a host turns it on:** `beta_bonus=25` in `server.cfg`. Back at 1 the amulet is a keepsake, plain stone and no longer blue, and nobody new gets one. It does nothing in solo play.
- **`reset-ranks NAME` or `reset-ranks everyone`,** for the host alone. Ranks go, everything else stays, and a backup is made before the second.
- **How fast that is:** bots in mixed company reached 500 ranks in 9 to 11 hours of play and 1,000 in 27 to 37, with the rules of 0.102. [The review](review-0.99-beta.md) has the rest, and what it means for groups and for people alone.
- [Choices, and what is still open](decisions.md#2-january--a-piece-of-the-moon) · [How it works](technical-architecture.md#0114--the-moonstone-amulet) · [Tests and a Mac route](playtesting.md#0114--a-piece-of-the-moon) · [How to run a beta](host-guide.md#a-closed-beta)

## 0.113 · Both hands · 1 January

**Creator direction.** "I think tools should just take up a regular inventory space and need to be equipped in your weapon slot. Fishing lures and bait can either be used directly from the inventory, or equipped as ranged ammo. Should have a ranged ammo spot. A fishing pole takes two hands to wield." Shown the plan below and its risk: "Map and tools".

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.113.0`, protocol 104, archive 35, tile check `d86ef9b6f557`, on top of 0.112.

![The rod in the satchel, in both hands, and what is on its hook](art/interface/tools.jpg)

- **A rod or a bow is an item like any other** and takes one space, in the hands or not. So there is always room to put it away.
- **In use it is in both hands,** where the weapon otherwise is. A torch or an ember is put by. A weapon drawn, a torch lit or a blow struck ends the fishing.
- **E by the water still does everything:** takes the rod out and casts. The rod stays in hand until something else is wanted. It can also go on the bar.
- **Ammo** has a place on the character page and at the belt. Bait or a lure stays in the satchel, and **Use** puts it on the hook, where it stays when one comes back another day. The bow’s arrows are there too, free as before.
- **What is lent can be given back** and lent again. It can lie in the sea chest. It can’t be sold or set down.
- **Older travelers** find theirs in the satchel, or in the sea chest when there was no room.
- [Choices, and what is still open](decisions.md#1-january--both-hands) · [How it works](technical-architecture.md#0113--tools) · [Tests and a Mac route](playtesting.md#0113--both-hands)

**The risk is space.** A rod, a bow, bait and a lure fill four of a newcomer’s eight spaces.

## 0.112 · The Long Think · 1 January

**Creator direction.** "Add a prison to Fort Rostock. Should be large enough to house several players. Will need a few guards and a sectioned off area where the cells are. Also some solitary confinement cells where GMs will be able to send naughty players." Then, to the session that built the game master's panel, of "sending naughty players to solitary confinement or to a regular prison cell": "A regular prison cell might be set with a timer or something." A game master may do it for "up to 1 day".

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.112.0`, protocol 103, archive 34, tile check `d86ef9b6f557`, on top of 0.111. No traveler's save changes.

![The guard room, the bars and both kinds of cell](art/frontier/gaol.jpg)

- **A house to walk into,** 20 by 10 metres, in the corner of the fort by the south gate. The people there call it the Long Think. A guard room with a fire, then bars right across with a gate in them, and the cells behind.
- **Four cells with bars,** two bunks each. They never lock, so nobody can shut anybody in.
- **Four cells with doors,** for one each. They have no way in or out on foot.
- **Three keepers:** Gunda by the fire, Quill at the bars, Sorrel by the doors.
- **Two ways to be kept.** Behind bars one has the run of the four open cells and the passage, with whoever else is there, and is put back on going past the gate. In solitary one is alone behind a door.
- **[A game master](art/interface/gamemaster.jpg) sends somebody to either from their panel,** for 30 minutes, 2 hours or a day, and can let them out again. It asks first.
- **The host can do it in the server's window,** up to 30 days and with a reason: `jail NAME [TIME] [reason]` for behind bars, `solitary NAME [TIME] [reason]`, `free NAME` and `jailed`. What the host decided no game master can change ([host guide](host-guide.md#sending-somebody-to-the-gaol)).
- One cabin of the fort stands in the south-east corner now, and a cart has moved.
- [Choices, and what is still open](decisions.md#1-january--the-long-think) · [How it works](technical-architecture.md#0112--the-gaol) · [Tests](playtesting.md#0112--the-long-think)

## After 0.111 · Names that are spoken for · 1 January

**Creator direction.** "should NPC names be restricted for players in character creation?" Then: "Close the name gaps".

**On `main` since 1 January,** at the creator's word. Built and tested on Linux, not tried on a Mac. Only the server changes: no version, protocol, archive or tile check, and no save.

- **Lull, Josune, the Marigold's people, the creatures with a name, Pebblewick, Gm and Gamemaster** can't be taken by a new traveler any more. The rest already couldn't.
- **Read from the game's own files,** so new people are covered by themselves.
- **Travelers who have such a name keep it.**
- [Choices](decisions.md#1-january--names-that-are-spoken-for) · [Tests, and a Mac route](playtesting.md#after-0111--names-that-are-spoken-for)

## After 0.111 · A map to keep in sight · 1 January

**Creator direction.** "I’d also like the map to be moveable and resizable, and a slider to set transparency. Think the FFXIV map that some players leave on screen while moving around."

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. Version, protocol, archive and tile check as in 0.111, and no save changes.

- **[The map](art/map/loose.jpg) opens beside the others as before,** until somebody takes it by the top or pulls at an edge. Then it is loose: it keeps its place, and only M and its cross close it.
- **Any size** from 250 × 230 up to the whole screen, and from solid down to 15%.
- **For steering it isn’t there.** The pointer steers over it, and a click or the bow’s button goes through to the world. Dragging it no longer stops you, docked or loose: you keep to your way.
- **Kept on the computer,** for all travelers, in a corner on any screen if it was put in a corner.
- **A map bought while it is open** lifts its fog there and then.
- [Choices, and what is still open](decisions.md#1-january--a-map-to-keep-in-sight) · [How it works](technical-architecture.md#after-0111--the-loose-map) · [Tests](playtesting.md#after-0111--a-map-to-keep-in-sight)

## After 0.111 · A server that stays up · 1 January

**Creator direction.** "I feel like we may be at the point where having it persistent would help with testing and improving the game." Something "usable for maybe 100 players", though "I'll realistically probably only get a few". Then: "Build update & backup".

**On `main` since 1 January,** at the creator's word. Hosts get it with the first release after 0.106.0, which is to be [0.113.0](releases/0.113.0.md). Built and tested on Linux, not tried on a Mac or on a rented server. Tools and the host guide only. Nothing in the game has changed, nor its version.

- **`sudo /opt/clearing/update.sh`** puts the newest published version on a Linux server. If that doesn't come up or loses anybody, the old version and its world come back by themselves. `undo` goes back later. On a bare server it installs one.
- **Back Up Kettlewick.command** has your Mac fetch the server's backups, at once and then every night. The key it uses can do nothing else on the server.
- **The [host guide](host-guide.md#which-one-to-rent) has today's prices** and what each computer might hold. A hundred people [still fit](playtesting.md#a-hundred-people-in-0106), with less to spare than in 0.79.
- **A server of 0.106.0 has to be updated first** before its backups can be fetched.
- [What was tested, and a Mac route](playtesting.md#a-rented-server-kept-up-and-copied) · [Why it is so](decisions.md#1-january--a-server-that-stays-up)

## 0.111 · Who a game master is · 1 January

**Creator direction.** "improve the cloaked figure. You can see the sphere face under the cloak. Make that darker under the cloak." Then "a clone of the cloaked figure and spice it up some", with "glow effects coming from the hands or something to set them apart as another entity", "some kind of lore about what game masters are inside the universe that explains how they come and go", and "a teleport in/out animation for when GMs arrive and depart".

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.111.0`, protocol 102, archive 34, tile check still `e8e5334dd43e`, on top of 0.110.

![Under the hood before and now](art/evenfolk/hood.jpg)

- **There is nobody under the hood.** The ball is gone. What one sees there is dark at any hour, from any side.
- **[A game master has a figure of their own.](art/evenfolk/figure.jpg)** A coat like the evening sky, a deeper hood with stars far back in it, three linked rings on the back, and light in both hands: the Sun's in the right, the Moon's in the left. Motes stay in the air where the hands have been. After dark it lights the ground a little.
- **[They are seen to come and go.](art/evenfolk/passing.jpg)** It gets dark about one spot, the ground opens on stars, and they rise out of it or sink into it.
- **The cloak on a game master's own list,** and `cloak NAME` in the server window, give the new figure now. The plain hooded one is only for newcomers aboard ship. It is a look: what they can do is [0.110](#0110--the-game-masters-panel).
- **Going unseen in it looks like leaving.** To everybody near, the ground takes them, and they come up again when they are seen again.
- **They are [the Evenfolk](lore.md#the-evenfolk).** The name is the creator's choice. The story behind it, that they gave back more than they ever borrowed, is a proposal, and nobody in the game speaks of them yet.
- [Choices, and what is still open](decisions.md#1-january--who-a-game-master-is) · [How it works](technical-architecture.md#0111--who-a-game-master-is) · [Tests](playtesting.md#0111--who-a-game-master-is)

## 0.110 · The game master's panel · 1 January

**Creator direction.** "let's build the gm powers for the live server using a similar shift-f12 panel", knowing that it changes the rule about admin commands on the network. Then, the same day: "GMs can be invisible, so they can spy on players :)" and "able to teleport people, even groups of people".

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.110.0`, protocol 101, archive 34, tile check still `e8e5334dd43e`, on top of 0.109.

- **The host makes somebody a game master** in the server's own console: `gm ACCOUNT`, and `gm ACCOUNT off`. Nothing in the game can.
- **[Shift+F12 is then their list](art/interface/gamemaster.jpg):** nothing hurts, places, the hour and the sky for everybody, and for one player: go to them, bring them, send them to a place, raise them, get them unstuck, send them away. Everybody within 15 metres can be sent to a place at once. And a line for everybody.
- **Unseen,** they are for everybody else as if signed out. They can only look, listen and go about.
- **Nobody gains by it.** While nothing can hurt them they learn nothing, no creature minds them, and what they bring down leaves nothing. Nothing can be given away.
- **Every use is in the server's log,** and whoever it is done to is told by whom.
- **Accounts, invitations, backups and stopping the server** stay in the console.
- In `Kettlewick.command`, type 4 to make Mara one.
- [Choices, and what is still open](decisions.md#1-january--the-game-masters-panel) · [How it works](technical-architecture.md#0110--the-game-masters-panel) · [Tests](playtesting.md#0110--the-game-masters-panel)

## 0.109 · Who wants what · 1 January

**Creator direction.** "The items you pick up disappear, so you need to remember what you picked up and who asked for what. They should be stored in a key items window." "Character and Satchel can probably stay together. Abilities and Ledger in their own separate window. Map is it’s own window. Travellers/Social becomes it’s own window." Then: "move the activity/combat log down to where the text/chat is, maybe as a separate tab", and "I don’t see the borrowed fishing rod in my inventory anywhere?"

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.109.0`, protocol 100, archive 34, tile check still `e8e5334dd43e`, on top of 0.107 and the steadier running. No save changes.

- **[Key items](art/interface/key-items.jpg) (K)** is the third tab beside the satchel. In your pocket, still to find, and your tools. Whose a thing is stays open until its owner has said that they miss it.
- **Who wants a thing is remembered as long as you have it.** Until now that was forgotten at midnight, while the thing stayed.
- **The rod was nowhere to be seen** because a loan is a mark on the traveler and no item. The same was true of the bow and the heavy hilt. All of them are on the page now.
- **Four windows,** which stand side by side. Two fit on a 1280 wide screen and on the Air. The buttons at the lower right stand in the same groups.
- **The log is with the chat** at the lower left, in solo play as well. Folded, both kinds show as they come. The tabs **Chat** and **Activity** each open the last 80 lines. Until now the log kept three.
- **A friend’s fall** is told once on the screen, not twice.
- [Choices, and what is still open](decisions.md#1-january--who-wants-what) · [How it works](technical-architecture.md#0109--windows-key-items-and-the-log) · [Tests](playtesting.md#0109--who-wants-what)

## After 0.107 · Steadier running · 1 January

**Creator direction.** "slight hiccups when running still. [...] Every few seconds, the screen jerks a few pixels."

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. Version and protocol stay as they are, so clients and servers of 0.107.0 from before and after go together.

- **The engine's own smoothing of frame times is off.** On most displays it made one picture every few seconds move on by two.
- **The server comes back to ticks it has missed,** and what waits for it from the time of loading is gone as soon as somebody stands still.
- **The launchers no longer hold the picture to 60** beside the display's own clock.
- **F3 says how often the server put you right,** so that the next such fault can be told apart by looking.
- [What was measured, and a Mac route](playtesting.md#after-0107--steadier-running)

## After 0.107 · How many can be drawn · 1 January

**Creator direction.** To draw only the nearest so many once a fight grows too large. Measured first: "Add the Mac test".

**On `main` since 1 January,** at the creator's word.

- **Battle Kettlewick.command has a third choice, `n`.** It draws everybody, the nearest 100, 60 and 40, then nobody, and says where the time of each picture goes. **Nothing in the game has changed,** nor its version.
- **Needs the Mac,** about three minutes: [the route](playtesting.md#how-many-figures-a-computer-can-draw).
- **What it decides:** whether simple figures for the rest of a crowd are worth building. [Why not simply leave them out](decisions.md#1-january--only-the-nearest-drawn)

## After 0.107 · The Marigold by night · 1 January

**Creator direction.** "Please rebuild the Marigold splash screen after you go to your bunk in the opening/tutorial area. Looks a little poor artistically. Use Nano Banana to make a really nice introductory image to the game." And: "if you talk to the captain after landing, you can still ask 'when do we land?' and she states 'when we get there'. Should change that :)"

**On `main` since 1 January.** The creator saw a picture of it and put it there before trying it. Built and tested on Linux, not tried on a Mac. Version, protocol, archive and tile check are as in 0.107, so nobody has to update together.

![As it is in the game](art/passage/asleep.jpg)

- **A painting in place of a picture of the game.** She is under way by moonlight with only the captain awake, and the lighthouse and Pebblewick are ahead. [How it was made, and what is in it](art/passage/landfall/README.md).
- **It is shown at full strength,** where the old one was dimmed by a third for the words. They stand lower now, on dark water, and the view drew very slowly nearer to the land, until [2 January](#after-0114--glass-on-the-run--2-january). The sleep takes a second and a half longer, so that there is time to look.
- **It is in memory only while somebody is aboard.** The old one was there for everybody, always.
- **The captain's questions** are in three lists: always, at sea, in port. In port she can be asked where she goes now. Nobody else aboard had the same trouble.
- [Choices](decisions.md#1-january--the-marigold-by-night) · [Tests](playtesting.md#after-0107--the-marigold-by-night)

**Mac route, two minutes, solo.** In [playtesting](playtesting.md#after-0107--the-marigold-by-night).

## On an iPhone, to try it · 31 December

**Creator direction.** "want to build an ios client as a proof of concept?" And for the bow: "one tap drag - character follows your finger. put another finger down to act as a right click and aim towards that second finger".

**On `main` since 2 January** ([what changed for that](#after-0124--one-button-for-a-release--2-january)). Tested on Linux. On the creator's Mac it was packed, and Xcode 27.3 built it unsigned, on 31 December. **It runs on the creator's iPhone 16 Plus** since the same day: "running better than I expected".

- **A stick under the thumb** has taken the place of running toward the finger, which "didn't translate as well as I would have liked". Tried on the phone by the creator: **"works great!"** Aiming the bow is "a little difficult because you can't see what's under your finger", which the creator takes as "a fair trade off". **To compare, not yet tried on a phone:** System, Settings, *Aiming a bow*, Stick.
- **[How to put it on a phone, what fingers do, and what is given up](ios.md).** One script does it: `sh tools/ios.sh`.
- **Try it in a window first:** double-click **Phone Kettlewick.command**.
- **For the Mac as well:** in place of "20 arrows" there is a small arrow and the number over the satchel, while the bow is in hand.
- **Still to find out:** how fast and how warm it is after fifteen minutes, in rain and in the hive, and how it does on a smaller phone.
- [Choices, and what is still open](decisions.md#31-december--on-a-phone) · [How it works](technical-architecture.md#on-an-iphone-or-ipad) · [Tests](playtesting.md#on-an-iphone-or-ipad)

## 0.107 · The rest of the map · 1 January

**Creator direction.** Maps that lift the fog, for the rest of the world: "we should spec out where to buy these", then "Build all six".

**On `main` since 1 January.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together,** and the published downloads are still 0.106.0. Version `0.107.0`, protocol 98, archive 34, tile check still `e8e5334dd43e`, on top of 0.106.

- **Six more maps to buy,** from [Mab, Aldous, Dov, Wynn, Tam and Marl](maps-for-sale.md), for 8 to 14 glints. With those of Ula and Orris, the fog can lift from nearly all that can be walked.
- **The line under the map says who has the one you need.** It used to send everybody to Ula.
- **Ula and Oswin** each have one thing more to be asked.
- **Left in fog on purpose:** the deep woods, Smuggler's Rest and Ebbrock.
- [Choices, and what is still open](decisions.md#1-january--the-rest-of-the-map) · [How it works](technical-architecture.md#0107--the-rest-of-the-map) · [Tests](playtesting.md#0107--the-rest-of-the-map)

## 0.106 · Anywhere at once · 1 January

**Creator direction.** "want to prep a current release for github to try with some friends", "including server", and "can we make it so any login can have the dev console to teleport also?"

**On `main` and published as a [release](https://github.com/jssblngr/mmoconcept/releases/tag/v0.106.0) on 1 January,** at the creator’s word. Built and tested on Linux, not tried on a Mac or on Windows. **Host and players update together.** Version `0.106.0`, protocol 97, archive 34, tile check still `e8e5334dd43e`, on top of 0.105.

- **`teleport=true` in server.cfg** gives everybody who signs in the list of places, under Shift+F12. It is off unless the host turns it on. A development server always has it, so `Kettlewick.command` shows it.
- **Nothing else of the panel** is there in shared play.
- **The first packaged downloads since 0.36.3.** Each is about 800 MB, where 0.36.3 was 55 to 87. Nearly all of it is the painted people and their clothes. [Notes](releases/0.106.0.md).
- **A map for the creator, after the release:** [landmarks and hunting rings round Pebblewick](hunting.md#where-around-pebblewick). It gives away where to hunt, so it stays out of the player guide.
- **Each download has CREDITS.txt now,** because the icons ask for their makers to be named.
- [Choices, and what is still open](decisions.md#1-january--anywhere-at-once) · [How it works](technical-architecture.md#0106--anywhere-at-once) · [Tests](playtesting.md#0106--anywhere-at-once)

## 0.105 · Lying fallow · 30 December

**Creator direction.** An underground place, "built with the purpose to protect people from the moon's influence on their dreams". Whoever signs out there gains a little experience, "not as much as they could potentially get being a lucid, but not nothing, either", and "you cannot be summoned". It takes the place of a switch for refusing to be brought along.

**On `main` since 30 December.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.105.0`, protocol 96, archive 34, tile check `e8e5334dd43e`, on top of 0.104.

- **[The Fallow](art/fallow/door.jpg)** is a low hump with a door in the one field of South Farms that nobody sows. [Below](art/fallow/hall.jpg) are a hall and two rooms, with ten beds cut in the clay. **Moll** keeps it.
- **Whoever signs out down there can't be brought along.** Friends read "lies fallow" beside their name, and find only earth.
- **A little of what they did settles meanwhile:** at most 300 in a day, and never more in all than a tenth of what they learned by playing.
- **No light goes further than the last step,** no creature comes in, and a lucid is gone at the door.
- **Ena says something** to whoever has been dreamt of for the first time, which is how most people will hear of it. Three others say something to whoever has slept there.
- **Solo play has the place,** but nothing settles there.
- [Choices, and what is still open](decisions.md#30-december--lying-fallow) · [How it works](technical-architecture.md#0105--lying-fallow) · [Tests](playtesting.md#0105--lying-fallow)

## 0.104 · Waking up · 29 December

**Creator direction.** "What happens when your friend logs back in?" They feel "as though they've suddenly woken up from a deep dream but can't remember it", and hear what they earned. Whoever has the lucid is told that "it will depart soon (5min), unless the lucid is within a close distance (a couple screens) of the corresponding player. Both can never exist in the same place at the same time."

**On `main` since 30 December.** The creator put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.104.0`, protocol 95, archive 34, tile check still `79607d6d04d4`, on top of 0.103. Shared play only.

- **Five minutes,** one on a development server, in which the lucid grows paler for whoever dreams them. Until now they were gone the moment the friend signed in, even out of a fight.
- **A minute more at most** if there is a fight, or somebody lies there, when the time is up.
- **Never nearer than 100 metres** to their friend. Nobody is shown others further off than 50, so nobody can see both.
- **Any number of people can dream of the same friend,** side by side.
- **A friend learns the same in a day whether one dreams of them or twenty,** and at most what about ten minutes of hunting bring. Until now only a lesson was the limit, and a veteran's lesson can take two hours.
- **The friend remembers a face,** and is told if they learned anything. That second line was missing until now.
- **They learn nothing asleep any more** once they are awake.
- [Choices, and what is still open](decisions.md#29-december--waking-up) · [How it works](technical-architecture.md#0104--waking-up) · [Tests](playtesting.md#0104--waking-up)

## 0.103 · One key for all of it · 29 December

**Creator direction.** "So many random keybinds and buttons presses, especially for our solo dev mode. Can we please move all of the dev actions into a single organized panel under one button". Then: "how about shift f12 instead."

**On `main` since 29 December.** The creator saw a picture of it and put it there before trying it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.103.0`, protocol 94, archive 34, tile check still `79607d6d04d4`, on top of 0.102. Solo play only, but for one button on a private development server.

- **Shift+F12 opens one panel** at the right, with all that had a key, in six groups. Point at a button to read what it does. What is switched on is gold, and what can't be done now is grey and says why.
- **An orange mark** is on whatever the save keeps. **Erase everything** asks, with its answer in another place than the button.
- **The old keys are gone.** Older routes on these pages still name them: [which button each one is now](dev-panel.md#which-key-is-which-button).
- **F3 and F4 stay on their keys,** and are on the panel as well.
- **F7 on a private development server** is there as well, as the only thing of it. On any other server the panel doesn't open.
- **The list of places** was wider than a window of 1280 and lay over the bar. It fits now.
- [Choices, and what is still open](decisions.md#29-december--one-key-for-all-of-it) · [How it works](technical-architecture.md#0103--the-development-panel) · [Tests](playtesting.md#0103--one-key-for-all-of-it)

**The same panel for a game master** on the live server came with [0.110](#0110--the-game-masters-panel--1-january).

## 0.102 · At your word · 29 December

**Creator direction.** "the ability to control a lucid for a short time, as well as some basic controls that appear in a small toolbar: stand still, follow closely and don't attack, act normally", above the normal actions. And: "consider ways this breaks: you steer a lucid into a difficult spot and tell them to stand still and then walk away."

**On `main` since 29 December,** together with 0.101. The creator put it there before playing it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.102.0`, protocol 93, archive 34, tile check still `79607d6d04d4`, on top of 0.100. Shared play only.

- **A small row above the bar while a lucid walks with you,** on the keys after the bar's own: 7 as they see fit, 8 stay close, 9 wait here, 0 lead them. No other key is new.
- **Leading:** for 20 seconds you steer them, the view goes with them, and you stand still with your eyes closed. A blow opens them, and so do Esc and anything you do yourself. Then 30 seconds of rest.
- **Left somewhere and called,** they walk back the way they went. If they get no further they are simply there, after 20 seconds at most. Go further than 35 metres, about as far as you can see them, and they come by themselves.
- **Nobody is blocked by a lucid any more.** Everybody walks through them.
- [Choices, and what is still open](decisions.md#29-december--at-your-word) · [How it works](technical-architecture.md#0102--orders-for-whoever-walks-with-you) · [Tests](playtesting.md#0102--at-your-word)

## 0.101 · Fast asleep · 29 December

**Creator direction.** "let's build it with one friend to start", and "a system that allows you to summon more than one person based on some major milestones". Only travelers of other accounts, in the shape of their own training but at your measure, and they learn a little by it, as from a share.

**On `main` since 29 December, with 0.102.** It never was there by itself. Built and tested on Linux, not tried on a Mac, and no person has played with one. **Host and players update together.** Shared play only.

- **A friend who is signed out can walk with you in their sleep,** as their *lucid*. Travelers page (O), choose the friend, **Bring along**. Or `/lucid Name` and `/unlucid`.
- **As strong as you are,** whoever it is. A newcomer and a veteran of a thousand ranks do about equally well beside you.
- **They follow, fight what is after you, mend and raise.** They start nothing, win nothing, and are no company for a teacher.
- **They learn a tenth,** out of what you learn, up to about a lesson a day, and hear of it when they sign in.
- **One at a time.** Whoever stands at the fall of Old Marrow with one more real traveler, or of the hive's Queen with two more, has that kept in their save from now on. It opens a second and a third place once `most` in [lucid.json](../game/data/lucid.json) is raised.
- [Choices, and what is still open](decisions.md#29-december--fast-asleep) · [How it works](technical-architecture.md#0101--friends-who-walk-in-their-sleep) · [Tests](playtesting.md#0101--fast-asleep)

**Mac route, ten minutes, `Kettlewick.command`.** In [playtesting](playtesting.md#0101--fast-asleep).

## 0.100 · Further north · 29 December

**Spoilers.** What players are told is in [What's new](whats-new.md).

**Creator direction.** "Lets expand our playable area all the way up to Longreach and Sinners Refuge. [...] This area should include new fauna and challenges, and interesting landmarks, etc. Build a world that you would want to live in and explore." With "some creative freedom". **Everything but the lakes and the name is a proposal,** built so that it can be walked through and changed: [the design, with spoilers](upper-lakes.md).

**On `main` since 29 December.** The creator put it there before playing it. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.100.0`, protocol 91, archive 34, and 276 new tiles: tile check `79607d6d04d4`.

- **The land** round Crosswind, Mudpool and the south of Longreach. One road in, the Long Carry, and one dark way back under the Blackspruce, so that it makes a round. About 30 km² can be walked on the first day now, where it was 25. Pebblewick to Sinners Refuge is 20 and a half minutes at a run.
- **Sinners Refuge:** a long house where everybody eats, seven cabins, eleven people, a wall where one chalks up what one did, warm pools to sit in, and the Earth's statue in a shawl. It stands where Longreach runs into Mudpool, which is a guess.
- **Thirteen places** along the ways, one every minute and a half or so. Two of them need two people, or somebody who stops and looks.
- **Nine new creatures:** caribou in one great herd, loons that answer each other from lake to lake, beavers, otters and camp jays, and four out of the loggers' tales, one of them with a name.
- **The canoe goes on** from Keg Lake as far as Longreach, through three more channels with banks and landings. The mist lies on Longreach now. Still for solo play.
- **The lakes that freeze by themselves** can be walked on at last, in the coldest weeks.
- [Choices](decisions.md#29-december--further-north) · [How it works](technical-architecture.md#0100--the-upper-lakes) · [Tests](playtesting.md#0100--further-north) · [Creatures](bestiary.md)

**Mac route, ten minutes, solo.** In [playtesting](playtesting.md#0100--further-north).

## 0.99 · The way to Keg Lake · 29 December

**Creator direction.** "Yes, build the channel", to a sketch of it and to turning the canoe round gently on Keg Lake.

**On `main` since 29 December.** Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.99.0`, protocol 90, archive 34, and new land in three tiles: tile check `aef23b23f904`. The canoe itself is still for solo play.

- **The channel between Talon Bend and Keg Lake,** 200 metres long and 60 wide, has banks like the river's: close trees and a high bank, a grey landing on either side, both mouths open.
- **Mist on Keg Lake** lies where the built land ends, by day and by night. The canoe comes round about 45 metres before it, and one line says so. Before, it stopped dead in open water.
- **F9 has "A canoe by the way to Keg Lake"** in the list, so nobody has to cross Talon Bend first.
- **The three channels further north** have no land yet. They get their banks when that is built.
- [Choices](decisions.md#29-december--the-way-to-keg-lake) · [How it works](technical-architecture.md#the-banks-of-a-river) · [Tests](playtesting.md#099--the-way-to-keg-lake)

**Mac route, five minutes, solo.** In [playtesting](playtesting.md#099--the-way-to-keg-lake).

## 0.98 · The banks of the river · 29 December

**Creator direction.** "you shouldn't be able to bring your canoe ashore just anywhere. Some riverbanks are too high or deeply forested. If that's not how the rivers/thoroughfares are currently, we should adjust them to be so." And of the first 800 metres: "Yes, do the whole river".

**On `main` since 29 December.** Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.98.0`, protocol 89, archive 34, and new land along the river: tile check `983cd55c3c01`. The canoe itself is still for solo play.

- **From Talon Bend to Tamarak** some banks are too high to land at and some too thick with trees. About seven places in ten stay open, among them two long quiet reaches, both bridges, the mill and every road.
- **Landings are pale grey shingle now,** by day and by night. The first 800 metres have it as well.
- **Whoever walks in the riverside woods stays visible.** Most trunks there are bare.
- **Water meets rock in a clean line,** at every shore. It used to climb a little way up the face.
- **High banks that face the camera** look like one piece of rock now, and no longer as if folded from paper. Only the painting changed: neither land nor protocol.
- [Choices](decisions.md#29-december--the-banks-of-the-river) · [How it works](technical-architecture.md#the-banks-of-a-river) · [Tests](playtesting.md#098--the-banks-of-the-river)

**Mac route, five minutes, solo.** In [playtesting](playtesting.md#098--the-banks-of-the-river).

## 0.97 · And for Fighters · 28 December

**Creator direction.** "i think this loan should only become available after like 500 total ranks, and then require a quest to unlock before those trainers will teach you." What a Fighter does for it is a proposal, built so that it can be tried.

**On `main` since 28 December.** Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.97.0`, protocol 88, archive 34, and new land in five tiles past Fort Rostock: tile check `749682fc1d70`. **Once 0.97 has saved a traveller, older versions can’t open them.**

- **Fighters can earn it and learn it now,** from 500 ranks on. It is one journey, 17 minutes at a run, and may be begun again as often as somebody likes.
- **By day a Fighter alone gets through.** Bots of 500 ranks, on the last and hardest part: 8 of 8. By night as well, which is easier than expected. [Figures](playtesting.md#097--and-for-fighters)
- **A pack of wolves has its den further from the lane** east of the fort.
- [What it is, with spoilers and a Mac route](teachers.md#what-a-fighter-does-first) · [Choices](decisions.md#28-december--and-for-fighters) · [How it works](technical-architecture.md#097--the-fighters-errand)

**Mac route, five minutes, solo.** It is on [the spoiler page](teachers.md#what-a-fighter-does-first), and begins with **Shift+E**. Nothing is saved while it is tried.

## 0.96 · Somebody found the way · 28 December

**Creator direction.** On what a healer has to do before anybody teaches them to borrow: "the healer's quest sounds too difficult." Of a shorter one: "I like it, but since it's shorter and easier, we should make healers repeat it 3 times with similarly short destinations, as long as it's clear where the healer needs to bring it."

**On `main` since 28 December.** Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.96.0`, protocol 87, archive 33, the land as in 0.94. **Once 0.96 has saved a traveller, older versions can’t open them.**

- **Healers can earn it and learn it now,** from 500 ranks on. For Fighters it stayed shut until 0.97.
- **It is three short walks,** two to three and a half minutes each at a run, in any order and over as many nights as somebody likes. None of it can fail, and nothing that is done is lost.
- **Alone or in company.** Bots of 500 ranks, by night, alone: 20 of 20 walks done. [Figures](playtesting.md#096--somebody-found-the-way)
- [What it is, with spoilers and a Mac route](teachers.md#what-a-healer-does-first) · [Choices](decisions.md#28-december--somebody-found-the-way) · [How it works](technical-architecture.md#096--the-healers-errand)

**Mac route, five minutes, solo.** It is on [the spoiler page](teachers.md#what-a-healer-does-first), and begins with **Shift+E**. Nothing is saved while it is tried.

## 0.95 · Something borrowed · 28 December

**Creator direction.** Of the idea: "The fighter and healer arcs pull those bonuses by taking a loan from across the spectrum?" Then: "Yes, borrow and pay is great." Of who lends to whom, the prices and the healer's gift: "like it! ship it!"

**On `main` since 28 December.** Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.95.0`, protocol 86, archive 32, the land as in 0.94. **Once 0.95 has saved a traveller, older versions can’t open them.**

![A Fighter who has borrowed, by day and by night, and a healer whose friends go on mending](art/borrowing/strip.jpg)

- **One key on the bar, fifteen seconds of it, two minutes of paying.**
- **A Fighter's blows are half as heavy again.** Then Balance comes back a quarter slower.
- **Whoever a healer touches goes on mending** when the hand lets go. Then the healer is cold, as after moonlight.
- **Signing out, falling or a crash** turns it into the whole debt, and the debt is paid only in the world.
- **It is worth keeping for when it's needed.** Bots, a company of three at 500, 1,000 and 2,000 ranks, 240 hard fights with an easy one before each: 112 won without, 98 when they borrowed whenever they could, 211 when they waited. [All of it](playtesting.md#095--something-borrowed)
- [Who teaches it, with spoilers](teachers.md#borrowing-from-next-door) · [Choices](decisions.md#28-december--something-borrowed) · [How it works](technical-architecture.md#095--borrowing)

**Not in it:** the scholars' part of it, which waits until sitting still is in the game, and a sound of its own.

**Nobody could learn it in 0.95.** The creator, 28 December: "i think this loan should only become available after like 500 total ranks, and then require a quest to unlock before those trainers will teach you." The 500 ranks are in. A healer's quest is in since 0.96, a Fighter's since 0.97.

**Mac route, five minutes, solo.**
1. Quit Godot, get the version, open the project once, let the import finish and quit. Then start the game as usual.
2. Press **F9** and choose **Moonpool Basin**. Press **Shift+B**: you are a Fighter of 500 ranks who can borrow, and the words at the lower left say on which key.
3. A big pale mossback sleeps about 90 metres south. Walk up, begin the fight, press the key and stay on it. Watch the Balance bar afterwards.
4. Press **R** to be well again and owe nothing. **F9**, **The Northern Forest**: a brown bear, about 85 metres east. Even with the key it's an even chance. **R** helps if you fall.
5. Press **Shift+B**: a healer, with three friends who are hurt. Press the key, touch each of them for a moment and step back.
6. Press **Shift+B** a third time. You are yourself again, and nothing of it was saved. Play on as you like.
7. *To judge:* does the moment feel big enough? Do you notice the bar turning pale? Are two minutes too long, or too short?

## 0.94 · The woods go on · 28 December

**Creator direction.** "Go ahead and create a version of the deep forest based on our lore and plan. Be creative and include some creepy areas with dead Requisite etc :)" On the packs of five to seven from about 900 m in: "yes".

**On `main` since 28 December.** A first version of the forest east of Fort Rostock. Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.94.0`, protocol 85, archive 31 as in 0.93, and a new land: tile check `26aca9ccfc54`. Everything about it, with a map, pictures and what is still open, is on [its spoiler page](deep-forest.md).

**Mac route, spoiler free, fifteen minutes, solo.** Quit Godot, get the version, open the project once, let the import finish and quit. Then start the game as usual, press F9 and choose "Fort Rostock, inside" (or walk there), take a torch, and go out by the new gate in its east wall. Go as far as you like. *To judge:* does it still run smoothly far in, and at which point did you want to turn round?

## 0.93 · Torches burn out · 28 December

**Creator direction.** "Yup lets build torches that burn out. Needs some indication that it's getting low. Maybe light gets dimmer/smaller the closer it gets to being burned out." And: "torches can last about one night. I think that's fair :)"

**On `main` since 28 December.** Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.93.0`, protocol 84, archive 31, the land as before. **Once 0.93 has saved a traveller, older versions can’t open them.**

![One torch: fresh, two thirds burned, low, guttering, out](art/torches/strip.jpg)

- **A torch burns for 36 minutes of being lit,** about the dark of one night. [All the numbers](decisions.md#28-december--torches-burn-out)
- **Its light gets smaller and redder** from 20 minutes on, and gutters for the last two. Everybody near sees the same.
- **F lights the next one from it.** New travellers have three, and whoever was here before gets two more.
- **Nib sells them for a glint.** After dark somebody in every settlement gives one to whoever has none.
- **Whatever minds a torch minds what it still gives.** With a fresh one nothing has changed. [Figures, with spoilers](bestiary.md#something-in-the-blackspruce)
- [How it works](technical-architecture.md#093--torches-burn-down) · [Checks](playtesting.md#093--torches-burn-out)

**Not in it:** making a torch yourself. Firewood and resin aren’t in the game yet.

**Mac route, ten minutes, solo.**
1. Quit Godot, pull `main`, open the project once, let the import finish and quit. Then start the game as usual.
2. Press **T** until it is night, and walk a little way out of the village, where no lamp stands. Press **F**.
3. Press **Shift+L**. The torch now burns a whole night in about a minute. Watch the light. When it gutters, press **F**.
4. Let the next ones burn out, all of them. Then go to Orris in the Copper Kettle and speak to him.
5. Press **Shift+L** again. Your own torches are back as they were. Play on as you like.
6. *To judge:* do you notice early enough that it's getting low? Is the last bit too dark? Is the crackling too loud, or too quiet?

## A canoe to try, solo · 28 December

**Creator direction.** "Let's start making some of that happen. I'd love to play with a canoe to start, even on one of the existing lakes :)"

**On `main` since 28 December, at the creator's word:** "merge it to main so I can try it". Built and tested on Linux, then paddled by the creator on the Mac. Version, protocol, saves and land as in 0.92.0. Online there is none of it.

- **F9, "A canoe on Talon Bend".** A canoe lies half on the bank. **E** gets in, a click steers it as in walking, **E** by any shore gets out again, islets included. A torch you carry burns at the bow.
- **It is slow to start and glides on after you let go.** It turns in an arc. The cursor on the boat holds the paddle still, to stop. Against a shore it backs off by itself.
- **The numbers that make the feel** are the first six in [glide.gd](../game/canoe/glide.gd). [How it works](technical-architecture.md#a-canoe-to-try) · [Tests](playtesting.md#a-canoe-to-try)
- **It is only for trying.** Whoever quits out there wakes on the shore, and the canoe is gone. Nobody teaches it, and nothing carries it.

**The river, and four things mended, on `main` since 28 December.** *The creator:* "build the river ride, along with the minor fixes". Still solo, still nothing saved, and the glide on a lake is the same to the sixth decimal.
- **The river carries it** from Talon Bend under both bridges to just above Tamarak. *Bots:* about 9½ minutes paddled, 20 drifting. Upstream it barely creeps.
- **Not every bank lets you land.** *The creator:* "you shouldn't be able to bring your canoe ashore just anywhere." Where it's too high or the trees stand too close, a line says so. As the land is now that's hardly ever. The banks themselves come next, a first stretch of 800 metres before the rest.
- **Mended:** nobody walks through the canoe on the bank, long cloaks lie inside it, the paddle stays three strokes on a side and crosses where one can see it, and moon and torch break up on [calm water](art/canoe/spots.jpg) instead of making hard white spots. *That last one goes for all water, for everybody.*
- **Tested on Linux,** the canoe's own suite with 405 checks and the ones near it, and all of GitHub's. *Not tried on a Mac, and nobody has heard the river.*

**Mac route for the river, five minutes, solo.**
1. **F9**, **A canoe by the log bridge**, **E**, and paddle out into the stream. Let go and let it carry you.
2. Go under the bridge. Try to land here and there with **E**.
3. For the whole ride take **A canoe on Talon Bend** instead, and leave the lake by its south-western end.
4. *To judge:* is it fun to be carried? Is it too fast to steer? Is not getting back funny or maddening? Is it too long?

**Mac route for the lake, two minutes.**
1. Start solo, press **F9** and click **A canoe on Talon Bend**. Press **E**.
2. Click, and point out onto the lake. Click again and let it glide. Turn right about. Go round the islets to the north-west.
3. Press **T** until it is dark, and **F** for the torch.
4. Paddle to any shore and press **E**.
5. *Answered on 28 December:* "the canoe glide was perfect. You hit that out of the park." The glide stays as it is.

## 0.92 · Bait and lures · 28 December

**Creator direction.** Of fishing with skill, the ash rod and the lower prices: "it's good enough to work on progression with".

**On `main` since 28 December, at the creator’s word:** "Merge to main". Built and tested on Linux, not tried on a Mac. Version `0.92.0`, protocol 83, archive 30 and the land as before. **Host and players update together.** Once a traveller carries bait or a lure, 0.91 and earlier can’t open them.

![What is on the hook, and what Tarn sells](art/making/fishing_hooks.jpg)

- **Bait brings flounder and eels, a lure trout and pollock.** Bread is free and brings whoever is nearest, as before.
- **Q at the water changes it.** The words at the foot of the screen say what is on, and the colour of the float shows it to everybody.
- **It is for learning faster, not for glints.** In twenty minutes a slow bot landed 32 eels with bait where it was 18, and 47 trout with a lure where it was 28, and learned a sixth to a third more. Bait costs a little more than it earns.
- **Tarn sells both,** 1 glint for twenty baits or one lure, and no lure before you are ready for trout.
- **[How it works and what was measured](crafting/fishing.md#bait-and-lures)** · [Choices](decisions.md#28-december--bait-and-lures) · [Checks](playtesting.md#092--bait-and-lures)

**[Mac playtest route, ten minutes, solo](crafting/fishing.md#mac-route).** Copy `clearing-v1.json` first.

## 0.91 · Born to it, together · 28 December

**Creator direction.** After trying the peoples alone: "Feels good. Lets merge it". They were on `main` for solo play already, so this was taken as the yes to shared worlds.

**On `main` since 28 December.** Built and tested on Linux with real servers and clients, not tried in a shared world on a Mac. Version `0.91.0`, protocol 82, saves (archive 30) and land as in 0.90, tile check `c380fff530a0`. **Host and players update together, and world-data is backed up first.**

- **Whoever comes ashore new in a shared world is born to their people,** as in solo play since [0.82](#082--the-peoples--25-december).
- **Travellers who are there already stay exactly as they are.** They hear once that the Marigold is in, and may ask Tarn for one more crossing.
- **A group still wants a Healer,** whichever people it is of. Three Fighters with embers of one people never do better than two and a Healer of the same. Three Knotts come nearest, at four fifths of it early on. *Bots.* [All seven](peoples.md#three-embers-or-two-fighters-and-a-healer)
- **One word turns it off again** for newcomers. Whoever is born by then stays so.

**Mac route, ten minutes, two windows.** Nothing in it touches your own world.
1. Quit Godot, pull `main`, open the project once, let the import finish and quit.
2. Double-click **Kettlewick.command**. Two windows open, Mara and Thorn, on a test world of their own.
3. As Mara, ask Tarn on the West Pier whether you could sail again, read what he says, go, and be a Halfling. If he doesn't have it to offer, your Mara is new and born already: press **F7** until she is a Halfling.
4. As Thorn, do the same and be a Knott.
5. Take the mill rats northeast of the font together.

*To judge:* does Tarn say plainly enough what you give up? Do a Halfling and a Knott get along together?

[What each is born with](peoples.md), with spoilers · [Checks](playtesting.md#091--born-to-it-together)

## Tests that run by themselves · 28 December

**Creator direction.** "Go ahead and setup some automatic tests. The project is definitely large enough to benefit from that now."

**On `main` since 28 December, at the creator's word.** Nothing in the game changes.

- **GitHub runs 127 suites and 19 longer tests, most with a real server and two players,** for every change to `main` and to the branches changes are made on. A green or red mark stands beside each commit. [How to read it](playtesting.md#tests-that-run-by-themselves)
- **Four tests that had been failing are mended.** One of them, for sliding along walls, had tested nothing since 0.42.
- **Three that walked the old map walk today's:** "Move the old tests". They check that every den and everybody can be reached on foot, how slopes and heights work, and a journey for two across the country and home. **Nothing was found out of reach.** On `main` since 28 December, at the creator's word: "Merge when green". [What they check](playtesting.md#the-land-can-be-walked)

## Everybody posed once a picture · 26 December

**Creator direction.** "Speed up the big fight".

**On `main` since 27 December, at the creator's word:** "Merge, update and test". Built and tested on Linux, joined with 0.90.0. Version, protocol, saves and land as there, so nobody on 0.90.0 has to update together.

- **People and creatures are posed once for every picture,** not sixty times a second. A computer that fell behind used to pose everybody up to eight times before it drew them once, and fell further behind by it. [How](technical-architecture.md#a-step-moves-a-picture-poses)
- **On the slow test computer 100 people against 100 hounds went from 3 to 13 pictures a second,** and the step that moves everybody from 33 to 4 ms. What it draws is not in that. [Results](playtesting.md#everybody-posed-once-a-picture)
- **When the computer keeps up it looks as it did,** joint for joint. When it doesn't, whoever walks is a little ahead or behind in their stride.
- **On the creator's M1 Air 100 against 100 went from 8 to 11 frames a second to 27.** 20 against 20 stayed at 72 to 86, where it was smooth already. [Measured there](playtesting.md#everybody-posed-once-a-picture) on 27 December.
- **It helps everywhere people or creatures come together,** on Windows and Linux as well.

**Creator feedback, 28 December, on the Mac:** "100 vs 100 was playable and good enough for now". Big battles rest here, and work goes on elsewhere. The creator will come back to speed with questions, above all how to keep play and quality and leave out work nobody would miss. [What is known and what could be tried](review-0.84-scale.md#when-speed-comes-up-again) is ready for that.

## 0.90 · Warm and cold · 26 December

**Creator direction.** After playing 0.89: "works great!", a question about what draws the new creatures and what keeps them off, and then "Yes, match the story".

**On `main` since 26 December.** Built and tested on Linux, not tried on a Mac. **Host and players update together.** Version `0.90.0`, protocol 81, saves and land as in 0.89. What changed, with the figures and the Mac route, is on the [bestiary's spoiler page](bestiary.md#something-in-the-blackspruce).

## 0.89 · Quiet no more · 26 December

**Creator direction.** "Build the Grafted", of a picture from the game "this is terrifying and awesome", and of the figures "Keep this strength".

**On `main` since 26 December.** Built and tested on Linux, then played by the creator on the Mac: "works great!" Version `0.89.0`, protocol 80, archive 30 as before, tile check `c380fff530a0`. **Host and players update together.** Everything about it is on the [bestiary's spoiler page](bestiary.md#something-in-the-blackspruce). No page a player reads says more than that the woods by Fort Rostock are less quiet at night.

## Macs draw by Metal · 26 December

**Creator direction.** "Move Macs to Metal".

**On `main` since 26 December, at the creator’s word:** "merge and then lets run that mac test again and compare". Built and tested on Linux, parts of it on the creator's Mac. Version, protocol, saves and land as in 0.88.1, so nobody has to update together.

- **Macs draw by Metal, Apple's own way,** instead of its old OpenGL. On the creator's M1 Air 20 people against 20 hounds went from 6 to 72 frames a second and more, and 100 against 100 from 1 or 2 to about 10. [Results](playtesting.md#on-the-mac-before-and-after)
- **It looks as it did.** The two renderers add light up differently, so every shader and lamp now says what it means in both. [How](technical-architecture.md#macs-draw-by-metal)
- **A fault in Godot would have frozen the game for good** now and then on a Mac. It is worked around, and shown to be on the creator's Mac. [The freeze](playtesting.md#the-freeze)
- **The first start takes longer,** up to a minute or two behind the loading bar. After that it is quicker than before.
- **Windows and Linux are as they were.**

**The look stays as it is, at the creator's word.** Seen without the matching, Metal had looked "way better" to the creator: softer sun, less acid greens, more to see in the shadows, though boats and barrels go too dark, the sea milky and hounds grey. Offered that softer light for everybody or today's look, the creator chose: "Keep today's look".

![Today, Metal as it comes, and Metal matched](art/metal/three-looks.jpg)

**Next:** [pose everybody once a picture](#everybody-posed-once-a-picture--26-december), which was most of what was left in the biggest fights.

**Mac route, ten minutes.** The battle itself has been measured there.
1. Quit Godot, pull `main`, open the project once, let the import finish and quit.
2. Start the game. The first start may take a minute or two. The second should be quick.
3. Walk about in Pebblewick by day and at night, go indoors, look at the sea. *To judge:* is anything the wrong colour, too bright or too dark?
4. Double-click **Battle Kettlewick.command** and press Return three times to walk about in the big one. *To judge:* is it a fight you could play now?

## 0.88.1 · A battle to stand in · 26 December

**Creator direction.** "Build the Mac battle".

**On `main` since 26 December, at the creator’s word:** "Merge to main". Built and tested on Linux, then measured on the creator’s Mac. **Host and players update together.** Version `0.88.1`, protocol 79, saves and land as in 0.88.0.

![A hundred dressed travellers among a hundred hounds, seen from the middle](art/battle/hundred.jpg)

- **Battle Kettlewick.command** sets you down in the middle of 100 people and 100 hounds, or as many as you type, with the real game and a server of its own. It says how smoothly it runs, on the screen and in Terminal. Nobody else is real, you can't stay down, and your travellers and worlds are not touched.
- **A crash is gone.** The game closed if another player went out of sight between their swing and the moment it landed.
- **A crowd can be drawn.** With 60 dressed players in the square the picture fell into shards: the renderer has room for about 250 things with a value of their own, and each of them took about four. Now none does. It looks the same, dot for dot. [How](technical-architecture.md#056--one-world)
- **Tried on the creator's M1 Air the same day: 1 to 2 frames a second,** and 6 with 20 against 20. Nearly all of it is Apple's old OpenGL putting each piece of clothing into its pose. By Metal, Apple's own way, 20 against 20 run at 74 and 100 against 100 at 7. [Results](playtesting.md#on-the-mac)
- **Next:** [draw by Metal on Macs](#macs-draw-by-metal--26-december).

**Mac route, five minutes.**
1. Quit Godot, pull `main`, open the project once, let the import finish and quit.
2. Double-click **Battle Kettlewick.command**. Press Return twice, then type `m` and press Return. Touch nothing until the window closes, about two minutes later.
3. *To send:* the lines that begin with "Battle".
4. Once more, with Return three times. Walk about, fight, zoom out. *To judge:* is it a fight you could play? What bothers you first: stutter, or not seeing who is who?

## 0.88 · The first native code · 26 December

**Creator direction.** "Start native code".

**On `main` since 26 December, at the creator’s word:** "Merge to main". Built and tested on Linux, not tried on a Mac or on Windows. **Host and players update together.** Version `0.88.0`, protocol 79, saves and land as in 0.87. Nothing about play has changed.

- **A small library in Rust does the heaviest sums of a big battle,** on a server that has it. 100 people against 100 hounds now run at full speed on the slow test computer, 100 against 300 at two thirds instead of a quarter, and 200 against 300 at two fifths instead of a fifth. [Results](playtesting.md#088--the-first-native-code)
- **Every battle ends exactly as before.** The scripts can still do everything themselves, and a test holds the two equal. [How](technical-architecture.md#the-native-part-of-a-big-battle)
- **An ordinary evening is no faster,** and solo play never uses it.
- **Next, if hordes of 300 are wanted:** what each player is told, a third of the step now. Then how creatures choose. Before either, see whether a player's computer can draw such a fight.

**Mac route, ten minutes, most of it waiting.**
1. Quit Godot, pull `main`, open the project once, let the import finish and quit.
2. In Terminal, in the project folder: `sh tools/battle.sh`. Keep the five lines.
3. Install Rust from [rustup.rs](https://rustup.rs) and open a new Terminal window. Then `sh tools/native.sh`, once.
4. `sh tools/melee.sh` has to say "failures 0" and "Pass" ten times. Then `sh tools/battle.sh` again.
5. *To send:* both sets of five lines, and anything that says FAIL.

## After 0.87 · Lessons for the asking, solo · 26 December

**Creator direction.** "like just a button I can press to get exp so I can test builds"

**On `main` since 26 December, at the creator’s word:** "Merge to main". Built and tested on Linux, not tried on a Mac. Version, protocol and saves are as in 0.87.0. [Checks](playtesting.md#after-087--lessons-for-the-asking)

- **S** teaches one lesson in the skill in training, **Shift+S** ten. The log says how many ranks that makes, in the skill and in all.
- **A set never runs out this way,** so each teacher has to be seen once for each skill. Caps, paths and what a teacher asks first still hold.
- **With nothing in training** the experience is saved, and goes into whatever is trained next.
- **The ranks are real and saved.** Creatures judge the traveller by them, and Ommet’s price and share still apply. Copy `clearing-v1.json` first to come back to the traveller as they were.

**Mac playtest route, two minutes, solo.** **F9** to the Fighter’s Yard, collect a skill from Kest or Orla, **L**, **Train**, then **Shift+S** a few times and fight something.

## 0.87 · Five faults, and a battle to measure · 26 December

**Creator direction.** Of the [back-end review](review-0.84-scale.md): "Fix faults, then battles".

**On `main` since 26 December, at the creator’s word:** "Merge to main". Built and tested on Linux, not tried on a Mac or on Windows. **Host and players update together.** Version `0.87.0`, protocol 78, saves and land as in 0.86. Nothing about play has changed.

- **The five faults are fixed:** backups that stopped the world, a lock that ran out, every name sent to everybody, signing in again after a restart, and saves lost to a power cut. [Before and now](review-0.84-scale.md#what-breaks-first) · [How](technical-architecture.md#a-server-that-is-let-down)
- **`sh tools/battle.sh` fights five big battles,** the same ones every time, and says what each costs the server. 200 people against 300 hounds run at a sixth of full speed on the test computer. [Results](playtesting.md#087--faults-and-battles)
- **Next, if big battles are wanted:** the native code the review describes. The battle test says whether it helped, and whether the fight stayed the same.

**Mac route, ten minutes.**
1. Quit Godot, pull `main`, open the project once, let the import finish and quit. Then in Terminal, in the project folder: `sh tools/battle.sh`. It takes a minute or two by itself. Its five lines are the first numbers from a fast computer.
2. Double-click **Host Kettlewick.command**, then **Join Kettlewick.command**. The address is `127.0.0.1`, and typing `invite` in the server's window gives you a code. Go into the world.
3. Type `stop` in the server's window. Once it has closed, open **Host Kettlewick.command** again within three minutes.
4. *To judge:* do you come back by yourself, where you stood? Is it clear meanwhile what is going on?

## 0.86 · Your own clothes · 25 December

**Creator direction.** "need to be able to unequip stuff fully anyway", and of armour: "exceedingly expensive and rare". Of the plan: "Rarity is right", and "All four finds, and yes to the refitting."

**On `main` since 25 December, at the creator’s word:** "merge". Built and tested on Linux. Nobody has said yet how it looks or runs on a Mac. Version `0.86.0`, protocol 77, archive 30, the land as in 0.85. **Once 0.86 has saved a traveller, older versions can’t open them.** Archives 28 and 29 were never written.

![Thirty others at the font, each in clothes or armour of their own](art/clothing/crowd.jpg)

- **All fourteen bodies show the clothes they wear,** and have a whole body under them. The character page or **Shift+G** changes between that and the painted outfit.
- **Everything comes off,** the weapon too, and hands hang free at the sides.
- **Leather, mail, plate, the Requited's with the sun tabard,** a button-down shirt, two skirts, a quilted coat, a felt hat, ankle wraps and four rare finds are modelled for everybody who can wear them. **They are looks only, and nobody can come by one yet:** solo, **U** opens a trunk with all of them.
- **[Every piece of equipment, for the creator to place](crafting/equipment-list.md)** · [The plan for clothing, armour and rare things](equipment.md), with spoilers · [How clothes are made, what they cost and their known flaws](clothing.md) · [Checks](playtesting.md#086--your-own-clothes)

**For the creator to say.** How each piece is come by, in the list's "Found" column. Two shields are planned and not made: nothing can be held in the left hand yet but a light or an ember.

**Mac playtest route, ten minutes, solo.**
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first. Quit Godot, pull `main`, open the project, let the longer import finish and press **F5**.
2. **C**, and take everything off, a piece at a time. Look at the neck and hands, zoomed right in.
3. **U**, and try on whole suits. Run in the long skirt. Swing a sword in plate, with a cloak over it. **Z** goes round the weapons.
4. **J** steps through the peoples. Is anybody's collar wrong at your usual distance?
5. **F3** in the square in plate and a long cloak: what is the frame rate, beside your painted outfit?
6. Double-click **Crowd Kettlewick.command**, type 30 and press Return twice: thirty others in clothes and armour. Then once more, with n for their painted outfits. What is the frame rate at the top in each?

*To judge:* would you want to be seen in it? Does the armour look worth a year? Is anything torn, floating or poking through?

## 0.85 · Small things on a hill · 25 December

**On `main` since 25 December, at the creator’s word.** Built and tested on Linux, not tried on a Mac. Version `0.85.0`, protocol 76, archive 27 as before, tile check `8fb6ab7abb0b`. **Host and players update together.** Saves are untouched.

What it is, with pictures and the Mac playtest route, is on the [spoiler page](teachers.md#the-house-on-the-hill). It takes about three minutes, solo. No page a player reads says more than the title. [Checks](playtesting.md)

## 0.84 · Fishing skill, and a better rod · 25 December

**Creator direction.** Of left and right: "felt good. hoping it scales well and curious how it works with fish you hook but can't catch". Of the proposal: "Build skill and rod".

**On `main` since 25 December, at the creator’s word:** "merge away!" Built and tested on Linux, not tried on a Mac. Version `0.84.0`, protocol 74, archive 27, the land as it was. **Once 0.84 has saved a traveller, older versions can’t open them.**

![A pollock too strong for the line, the ash rod, and Tarn's answer](art/making/fishing_skill.jpg)

- **A fish above your skill wears the line at every pull.** One a little too strong takes a clean fight. One far too strong parts the line, and you are told so when you hook it.
- **Fishing makes you better at fishing,** and a lost fish teaches a little. No numbers are shown. Tarn tells you how you are doing.
- **Tarn sells an ash rod** that stands one more missed pull. It costs 10 glints since 0.84.1.
- **[How it works and what was measured](crafting/fishing.md#skill-and-a-better-rod)** · [Choices](decisions.md#25-december--fishing-skill-and-a-better-rod) · [Checks](playtesting.md#084--fishing-skill)

**0.84.1 · What fish are worth.** On `main` since 25 December. *Creator:* "Lower fish prices", then "merge". Nib gives a glint for five small fish, three trout or eels, or two pollock, and keeps no change: what is left over stays yours. Fishing now pays a newcomer 30 to 35 glints an hour, as hunting does, where it was about 260. Protocol 75, saves as in 0.84.0. [Numbers](crafting/fishing.md#measured) · [Checks](playtesting.md#0841--what-fish-are-worth)

**[Mac playtest route, ten minutes, solo](crafting/fishing.md#mac-route).** Copy `clearing-v1.json` first if you want to go back to an older version.

## 0.83 · The short sword, and its price · 25 December

**Creator direction.** "Build the short sword and its shop. Maybe 40 glints at the blacksmith shop in fort rostock, but 100 glints in Pebblewick due to supply/demand/travelling?"

**On `main` since 25 December, at the creator’s word:** "Merge to main". Built and tested on Linux, not tried on a Mac. Version `0.83.0`, protocol 73, archive 26, the land as it was. **Once 0.83 has saved a traveller, older versions can’t open them.**

![Linnet in Pebblewick asks a hundred, Petra at Fort Rostock forty](art/weapons/shops.jpg)

- **The same plain sword from Linnet and from Petra.** Linnet says where it costs less.
- **Weapons hang ready on you.** **1** again changes to the other. The short sword comes out in half the time.
- **[What it is worth, and what the prices mean](crafting/weapons.md#the-short-sword-and-who-sells-it)** · [Choices](decisions.md#25-december--weapons-the-first-step) · [Checks](playtesting.md#083--the-short-sword)

**Mac playtest route, ten minutes, solo.**
1. Copy `clearing-v1.json` first if you want to go back to an older version.
2. In Pebblewick, talk to Linnet, by the straw targets of the Fighters' Yard. Is it clear what the sword costs, and that there is another way? Ask her why it's so dear.
3. **F9** and go inside Fort Rostock. Petra stands by the smithy. Buy it there if you have 40 glints.
4. Press **1** a few times, then with a torch in your right hand (**Shift+F**), then with the bow out. Does it always do what you meant?
5. **Z** goes round all four weapons without buying any. Dagger against short sword on the mill rats: do you feel a difference worth a hundred glints?

## 0.82 · The peoples · 25 December

**Creator direction.** "Build the peoples", after "Yes, I agree with that scaling." A people "should make a measurable difference, above all early", and after 1,000 ranks "that divide is almost impossible to notice". [Direction and choices](decisions.md#25-december--the-peoples)

**On `main` since 25 December.** Built and tested on Linux, not yet tried on a Mac. Version `0.82.0`, protocol 72, archive 25, tile check `59afa3c37ae7` as before. **Host and players update together, and world-data is backed up first.**

- **Newcomers in solo play are born to their people:** a Knott has nearly twice a Halfling's Health on the first day, and a Halfling is harder to hit.
- **It fades by being outgrown.** Beside a Human a Halfling fights at 71% untrained, 89% with 50 ranks, 96% with 300, and level at 1,000. *Bots.* [All seven](peoples.md), with spoilers.
- **Travellers who exist are exactly as they were.** Whoever wants to can ask Tarn for one more crossing and choose again, with everything they have.
- **The seven aboard say what they are good at,** in words, before anything is settled.
- **Shared worlds have it since 0.91.** It was built and tested for them too, behind one word in the data.

**Mac playtest route (20 minutes, solo).**
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first, and put it back afterwards: this route changes your traveller. Then pull, let the import finish and press **F5**.
2. Press **N** to sail in again. In the mess talk to Tansy, ask what halflings are good at, and be one.
3. Feel the hold, then go ashore. Take one mill rat northeast of the font, then two at once.
4. Press **N** again and be a Knott with Oru. The same rats.
5. With your old save put back, talk to Tarn on the West Pier and ask whether you could sail again. Say no, or go.

*To judge:* does the Halfling feel nimble, or only weak? Is the Knott too easy? Was it plain before you chose what each people is good at? Would you want that in your shared world?

[How it works](technical-architecture.md#082--born-to-a-people) · [Checks](playtesting.md#082--the-peoples)

## After 0.81 · Thrice Owed, and company for Gawky · 25 December

**Creator decision.** "update the name to Thrice Owed.  No more Frog Lord or mmoconcept :)" [What has the new name, and what keeps the old](decisions.md#25-december--the-name)

**Creator direction.** "Keep the confused looking frog, but add a earth, moon, and sun behind him. Use Google Nano Banana for the art for this." On `main`. Version, protocol, archive, tile check and saves are as in 0.81.

**Tested on Linux, 0 failures:** splash, accounts, sharing, identity, select and `online.sh`. A Fighter saved under the old name opened under the new one with everything they had. Both screens were looked at in renders. Not tried on a Mac, and no package has been built under the new name.

![The loading screen, and choosing a traveller](art/splash/screens.jpg)

**New maps.** [The Penobay Reach](art/concepts/maps/thrice-owed-reach.jpg) and [how far a traveller can go](art/travel-map-painted.jpg), painted by Nano Banana over the game's own chart and [measured against it](art/concepts/maps/painted/README.md). The game's own travel maps are redrawn with the name, and every running time stayed the same. Nothing in the game changed: the M map is still the older painting. [The land so far](art/concepts/maps/thrice-owed-world.jpg) shows the Reach as a corner of a far bigger land, [under thick fog](decisions.md#25-december--the-maps-under-the-new-name).

**Mac playtest route (two minutes).** Quit Godot first, because the project's own settings changed. Pull, open the project (it's now called Thrice Owed in the list), let the import finish and press **F5**.

1. **Your solo traveller is there,** with everything they had. If you wake aboard the ship instead, stop and say so: nothing is lost, the game is looking in the wrong folder.
2. Look at Gawky while the bar runs, in a window and full screen.
3. Start your server and sign in: he moves over, and the panel covers a little of the Earth.

*To judge:* is he still the first thing you look at? Is the Sun too close to his orange eye?

[How it was made, and the terms](art/splash/README.md)

## 0.81 · The chart in the ledger · 25 December

**Creator direction.** "I want players to see where they lean, and where they could potentially go." [Direction and choices](decisions.md#25-december--the-chart-in-the-ledger)

**On `main` since 25 December, solo play only, at the creator's word:** "merge to main". Protocol 71, archive 24 as in 0.80. The messages between client and server are as they were. Tested on Linux, not tried on a Mac. All the new words are drafts for the creator.

![A newcomer, a Fighter who has heard of two classes, and a healer who has found them all](art/classes/chart.jpg)

![Orla's lessons, and Hale once he has been asked](art/classes/lessons.jpg)

- **The ledger has a second page, "Where you lean":** Earth green, the Sun gold, a clear moon behind its fog, and you.
- **Classes appear as people tell you about them.** Varn (Fighter), Tovin (Healer), Hale (Anchor), Brunna (Mauler), Hesk (Lifecaller), Oda (Beacon) and Mab (Wayfarer) can each be asked. Those who won't teach you yet won't say.
- **A small triangle beside each lesson:** the dot is the lesson, the ring is you.
- **Orla and Tovin** notice where you lean.

**Mac playtest route (5 minutes, solo).**
1. Pull `main`, let the import finish and press **F5**.
2. Press **L**, then "Where you lean".
3. Ask Hale in the Fighter's Yard "What do they call somebody like you?" Look at his name, then at the ledger again.
4. Speak to Orla and Tovin, twice each.
5. For the fog, look at it, close the ledger, press **Shift+F3** (it lends you what ten lessons on the hill would bring) and look again. Press it once more to give it back.

*To judge:* does the marker stand where you feel you are? Can you read the small triangles at your screen's size? Does the moon make you curious, or does the fog look like something unfinished? Do the icons say what the classes are?

[Checks](playtesting.md#081--the-chart-in-the-ledger)

## 0.80 · Mab, and a Fighter's ember · 25 December

**Creator direction.** "Start Mab and the coal", the first step towards classes without a lock. On the ember's strength: a Fighter's may mend anybody but refills very slowly, "since they don't really get access to spirit regen that's a core healer trainer". [Direction and choices](decisions.md#25-december--mab-and-a-fighters-ember)

**On `main` since 25 December, at the creator's word:** "Put it on main". Built and tested on Linux, not yet tried on a Mac. Version `0.80.0`, protocol 70, archive 24, tile check `59afa3c37ae7` as before. **Host and players update together, and world-data is backed up first.** Most of the new words are drafts for the creator.

![Dark, three small ones and a Healer's](art/lighthouse/embers-dim.jpg)

- **A Fighter can carry an ember,** and stays a Fighter: Sella, the coal and the lighthouse as for a Traveller, and no pledge at the end.
- **It burns as brightly as what they have learned is healing,** and everybody can see it: amber while it is small, gold and white when it is full.
- **Mab teaches everybody,** by the halfway fire: *Keeping watch* and *Tending*.
- **A small ember mends slowly,** and a Fighter's Spirit comes back at everybody's untrained pace. From a third of full brightness it raises somebody from a light fall.
- **Healers mend exactly as before.** One who also keeps watch burns a little lower.
- **Three Fighters with embers don't do better than two and a Healer.** On long hunts each learns a third as much. *Bots, at 60, 150 and 300 ranks.* [Numbers](teachers.md#three-embers-or-two-fighters-and-a-healer), with spoilers.

**Mac playtest route (10 minutes, solo).**
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first. Then pull, let the import finish and press **F5** as a Fighter.
2. Ask Sella for an ember. Help five people in Pebblewick.
3. Light it in the lighthouse by day. Cobb helps.
4. Go back to Sella. Is it plain that it is small, and what to do about it?
5. Ride with Barrow or walk to the halfway fire. Sit with Mab and take Tending.
6. After a few lessons press **Shift+F10** with the ember in your hand. It puts a hurt helper in front of you and empties your Spirit. Wait for it, and mend them.

*To judge:* does it feel like something of your own, or like a poor copy of a Healer's? Is the wait for Spirit too long? Do Mab and Sella sound right?

[How it works](technical-architecture.md#080--a-fighters-ember) · [Checks](playtesting.md#080--mab-and-a-fighters-ember)

## 0.79 · Many hundreds · 25 December

**On `main` since 25 December, at the creator's word:** "Merge to main now". Built and tested on Linux, not yet tried on a Mac. Version `0.79.0`, protocol 69, archive 23 and tile check `59afa3c37ae7` as before. **Host and players update together.** Saves are untouched. 0.78 is left out: an unfinished branch already calls itself that.

**Creator direction.** "have it do a strong optimization run of the current game: first to prepare for exponential server load, and also for client performance if able." Several hundred on one server, or a thousand.

- **One server on a slow core holds about 140 people spread about at full speed,** or 200 in one crowd, where 60 and 50 were the limit. *Bots that hunt and heal.*
- **It holds 300 at half speed** and nobody is cut off. The world itself is the limit, on one core. A faster core holds more.
- **A player's own game with 99 others about** does a quarter of the work it did, and no longer stops when many arrive at once.
- **Play is the same,** checked to the last byte against 0.77 from the same seeds. What somebody could notice is said [here](playtesting.md#room-for-many-hundreds).
- **For more than one server holds:** [a faster core, a waiting line, then the world in regions](decisions.md#if-more-come-than-one-server-holds). A proposal, nothing built.
- **`max_players` is still 24 by default.**

**Mac playtest route (about 10 minutes).**
1. In GitHub Desktop pull `main`, open Godot once and let the import finish.
2. Double-click **Crowd Kettlewick.command** and press Return for 60 others. Walk through them, zoom out and in, and read the frame rate at the top. Nobody there is real and nothing is kept.
3. Close it and try 100, then 30.
4. Double-click **Kettlewick.command** and play as two for a while. Nothing should feel different.

*To judge:* is it smooth with 30, 60 and 100? Do those further off look right when they walk and turn? Would you raise `max_players`, and to what?

[Measurements](playtesting.md#room-for-many-hundreds) · [Decisions waiting](decisions.md#25-december--many-hundreds) · [How it works](technical-architecture.md#079--many-hundreds)

## 0.77 · Danger · 25 December

**On `main` since 25 December, at the creator's word:** "merge it, i'll test on prod". Built and tested on Linux, not yet tried on a Mac. Version `0.77.0`, protocol 67, archive 23 as before, tile check `59afa3c37ae7`. **Host and players update together.** The creator asked for danger between the settlements, everywhere but on the road to Chum's Toll, and then for a review of what new players hunt and where. [Direction and choices](decisions.md#077--danger)

![Lynx, gulon, beetles and newts](art/danger/kinds.jpg)

![A lynx keeping level in the grass and a horned beetle, and a gulon on the heath with a shade lynx behind](art/danger/world.jpg)

- **Nearly twice the creatures:** 9,768 in 3,640 dens, where 5,172 lived in 1,732. Dens move about while nobody is near.
- **They notice from further off, follow further, and run** a little quicker than a traveller, for a few seconds.
- **Nine tempers,** drawn at random: some cut you off, some lie flat, some keep beside you, some call the rest.
- **Four new kinds** (lynx, gulon, beetle, newt) **and eleven recolours** of old ones, each with a manner of its own.
- **The country hardens in steps** with the walk from Pebblewick, and newcomers have twice as much to begin on (54 creatures that bite and suit them within 420 m, where there were 28). [Who hunts what, and where](hunting.md), with spoilers.
- **The supply road stays quiet.**

A fresh traveller who runs and never fights, measured in the server's own code with [crossings.gd](../game/tests/crossings.gd). Eight trips each now, three before. Every second one steers round whatever they can see.

| Way | Dens that set upon them in 10 minutes, before | Now | Died on the way, before | Now | Longest quiet stretch, before | Now |
| --- | ---: | ---: | --- | --- | ---: | ---: |
| Cedarhearth by road | 5.1 | 9.7 | 3 of 3 | 8 of 8 | 486 s | 240 s |
| Cedarhearth across country | 1.8 | 9.7 | 2 of 3 | 8 of 8 | 687 s | 463 s, once |
| Tamarak by road | 6.0 | 11.0 | 3 of 3 | 8 of 8 | 343 s | 228 s |
| Tamarak across country | 1.3 | 11.0 | none | 8 of 8 | 604 s | 267 s |
| The North Wood | 0 | 11.4 | none | 6 of 8 | 213 s | 138 s |
| The supply road, to the toll and on to the fort | | 0 | | none of 3 | | |

Somebody careful and lucky can still have a quiet trip: one of the eight met only two dens on the way to Cedarhearth, and died to the second after nine minutes.

**Mac playtest route (about 15 minutes, solo).**
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first. In GitHub Desktop pull `main`, let the import finish and press **F5**. Press **F3** for the frame rate.
2. With a new traveller, take the granary rats and a mill rat. Then walk west and north into the first fields, and along the shore. Is there enough to hunt that you can beat?
3. Go on into North Farms until something is too much for you. Run. Did you get away, and did it feel like your own doing?
4. Run for Cedarhearth by the north road without stopping. How far do you get?
5. Do the same for ten minutes toward Chum's Toll. It should be dull.
6. **F9** to the Southern Forest or the Blackspruce and walk about by day and by night. Look for a lynx beside you, something flat in the grass, a gulon that won't give up.
7. Watch one creature for a while without going near.

*To judge:* too much, or still too little? Can you tell the tempers apart? Does anything appear out of nothing? Is it fair to a newcomer who doesn't know? Is it as smooth as before?

[How it works](technical-architecture.md#077--dens-that-move-and-tempers) · [Checks](playtesting.md#077--danger) · [Bestiary](bestiary.md#danger-since-077), with spoilers

## 0.76.1 · Room for more people · 25 December

**Creator direction.** "We definitely need to address the player scale issue", with 100 or more on at a time as the wish.

**On `main` since 25 December, at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Version `0.76.1`; protocol 66, archive 23 and tile check `1991ac30c6f5` as before. **Host and players update together.** Saves are untouched.

- **The server does the same work with much less of it.** On one slow core 60 people spread about, or 50 in one crowd, now play at full speed. Before, a third to a half of them lost their connection. *Bots.*
- **With too much to do the world runs slow** and nobody is cut off. A hundred people spread about get two thirds of the pace on that core.
- **`status` in the console** shows how hard the server works, and `sh tools/throng.sh` measures it with real clients.
- **`max_players` is still 24 by default.** It is one line in server.cfg.

**Mac playtest route.** Play as usual, alone and on your own server. Nothing should feel different. Type `status` in the server's window while two are in.

[Measurements and what still stands in the way of 100](playtesting.md#room-for-more-people) · [Decisions waiting](decisions.md#25-december--more-people-at-once)

## 0.76 · Three weapons to tell apart · 25 December

**On `main` since 25 December, at the creator’s word:** "merge it to main, i'll test there". Built and tested on Linux, not yet tried on a Mac. Version `0.76.0`, protocol 66, archive 23; tile check `1991ac30c6f5` as before. **Host and players update together.** Once 0.76 has saved a traveller, older versions can’t open them.

![The dagger, the sword and the maul, each from ready to struck](art/weapons/three.jpg)

- **The dagger is a dagger,** for everybody who lands from now on: quick, light, half a blow each. Travellers from before get a sword in their hand and strike as they always did.
- **A maul to try,** in solo play only, with **Z**. Slow, two-handed, and it comes down late. Not saved, and not to be had online.
- **A newcomer can’t get a sword yet.** The shop is next: [40 glints](crafting/weapons.md#what-a-bought-one-costs), decided by the creator.
- **[What is built and what isn’t](crafting/weapons.md#built-the-first-experiment)** · [Choices](decisions.md#25-december--weapons-the-first-step)

**The question for this evening:** could you say with your eyes half shut which one is in your hand?

**Mac playtest route, twenty to thirty minutes, solo.**
1. If you want to be able to go back to an older version, first copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` to your desktop.
2. In GitHub Desktop, pull `main`. Press **F5** in Godot and play alone.
3. Press **Z** a few times. Dagger, sword, maul, round again. Run and turn with each. Does the maul look carried?
4. Go to the mill rats in the malt yard, one den with each weapon. Then a crab on the beach. Then a bristleback. The same three dens each time.
5. With the maul: hit something that runs away, such as a hare. The blow should come down on nothing.
6. With the dagger: can you still catch a hare or a grouse? It takes twice as many cuts, and they flee from the first.
7. Hold the maul and press **Shift+Z**, for the training you really have. Either it stays on the ground, or it swings you.
8. With the maul in hand, press **F** for the torch. The maul should go.
9. Turn the sound up for one more round. Do the three sound right?

## 0.75 · Something for the neck · 25 December

**On `main` since 25 December, at the creator’s word.** Built and tested on Linux, not yet tried on a Mac. Version `0.75.0`, protocol 65, archive 22; tile check `1991ac30c6f5` as before. **Host and players update together.** Once 0.75 has saved a traveller, older versions can’t open them.

- **A place at the neck,** the ninth of the twelve in the [item plan](crafting/items.md#what-you-can-wear-and-carry), and one thing to wear there. What it is, how it is come by and **the Mac playtest route** are on the [spoiler page](crafting/named.md#built-old-marrows-claw): about eight minutes, solo.
- **Rare things come back.** Set down and not taken, or left behind by somebody signing out, they return to whoever set them down.
- **Not built:** what it looks like on anybody. That waits for [the real bodies](https://github.com/jssblngr/mmoconcept/tree/claude/body-cleanup), at the creator’s word. Until then nobody else can see it. Nor the ring, nor any other named creature.

[Choices](decisions.md#25-december--the-first-necklace) · [Checks](playtesting.md#075--something-for-the-neck)

## 0.74 · Odds and ends · 25 December

**On `main` since 25 December.** Built and tested on Linux, not yet tried on a Mac. Version `0.74.0`, protocol 64; archive 21 and tile check `1991ac30c6f5` as before. **Host and players update together.** Saves are untouched.

What it is, with a picture and the Mac playtest route, is on the [spoiler page](teachers.md#a-playtest-route-for-both): step 6 of the second list, about five minutes, solo. No page a player reads says more than that small things were put right. [Checks](playtesting.md)

## 0.73 · The sea chest · 25 December

**On `main` since 25 December, at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Version `0.73.0`, protocol 63, archive 21, tile check `1991ac30c6f5`. **Host and players update together.** Once 0.73 has saved a traveller, older versions can’t open them.

![The chest, open beside the satchel](art/chest/open.jpg)

- **Every traveller has a sea chest** of 40 spaces, inside the street door of the Copper Kettle. **E** opens it beside the satchel. The server decides what goes in and out, and only for somebody standing there.
- **Ten goods to a space** in place of five. [What it changes](decisions.md#25-december--the-sea-chest)
- **Orris has something to say about it,** if asked.
- **Not built:** moving it by coach, and a bound chest of 60.

**Mac playtest route, five minutes.**
1. Gather a few things, then go into the Copper Kettle by the door facing the street. The chest is on your left. Press **E**.
2. Put one in, put all in, and double-click something in each window. Is it clear which button does what?
3. Run up to it and press **E** on the way: you should come to a halt beside it. Then click to run off with it open. Both windows should close and you should keep running.
4. Talk to Orris, then ask about the chest. Does **E** ever pick the chest when you wanted a person, or the other way round?
5. Quit, start again, and look inside.
6. Hunt for a while near town. Do you still notice your satchel filling up?

## 0.72.2 · A hand for Barrow · 25 December

**Creator direction.** On whether somebody in the world should fetch him for a player who can't: "No - players need to coordinate to raise him, and this is a small experience gain opportunity for healers".

**On `main` since 25 December, at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Version `0.72.2`; protocol 62, archive 20 and tile check `e78cef1f4e30` as before. **Host and players update together.** Saves are untouched.

- **Each Healer who lifts him learns 40,** as much as a mill rat teaches a beginner, however much they know, and once a day of the world. A first guess ([haul.json](../game/data/haul.json) `teaches`).
- **Only a Healer raises him,** also when playing alone. One is enough. [Decision](decisions.md#24-december--the-supply-road)

**Mac playtest route.** As a Healer, press into Barrow where he lies, and read the log: "You learn by raising them." He only falls now and then, so this may take a few journeys beside him.

## 0.72.1 · Healers not made to be alone · 25 December

**Creator direction.** "Healers should stop being able to solo stronger creatures due to lower damage output", with a hard time from about 150 ranks on, but the first 50 ranks as fast as a Fighter.

**On `main` since 25 December.** Built and tested on Linux, not yet tried on a Mac. Version `0.72.1`; protocol 62, archive 20 and tile check `e78cef1f4e30` as before. **Host and players update together.** Saves are untouched.

- **Healers mend themselves for half the Spirit and a third faster.** Alone, both have 50 ranks after about 88 minutes of hunting. *Bots.*
- **From about 100 ranks on a Healer needs company.** Alone their blows glance off whatever is beyond them. Of what a Fighter learns alone in an hour they get 92% at 70 ranks, 73% at 100, 17% at 150 and next to nothing from 200 on. *Bots.*
- **As before:** a Healer against rats and stoats, at any rank. A Healer beside a Fighter, because a creature that a Fighter keeps busy can be hit. Hard fights in company. Fighters against anything dangerous.
- **What it costs:** Healers who exist and hunt alone above 100 ranks will notice at once. Since rats fall faster (0.69.1), a new Healer who only mends beside two Fighters at the mill has less to do as well: 11 ranks after two hours and not 19.

**Mac playtest route (about 5 minutes, solo).**
1. A Healer above 100 ranks: rats first, then **F9** to a dusk stoat or a scout of the hive. Is it plain that this isn't for you alone, or does it look like bad luck?
2. The same Healer, hurt: **5**. Is mending yourself quick enough, or too quick?
3. A new Healer, alone with the rats for a quarter of an hour. Does it go well?

[Numbers](economy.md#an-old-healer-alone) · [Decision](decisions.md#25-december--healers-not-made-to-be-alone)

## 0.72 · Making things, simpler · 25 December

**On `main` since 25 December, at the creator’s word.** Built and tested on Linux, not yet tried on a Mac. Version `0.72.0`, protocol 62, archive 20 and tile check `e78cef1f4e30` as before. **Host and players update together.** Saves are untouched.

**Creator direction** after playing all three: the forge a little too hard, felling "definitely too complicated", fishing "a little too clunky and cumbersome". [Their words](decisions.md#25-december--making-things-simpler)

- **[Felling](crafting/felling.md):** E at the tree, E at the log. Nothing else.
- **[The forge](crafting/forge.md):** warming and striking stay. Every hot blow brings it nearer, nothing cracks, and the smith says when it is done. About half a minute for a head.
- **[Fishing](crafting/fishing.md):** cast, hook, follow the arrows left and right, caught. About 5 to 9 seconds a fish.
- **Not built:** fishing skill and gear, which the creator wants to decide what can be landed.

**Mac playtest route:** at the foot of each of the three pages, under ten minutes in all.

## Planned: every item but clothing and armour · 25 December

**Design only.** [Everything you can hold](crafting/items.md) leads to the weapons, the creatures with names and the whole list. **Spoilers.**

**Decided by the creator:** a necklace and one ring. Two weapons ready, at the hip and on the back. One sea chest in one place, moved by coach. Rare parts can be sold. An auction house in Fort Rostock, later. Everything else there is a proposal.

**For the armour session:** the [twelve places](crafting/items.md#what-you-can-wear-and-carry), with room for a shield in the left hand or on the back. **Built since:** ten goods to a space and the chest in 0.73, and Old Marrow's claw in 0.75. **The weapons** have a session and a branch of their own, `claude/weapons`.

## 0.71 · A light in the mist · 25 December

**On `main` since 25 December.** Built and tested on Linux, not yet tried on a Mac. Version `0.71.0`, protocol 61, archive 20, tile check `e78cef1f4e30`. **Host and players update together.** Once 0.71 has saved a traveller, older versions can’t open them. The game remembers where each traveller has walked, and whoever falls may get up as a small light and go for help.

![The town as a light sees it, and the light as the town sees it](art/wisp/town.jpg)

- **Space, a moment after you fall.** Your body stays. The light goes three times as fast as you run, over water and walls, but only where you have walked.
- **It sees what is warm:** people, fires and lit windows. The rest is mist. Only you see the blue thread back to your body.
- **A warm glow in the mist leads to each settlement you have been to,** the way you know. The nearest is the brightest.
- **Others see a small light without a name.** It can't speak, share or sense.
- **Raised, you are back at once,** wherever the light was.
- **A fall gets deeper** as before for two minutes, and then ten times slower.
- **E goes to ground,** from anywhere, in place of returning to the font. What the Earth wants for it is said first, without numbers. His shrines stand in Pebblewick, west of Chum's Toll, in Tamarak and in the Southern Forest, where Hodge sweeps him. Touch one, and it can be where you come up.
- **Wisps in the marsh never attack now.** They run as fast as you do, and hardly anybody ever hits one.

![His shrines in Pebblewick, at the toll, in Tamarak and in the Southern Forest](art/wisp/places.jpg)

![The thread, and the edge of the mist](art/wisp/mist.jpg)

![Two settlements, far off, by night and by day](art/wisp/ways.jpg)

**Mac playtest route (about 10 minutes, solo).**
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first. In GitHub Desktop pull, let the import finish and press **F5**. Press **F3** for the frame rate.
2. By the font press **F10**: a friend waits there. Then run out of town for a minute or more, over a bridge if you like. Only what you walk from now on counts.
3. Press **X** to fall. After a moment press **Space**. Click to steer, as when you run.
4. Drift about. Try to leave the way you came by. Then follow the warm glow back to town and stop beside your friend.
5. Lead them to your body, slowly enough for a runner. Wait there.
6. Do it again at night (**T** skips an hour).
7. Fall once more and press **E**. Read what is said, then **Esc** or **E**. You come up before the old man north of the font, muddy.
8. Look at him from a few sides, by day and at night. Talk to Tarn on the pier, twice.
9. **F9**, *The Southern Forest*, then run east and a little north for a minute and a half, to a clearing with a hut. Talk to Hodge, clean, and if you like fall there, press **E** and talk to Hodge muddy.
10. At night, from Tamarak about 400 m south into the marsh, to the small lights: run at one, stop, run again. Try to hit it.

*To judge:* is the thread the most beautiful thing there? Can you find your way? Is it too fast to steer, or too slow? Does coming back feel good? Would you know him from far off? Does it stay smooth beside him and in the mist?

[How it works](technical-architecture.md#getting-up-as-a-light) · [Checks](playtesting.md#getting-up-as-a-light)

## 0.70 · Barrow drives the coach, and an empty place costs nothing · 25 December

**On `main` since 25 December, at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Version `0.70.0`, protocol 60, archive 19 and tile check `b135a052c048` as before. **Host and players update together.** Saves are untouched. The server keeps one new file, `coach.json`.

![Barrow on the road, in the evening at the fort, and lying where he fell](art/frontier/barrow.jpg)

- **Barrow pulls the coach from the pier to Fort Rostock,** one way a day, in 65 real minutes. The goods are his passengers.
- **He can be killed, and stays there until a Healer raises him.** The creator: "let him lie there until someone heals him."
- **Oswin at the fort sells bandages,** and they get dearer each day Barrow lies on the road. The numbers are a first guess.
- **People cost nothing while nobody is near.** Creator direction, for the world to grow. The world starts with 294 MB in use where it had 457 MB, and 5,000 more residents would cost no more than today's 50. [Measured](decisions.md#an-empty-place-costs-nothing)
- **A monk of the Requited** shivers by Mab's fire at the halfway house.

**Mac playtest route (about 15 minutes).**
1. Press **F5** and look round Pebblewick. Is it as smooth as before, or smoother? Run through the village and look ahead: does anybody appear out of nothing?
2. Be at the pier about half past six in the morning, or walk east until you meet him. Walk with him a while, stand in his way, and talk to him.
3. Ask Wenna or Mab whether the coach has been by.
4. **F9** to Fort Rostock. Buy a bandage from Oswin, get hurt, and put it on from the satchel.
5. As a Healer, if you find Barrow lying in the road, press into him.

**Decided since:** only a Healer raises him, so that players look for one, and it teaches that Healer a little. That came with 0.72.2. [Decision](decisions.md#24-december--the-supply-road)

## 0.69.1 · Quicker with the rats · 25 December

**Creator direction.** "As fighters earn ranks with their fighter trainer, they should require less visits back to heal, as they should start killing the rats more and more efficiently".

**On `main` since 25 December.** Built and tested on Linux, not yet tried on a Mac. Version `0.69.1`; protocol 59, archive 19 and tile check `b135a052c048` as before. **Host and players update together.** Saves are untouched.

- **A trained Fighter often drops a rat with one blow,** and small game, crabs, stoats and bristlebacks sooner too. A beginner needs two blows for a mill rat, at 40 ranks it is one and a half.
- **Fewer walks to the well.** One mill rat at a time, back after 3 of them at 20 ranks, 6 at 40 and 10 at 60. Before it was 3, 4 and 4. *Bots.*
- **As before:** beginners, Healers, arrows, and everything as dangerous as a dusk stoat or more.
- **What it costs:** a Fighter alone has 50 ranks after 90 minutes of hunting and a new Healer after 105. They were nearly level. [Numbers](economy.md#a-new-healer-alone)

**Mac playtest route (about 5 minutes, solo).** With a Fighter of some 20 to 60 ranks, to the grain sheds northeast of the font. One rat at a time, then three. Do you feel stronger than on the first day? Is it too easy?

## 0.69 · After dark · 25 December

**On `main` since 25 December.** The creator leaves it to the lore session to merge what it has read and tested. Built and tested on Linux, not yet tried on a Mac. Version `0.69.0`, protocol 59, archive 19, tile check `b135a052c048` as before. **Host and players update together.** Once 0.69 has saved a traveller, older versions can’t open them.

What it is, the pictures and the Mac playtest route are on the [spoiler page](teachers.md#a-light-of-their-own), and no page a player reads says more than that not every light is a torch. [Checks](playtesting.md)

## 0.68.1 · Only sand · 25 December

**On `main`, asked for by the creator:** "the old buttons are still near the moonpool and should be removed lol". The two flat stones on the lagoon's shore, which did nothing since 0.64, are gone with their markers and their code. Ula says a gale had them. Built and tested on Linux, not yet tried on a Mac. Version `0.68.1`, protocol 58 and archive 18 as before, tile check `b135a052c048`. **Host and players update together.** Saves are untouched.

**Mac playtest route (one minute, solo).** **F9**, *Moonpool Basin*, and north to the water. Walk along the shore both ways.

## 0.68 · Healers give of themselves · 25 December

**Creator direction.** The class session's rules for healers, accepted whole: "love a healer continuing with their own health", with feedback, "such as a sound indicating they're taking damage", and the rest "sounds great".

**On `main` since 25 December, at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Version `0.68.0`, protocol 58, archive 18, tile check `d70f2497040b`. **Host and players update together.** Once 0.68 has saved a traveller, older versions can’t open them.

| By day | By night |
| --- | --- |
| ![A Healer in red light gives her own Health to a hurt friend in gold](art/healing/giving-day.jpg) | ![The same at midnight](art/healing/giving-night.jpg) |

- **Out of Spirit, let go and press again,** and a Healer goes on with their own Health. For raising too. It is always a choice.
- **You hear what it costs you:** a heartbeat. Your friend hears it softly. The ember turns deep red, the Health bar beats, and your face loses its colour.
- **The glow of mending sinks with the light about it,** gold or red. In the dark it shows who mends whom, and nothing of the way. A torch is worth as much as before. [Picture](art/healing/glow-in-the-dark.jpg): gold and red with no moon, red under a full moon, and a torch.
- **Spirit comes back slowly for everybody new,** and Ena's one lesson, **Kindling** (working name), mends that. After one it takes 73 seconds instead of 125, after seven 25.
- **A new Healer mends less and pays more,** until some 20 to 60 ranks of Mending.
- **Healers who exist keep every point** they earned. Spirit and Flow became Kindling. Tested with seventeen saves made by 0.62 itself.
- **In a hard fight giving is worth a lot:** a group of twenty ranks each comes home 69% of the time, as before 0.68, and 42% if their Healer won't give. *Bots.*

**Alone, a new Healer had the first 50 ranks about as fast as a Fighter in 0.68:** after about 105 minutes of hunting, a Fighter after 98. Before 0.68 it was 95. *Bots, two or three runs each. An earlier figure of 158 for the Fighter was wrong.* [How, and why](economy.md#a-new-healer-alone)

**What I would watch: a Healer who joins two Fighters on the very first evening and only mends.** Hardly anybody will begin like that. They have 15 ranks after two hours, where it was 10 in 0.62. But from about 25 minutes to an hour and a half, one den to the next takes 101 seconds and not 66, and for 15 of them somebody is hurt while the Healer has nothing to give. The Fighters learn a third less in that stretch. If it bores people, let a new Healer mend 3 Health a second and not 2: that is one number, `first` in teachers.json, and it takes nearly all of the waiting away. [All the numbers](economy.md#a-first-evening-of-only-mending)

**Mac playtest route (about 10 minutes, solo).**
1. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first. Pull, let the import finish, press **F5**, with a traveller who is a Healer. Turn the sound up.
2. Is anything missing? Look at your training (**L**) and at how fast the Spirit bar fills.
3. Take your ember in hand (**3**) and press **Shift+F10**. A badly hurt helper stands in front of you, and your Spirit is out. Press into them. Your hand lets go. Go on pressing: nothing more happens.
4. Let go of the mouse, then press again, and listen. Go on until hardly anything is left. Once on the Mac's own speakers and once with headphones.
5. **T** until it is night, and the same again, away from the town's lamps. Step back to your usual distance. Then take the torch (**2**) and compare.
6. With a friend, both new: half an hour at the mill, a Healer and a Fighter. Is there too much standing about?

**To judge.** Is it a heart, or a drum? Can you hear it on the speakers at all? Does it worry you enough near the end, and is it ever a nuisance? Would you know from ten metres away what somebody is doing? In the dark, is the glow plain enough, and still no use for finding your way? Does anybody begin it by accident?

[Checks](playtesting.md#068--healers-give-of-themselves) · [How it works](technical-architecture.md#068--giving-of-oneself) · [Decision](decisions.md#068--healers-give-of-themselves)

## 0.67.1 · After the first evening on a Mac · 25 December

**On `main` at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Version `0.67.1`, protocol 57, archive 17 and tile check `d70f2497040b` as before. **Host and players update together.** Saves are untouched.

The creator crossed the lagoon and talked to Pip, and what they found there didn't work for them. It does now, or should. Pip also has two new lines, in the creator's words. **Spoilers:** [what was changed and why](playtesting.md), in the part about the lagoon, and [the page about teachers](teachers.md).

**Mac playtest route:** [with spoilers](teachers.md#a-playtest-route-for-both), about five minutes, solo.

## 0.67 · Faces in the village, Chum, Tibb and the supply road · 24 December

**On `main` since 24 December, at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Version `0.67.0`, protocol 57 and archive 17 as before, tile check `d70f2497040b`. **Host and players update together.** Saves are untouched.

![Residents where they stand](art/looks/npcs/places.jpg)

- **Everybody has a head, hair and clothes of their own.** Creator direction: a builder that "replaces every NPC with a new model that it gets to customize and choose how they look". No two of the 50 share a face. [Who they are, and why](art/looks/npcs/README.md)
- **Chum** sits on a keg at the end of the pier and fishes, from half past six to eight in the evening, and sleeps in the hall of the mayor's house. He makes his proclamations at random, to his float. [The creator's words](decisions.md#24-december--chum-tibb-and-tolliver)
- **The errand.** Tarn walks to meet whoever steps off the boat and says they'll want to see the mayor. He gives no details. Chum approves whatever it was.
- **Tibb** wanders, says only what is true just then, and can't be spoken to. Built by the lore side.
- **Tolliver** is an imposing Knott. The toll "goes to the mayor", whom he has never met.
- **The supply road** is 13 m wide and clear from Pebblewick to the fort. Before, it ran through a log cabin, a market stall, a picnic table and the walls of a ruin, and four dens lay in it. [Everything that was changed](decisions.md#24-december--the-supply-road)

![The road before and after, before the toll, at the toll, at the halfway house and by the ruin](art/frontier/supply-road.jpg)

**Mac playtest route (about 15 minutes).**
1. Pull, let the import finish (longer than usual) and press **F5**. Walk round the green and into the tavern. Does everybody look like who they are, at play zoom? Is it as smooth as before?
2. Begin a new traveller, or land one, and step off the boat by day. Does Tarn reach you? Talk to him, then look for the mayor.
3. Talk to Chum, then to Tarn again. Stand by Chum a while: do his proclamations come too often, or not often enough?
4. Find Tibb and follow him a while.
5. **F9**, *Chum's Toll, at the bar*. Look at Tolliver. Run back towards Pebblewick as far as the halfway house, then on from the toll to the fort. Is the road wide enough, or too wide?

**Not in it:** Barrow and his cart, and bodies made only when somebody comes near. Both came with 0.70.

## 0.66 · Gawky and the bar · 24 December

![The loading screen, and signing in](art/online/loading.jpg)

**Creator direction.** On 0.63, on the Mac: "performance is overall a lot better. still an occassional loading hiccup, but overall much better." Then: "First time loading takes a long time also. Should we add a splash screen and loading bar", with "a weird awkward portrait of one of the Frock's with eyes looking in different directions", the version, and perhaps account and character selection there. And: "still definitely a 2 second hiccup when loading into the hive the first time".

**On `main` since 24 December, at the creator’s word, for playtest.** Built and tested on Linux, not yet tried on a Mac. Version `0.66.0`; protocol 57, archive 17 and tile check `dc21e5a5193d` are those of 0.64. **Host and players update together.**

- **Gawky, the version and a bar,** from the moment the window opens until the world is drawn. The bar moves when something is done. Solo, the world waits behind him.
- **The hive hitch is the graphics driver,** as far as can be measured here. The first time, it had to work out 67 ways of drawing things in the last 10 metres before the mouth. That now happens behind the bar, and **none are left at either doorway.** By the crack one is left, further in.
- **An ordinary start no longer looks over every file,** only one after something has changed. Until the world stood it took 10.5 seconds here, and now 5.7. A mistake in a data file still stops the world.
- **Signing in and choosing a character** happen beside him, online. Those screens were there already; solo play has one traveller and no such choice.
- **The title there is Frog Lord,** a joke of the creator's for friends and testers. The town and the world are still Kettlewick.

**The first start after an update is still the long one,** a little longer than before: 12.7 seconds here. Making the hive ready comes on top of all these figures: 3 to 4 seconds on the Mac, *a guess from what the hitch cost there*. Whether later starts pay that again depends on whether the Mac keeps it. If it doesn't, they may hardly be shorter than in 0.63.

**Mac playtest route (about 6 minutes, solo).**
1. In GitHub Desktop pull `main`, let the import finish and press **F5**. Time it from Gawky to the world.
2. Quit and press **F5** again. Time that too. This is the start you will usually see.
3. **F3**, then **F9** to **Ryebarrow**. Run to the hive's mouth and in. What is the longest frame?
4. Quit, start again, and go in by the crack in the South Farms first.
5. In full screen: does the picture hold still while the Mac slides into it?

**To decide.** Should solo play have several travellers to choose from as well? It would need more than one save.

[Checks](playtesting.md#066--gawky-and-the-bar) · [How it works](technical-architecture.md#066--the-loading-screen) · [Decision](decisions.md#066--gawky-and-the-bar)

## 0.64 · Quiet at the lagoon · 24 December

**Creator direction.** Two things players should find out by themselves, so they stand [on the spoiler page](teachers.md#the-way-over-the-lagoon) and not here. And a beginning of something larger: the world remembers where each traveler has walked.

**On `main` since 24 December, at the creator’s word.** Version `0.64.0`, protocol 57, archive 17, tile check `dc21e5a5193d`. No tile was baked. **Host and players update together.** Saves open as before. A 0.63 game opens a newer save too, and forgets what's new in it when it saves.

- **The two stones at Moonpool do nothing any more.**
- **Where somebody has walked** is kept with them in squares of 32 m, by the server, or by the solo game in its own save. No message can change it, and nobody is told of it. It's for something that is still being built. [How it works](technical-architecture.md)
- **Built and tested on Linux.** Not yet tried on a Mac, and the frame rate at the lagoon by night hasn't been measured.

**Mac playtest route:** [with spoilers](teachers.md#a-playtest-route-for-both), about five minutes, solo.

## The bar on 1 to 6 and the Abilities page · 24 December

**Creator direction.** "Should be able to hotkey items to swap them. That way I can quickly equip a torch or a sword or my solar ember as needed without taking my mouse away from movement." Some of today's actions go to an actions or abilities pane, to make way for others.

![A Healer's bar, with a torch in the right hand and the ember in the left](art/interface/bar.jpg)

- **Six places on 1 to 6:** sword, torch, ember, bow, mend yourself, and one to spare. Press for what you want in your hand, and whatever is in the way goes away.
- **Each thing has its own hand.** Shift and the number for the other. The bar shows an L or an R for what you hold.
- **An Abilities page (A)** lists what you have. Drag from it to the bar, or point and press a number.
- **The two buttons under the Spirit bar are gone.** Mending is still on 5. F, Q, P and B still work.
- **Unchanged:** the protocol, saves, the version and what any of it does in a fight. The bar is kept on your computer.

**On `main` since 24 December, at the creator's word.** Built and tested on Linux, not yet tried on a Mac. Only the players' side changed. With 0.64 the host has to update all the same.

**Mac playtest route (about 5 minutes, solo).**
0. If this traveller hasn't been in 0.62 or 0.63 yet, copy `clearing-v1.json` first, as [below](#062--the-lighthouse-small-needs-and-the-ember--24-december).
1. In GitHub Desktop choose `main`, pull, let the import finish and press **F5**.
2. Run about and press **2**, **1**, **2**, **Shift+2**, **1** without stopping. Borrow Linnet's bow and go between **4**, **1** and **2**.
3. As a Healer, press **3**, **2**, **1**, get hurt, and press **5**.
4. Press **A**. Drag things about with the trackpad, then point and press numbers. Drag one off. Quit and start again. Is it as you left it?

*To judge:* does each key put the thing in the hand you expected? Is the bar in the way when you run south? Can you see what's in your hands at a glance? Can your left hand find 5 and 6 without looking?

[The rules, and what comes next](abilities.md), with spoilers · [Checks](playtesting.md#the-bar-and-the-abilities-page)

## Mending after the fight · 24 December

**Creator direction.** The class session's rules for healers, accepted whole. This is the smallest of them, and stands by itself.

- **A wound can still teach a Healer** for a minute after the creature that made it has fallen, for two thirds of its lesson.
- **A new Healer with two Fighters has 25 ranks after two hours,** where it was 10. *Measured with bots.* The Fighters learn as much as before.
- **Nobody can farm it.** One creature never teaches anybody more than one lesson. [Rule, numbers and what was tried](economy.md#what-mending-after-the-fight-teaches).

**Also fixed: a rested Healer could be shut out.** About one Healer in ten who signed out with all their Spirit was told “Cannot open this traveler.” It depended on their exact training: eight ranks of Spirit, one full set from Ena, was one of the unlucky numbers. A number read back from a file came out a hair larger than the most they may have, and the save was taken for a forged one. Nothing was lost. Those travellers open again as they are.

No change to saves, the protocol or the version, 0.63.0. The server decides it, so only the host needs it. Built and tested on Linux, not yet tried on a Mac. On `main` since 24 December, at the creator’s word.

**Mac playtest route (5 minutes, with a Healer and a friend).**
1. Pull, let the import finish, and start your server again. Sign in, one as a Healer and one as anybody else, both still new.
2. Go to the mill. Let the friend take a few bites. The Healer waits until the last rat is down.
3. Press into the friend at once. After a moment the log says "You learn by mending them."
4. Do it once more, and wait more than a minute before you press. They are mended, and nothing is said.

## 0.63 · Smoother roads · 24 December

**Creator direction.** "Begin the fix to build new ground on a second core, and slow the game down in the background."

**On `main` since 24 December, at the creator’s word.** On the Mac: "performance is overall a lot better. still an occassional loading hiccup, but overall much better." It includes all of 0.62. Version `0.63.0`; protocol 56, archive 17 and tile check `dc21e5a5193d` are those of 0.62. **Host and players update together.**

- **New land is reckoned on another core and set down a few milliseconds a frame.** It stays out of sight until it is whole, and comes out the same as before.
- **It was more than the ground.** The longest hitches were a cave's rock, the timbers of Fort Rostock, models loaded for the first time, and the hive's walls holding up every other load.
- **Longest frame on four runs,** on a Linux PC without drawing: 47 ms to 23, 104 to 14, 454 to 23, and 123 to 16 on the way to the lighthouse.
- **In the background** it draws 30 times a second, or 15 when it can't be seen. The Graphics page can turn that off.

**Mac playtest route (about 8 minutes, solo).**
0. If you haven’t played 0.62 yet, copy your traveller first, [as described there](#062--the-lighthouse-small-needs-and-the-ember--24-december): 0.61 can’t open one that 0.62 or 0.63 has saved.
1. In GitHub Desktop pull `main`, let the import finish and press **F5**.
2. Turn on **F3**. Press **F9**, choose **The Rostock timber mill**, let it settle, then run east along the road to Fort Rostock. Note the longest frame, and how it felt against 0.61.
3. **F9** to **Ryebarrow**, run to the hive's mouth, go in and come out. Does the doorway hold still?
4. Look at the edges of the view while you run. Does anything appear late?
5. Click on another app for a while with the game still in sight, then cover it. Is the Mac cooler or quieter? Come back: is it smooth at once?

**Hitches that are left.** A jump with F9, and an arrival, still load everything there at once. Each floor of the lighthouse costs about 50 ms the first time you climb to it. **The first time something is drawn** the graphics driver prepares it, and that hitches too: 2 seconds at the hive on the Mac. [0.66](#066--gawky-and-the-bar--24-december) sees to the hive.

[Checks](playtesting.md#063--smoother-roads) · [How it works](technical-architecture.md#063--tiles-made-on-another-core) · [Decision](decisions.md#063--smoother-roads)

## 0.62 · The lighthouse, small needs and the ember · 24 December

Healers move from the moonstone to a sun ember, by the creator’s decision. **How they come by one is a secret for players to find out.** It is on [the spoiler page](teachers.md#the-coal-and-the-lighthouse-062), with a [route for the Mac](teachers.md#a-playtest-route), and not on this one.

**On `main` since 24 December, at the creator’s word.** Built and tested on Linux. Version `0.62.0`, protocol 56, archive 17, tile check `dc21e5a5193d`. **Host and players update together.** Once 0.62 has saved a traveller, 0.61 can’t open them. Nothing was tried on a Mac.

| | |
| --- | --- |
| ![The bay from the gallery](art/lighthouse/deck-town.jpg) | ![The stars from the gallery](art/lighthouse/deck-stars.jpg) |

- **A lighthouse on the bluff** northwest of the town: six floors, and a gallery where the view turns with you. The lamp doesn’t spoil the stars for whoever is up there. Inside, the land outside is out of sight, as in every house, until the last stair.
- **[Small needs](art/needs/needs.jpg).** Eight people in Pebblewick are missing something each day of the world. You hear about it, find it or fetch it, and hand it over. Nothing is counted and nothing can be earned.
- **The sun ember** is gold and white, in the palm of the left hand. Healing works exactly as it did, and [glows gold](art/lighthouse/healing-glow.jpg) now, not blue.
- **It goes dark when its Healer departs,** until it is lit again. Another Healer can light it from theirs.
- **A new way to become a Healer.** It begins with Sella, takes about half an hour, and can be done alone or with a friend.
- **Nobody is stuck.** Healers keep everything. Whoever was half way through the old trial asks Sella and loses nothing.
- **Moonpool** is all still there, and nobody needs it to become a Healer.

**Mac playtest route (about 8 minutes, solo).** The longer one, with the secret in it, is on the spoiler page.
0. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first. Without the copy that traveller can’t go back to 0.61.
1. In GitHub Desktop pull `main`. Open Godot, let the import finish and press **F5**.
2. Stand about in the town and listen. Find one thing, fetch another from somebody, and hand both over. The bottom of the satchel (**I**) says what you have.
3. Walk to the lighthouse from the signpost on the North Beach road, or press **F9**. Climb to the gallery and walk round the rail, by day and at night (**T** skips an hour).
4. Load an old Healer. Is anything missing? Heal somebody.

**To judge.** Is finding things a chore, or a reason to look about? Is the ember too small to see at your usual distance? Can you see the gold glow well enough on sunny grass? How is the frame rate on the gallery, by day and at dusk?

## Running arms · 24 December

**Creator direction.** "When running, with almost all races - they have a bug where their forearm and wrist point down. We need to straighten that to make it look more natural." Shown three ways to treat the sword hand: "same fix as the empty hand looks better".

![Everybody running, before and after](art/characters/running-arms.jpg)

- **Hands go on in the line of the forearm** at a run, for all fourteen painted bodies and the hooded traveller. The forearm in front comes up past level.
- **The sword arm too,** so the blade stands upright as that arm comes forward.
- **A bow leans outward** at a run. It would have crossed the face otherwise.
- **Unchanged:** walking, standing, fighting, the torch and the moonstone. So are saves, the protocol and the version, 0.61.0: anybody already on 0.61.0 can play with anybody who has this.

**On `main` since 24 December, for playtest.** Built and tested on Linux, not yet tried on a Mac.

**Mac playtest route (2 minutes, solo).** Run with the sword drawn, then press **G** and run without it. Turn hard and stop. Do the same as a Dwarf, a Knott and a Frosk, then with the practice bow in the archery yard. *To judge:* is the sword too upright? Do the arms swing enough, or too much? The walk still has a milder droop, about 20 to 35°. Should it go too?

[Cause and checks](playtesting.md#running-arms)

## 0.61 · Graphics settings · 24 December

**Creator direction.** "We're finally hitting a wall with the M1 Air, where it stutters sometimes when encountering new areas/hitting a large scale load, or with a lot going on when it's at full retina resolution." Keep the unscaled game as a choice. Add full screen, borderless and windowed, a resolution, low to max detail, and a frame rate lock.

**On `main` since 24 December, for playtest.** Built and tested on Linux, not yet tried on a Mac. Version `0.61.0`; protocol 55, archive 16 and tile check `d7baca502e52` are unchanged. **Host and players update together.**

![The Graphics page](art/system/graphics.jpg)

- **System has a Graphics page:** window, resolution, frame rate, level of detail, and how the game is running now. With nothing chosen the game is as it was.
- **A lower resolution draws the world smaller and leaves words sharp.** On an M1 Air at its usual setting, 1920 × 1080 draws 1728 × 1080 of 2880 × 1800, 36% of the pixels.
- **New land is set down one step a frame.** On the same walk past 40 tiles, frames over 33 ms went from 13 to 2 on a Linux PC, and the longest from 59 ms to 38.
- **Also fixed:** "Lightning flashes off" was forgotten at every start.

**Mac playtest route (about 10 minutes, solo).**
1. In GitHub Desktop switch to `main`, pull, let the import finish and press **F5**. If the window choices are grey, turn off **Embed Game on Next Play** in the menu of Godot's Game tab and press F5 again.
2. Run from Pebblewick into country you have not loaded yet, with **F3** on. Note the FPS and the longest frame.
3. **Esc** twice, then **Graphics**: **Borderless**, **1920 × 1080**, **Max**. Run the same way again. Is it sharp enough? Is it smoother?
4. If it still dips, try **High**, then **Medium**. Can you tell them apart at play zoom?
5. Go between the three window choices and press **F11** a few times, quickly too. Switch to another app from borderless and come back.
6. Quit and press **F5**. Is everything as you left it?

**A frame rate lock cannot hide a loading hitch.** The lock leaves the Mac time in hand and keeps it cooler, but a hitch is one long frame of work. The Air's own screen already holds the game to 60. On a 75 Hz monitor a lock at 60 is uneven, so **Display** is better there.

**Both proposals of 0.61 are built in 0.63:** new ground on another processor core, and slowing down in the background.

[Checks](playtesting.md#061--graphics-settings) · [How it works](technical-architecture.md#061--the-window-and-the-level-of-detail) · [Decision](decisions.md#061--graphics-settings)

## 0.60 · Plash's mirror · 24 December

**Creator direction.** The first talk with the barber should let you choose a skin colour, hair style, hair colour and, for men, a beard and its colour. Odd skins for Thoom, a wide range of furs and patterns for Fen. Five faces and 5 to 10 hairstyles for each people and sex. Dwarves with beards nobody can match. "Male thoom heads should be a bit smaller, and both male and female Fen heads should be larger." And "the slightly tilted halfling faces bother me a bit."

**0.60.2 takes the painted faces out of the mirror.** The creator, having seen the new ones: "the painted ones are definitely out of place. lets remove the painted ones from the character creator." A traveller saved with a painted face now has the same person made anew, and keeps everything else they chose. Tested on Linux, not yet tried on a Mac. Residents and shipmates are still painted until the NPC builder has given them new looks. Protocol 55 and archive 16 are as in 0.60.1, but **host and players update together.**

**0.60 is on `main` since 24 December, for playtest.** Built and tested on Linux, not yet tried on a Mac. It has the colours, patterns, markings, head sizes, hair, seventy new faces, beards, crowns for the Frosk women, more hair for women with things to wear in it, and the mirror to choose them in. Version `0.60.0`, protocol 54, archive 16, tile check `d7baca502e52`. **Host and players update together.** It follows 0.59.2 and keeps all of it: weather, running, the hidden outside, puddles and thunder. Once 0.60 has saved a traveller, 0.59 can't open them.

![The mirror's two pages: a Dwarf, a Human and two Thoom](art/looks/hair/mirror.jpg)

- **After the haircut you are turned to the mirror.** It shows you up close, and at the size others see you. Choose by clicking or with the arrow keys, **R** for a surprise, **E** when it is you. Until you go ashore you can sit down again.
- **Hair by picture.** Nine styles from cropped to long for each man with hair (seven for the Knott), and the one they came with. [Fourteen for each woman](art/looks/hair/README.md#the-womens-hair). Human, Elf, Dwarf and Halfling men have a tenth, thinning on top, for older faces. Each takes any of 18 colours, goes under a hood, and [moves](art/looks/hair/travellers.jpg) when you walk.
- **[Worn in the hair](art/looks/hair/women-ornaments.jpg)**, by women with hair: seven for all, such as a poppy, a wreath, a circlet and beads, and one of its own for each people. The mirror shows those that go with the hair she has. All of it goes away under a hood.
- **[All seven peoples](art/looks/people.jpg)** choose skin and eyes, and hair colour if they have hair. A beard can differ in colour from the hair.
- **[Beards](art/looks/beards/README.md)** on the five new faces of the Human, Alder, Halfling, Knott and Dwarf men. Nine are shared, from clean-shaven to the collarbone, one of them in tight curls. [Six more](art/looks/beards/dwarves.jpg) belong to Dwarves alone and reach the belly or the belt. They [swing](art/looks/beards/moving.jpg) when you run. The server refuses a Dwarf's beard on anybody else.
- **[Fen](art/looks/patterns.jpg)** have 17 coats and eight patterns. **Frosk** have 15 skins, eight kinds of markings and a colour for those. The women also choose a [crown](art/looks/faces/thoom_f-crowns.jpg) and its colour: pearls, tall horns, a brow fringe, short horns, curled horns, or none.
- **Bare skin takes the colour everywhere it shows,** down to the Zo man's open collar and both Zo's shoulders.
- **Heads.** Thoom men 86% of what they were, both Fen 122%.
- **[Every colour on a face](art/looks/swatches.jpg),** with its name.
- **The [Halflings' faces](art/looks/halflings-level.jpg) are level.**
- **Saved, and seen by everyone online.**
- **Fixed on the way.** After landing, the figure in the satchel stayed somebody else until the game was restarted.

**Mac playtest route (about 6 minutes, solo).**
0. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first. Without the copy that traveller can't go back to 0.59.
1. In GitHub Desktop choose `main` and pull. It is a large update, about 140 MB. Open Godot, let the import finish and press **F5**.
2. Press **N** to sail in again. Take a washroom, and tell somebody in the mess you are one of theirs.
3. See Plash. Pick each new face, and look at the ones you like from the side. Try every row on both pages, the surprise, a drag round the back, and **F** to step back. Is the small picture enough to judge by?
4. Talk to her again and sit down once more. Then put the cloak back on, become a Minou or a Frosk, and go back to her.
5. Choose long hair. On deck, run, stop and turn, and raise your hood (**H**). Look at yourself at the usual distance and at the closest. Then land, and open the satchel (**I**).

**To judge.** Which colours are too strong, or missing? Are the heads the right size? Is the first turn to the mirror quick, or is there a pause? Which hairstyles would you never pick, and which is missing? Does long hair move too much, or too little?

**[New faces](art/looks/faces/README.md) are in the mirror**: [seventy](art/looks/faces/all.jpg), five for every body. The creator asked for the Halflings first, because the painted ones are "detailed, but the tilt makes it very broken and ugly". The new ones look straight ahead. Number 1 of each five is the person in the painting, made again; for the Human man it is number 4. The creator saw early versions and asked for the men's heads, and the first woman's, to be more symmetrical: "the left side ... caved in slightly". Their skulls have two equal sides now. Then that the women's necks were "crooked": their heads now stand straight over the collar. Of the faces: "face quality is great though!!" The Dwarf women, the Elves, the Zo, the last two Human men and the Human women were made after that, overnight. The creator on seeing them: "you cooked, as the kids say!!" The Dwarf men and the Minou came after that.

**To judge on the Mac.** Do they belong beside the painted people? Which of the seventy would you change? Is there a pause when one is picked, or a beard? Do Dour's orange plaits stand out enough from his orange tunic at play size? And should the painted Halfling faces still be offered?

**The Dwarf man's new faces [arrive bearded](art/looks/beards/arrive.jpg),** each in another of the six. *Recommended, for the creator to change:* Dour the two plaits from the painting, Eager the door knocker, Canny white to the belt, Proud ring-bound, Jovial forked. With his painted face he keeps his painted beard. All five faces were worked over twice more on 24 December.

**The Minou's ten** each bring a coat of their own, which gives way to whatever coat and pattern the player picks. The men have broad jaws, so that men and women can be told apart: the creator's request. A Minou has no hair to choose, so the mirror shows them everything on one page.

**The Frosk are frogs now.** The Thoom became the **Frosk** ([decision](decisions.md#24-december--new-names-for-the-peoples)): [ten heads](art/looks/faces/README.md#the-frosk) of three kinds, common frog, bullfrog and horned frog. Gawky's eyes point two ways. The old painted head is set aside and shows nowhere in the game. A traveller saved with it gets the first new face. Plash is a Frosk of her own now, rosewater pink with pearls, and Rill in the mess is lagoon blue. Hands and feet are still the painted ones. In dark coats a Fen's hairs show now, so that a black head has a shape. The Thoom sailor's hood and shirt no longer take the colour of his hide.

**Not in this step.** A barber ashore and villagers using the same colours come after the creator has looked.

[Why](decisions.md#060--plashs-mirror) · [How it works](looks.md) · [Checks](playtesting.md#060--plashs-mirror)

## Inside, the outside is hidden · 24 December

**Creator direction.** "You can't see outside when you enter a building. There should be light that enters from windows, but the outside should be blocked. Just like when you enter a cave, with a smooth transition." The tavern came first. Then: "do both the mayors house and then boat together next", with a sunset before bed, and nobody aboard saying what time of day it will be on landing, because the arrival is at the server's hour.

After seeing snow on the tavern's tables: "Fix the snow falling inside buildings and other things (tents, etc)".

Then: "what if rain added some random mud puddles in some places? also lightning flashes and thunder for some summer storm systems?"

**On `main` for playtest** since 24 December, at the creator's word. How it plays on the Mac has not been reported yet. Version `0.59.2`, protocol 53, archive still 15, tile check `d7baca502e52`. **Host and players update together.** Saves don't change.

| First steps on deck | The end of the day |
| --- | --- |
| ![On deck](art/indoors/deck.jpg) | ![Sunset](art/indoors/sunset.jpg) |
| **The mayor's cellar** | **Before: the garden round the cellar** |
| ![Cellar](art/indoors/cellar.jpg) | ![Before](art/indoors/cellar_before.jpg) |

Films: [coming up on deck](art/indoors/deck.mp4) · [down to the mayor's cellar](art/indoors/cellar.mp4) · [the sunset](art/indoors/sunset.mp4) · [in and out of the tavern](art/indoors/walk.mp4).

**Puddles and summer thunder**

![Rain on the farm road, sun after it, and lightning by night outside and in the tavern](art/indoors/thunder.jpg)

- **Rain leaves puddles** in the roads above all, a few between the cobbles and on the grass. They fill from the deepest spot outward, mirror the sky, and shrink as the ground dries. They lie in the same places for everyone, every time. None under a roof.
- **They splash underfoot,** for you, others and creatures, with a sound of their own. They slow nobody.
- **Some summer storms are thunderstorms,** a bit under half. That is about one a day of real time through the summer, with roughly 40 minutes of thunder in it. The server decides which.
- **Everyone sees the same lightning,** and hears it three seconds later for each kilometre. Close by it cracks, far off it only rolls. It hurts nobody.
- **Indoors it shows at the windows,** and the thunder is quieter. In a cave or a cellar there is no light and little sound. There is none on the crossing.
- **Flashes are soft and single,** never two within five seconds, because flashing light can bring on a seizure in some people. **System → Lightning flashes** turns them off and leaves the thunder.
- **To try it,** the solo weather panel (**W**) has a new sky, *Thunder*, and wets the ground at once.

**Snow and rain stop at a roof**

![Above, before. Below, now: a tent, a market stall and the sawmill's lean-to](art/indoors/roofs.jpg)

- **Nothing falls, lies or puddles** in the three taverns and the mayor's house, or under tents, market stalls, porches, the gazebo in Pebblewick, the mill's and sawmill's sheds, the smithy's wing, the archery shelter, the watchtowers and blockhouses.
- **It is the rule, not only the picture.** Under any of them a torch stays lit in the rain, and no snow slows you or takes your footprints.
- **From under a tent or a porch you still see it coming down all round.** Inside a house you don't.
- **Tavern roofs now carry snow.** They stayed red while every other roof was white.
- At Cedarhearth and Fort Rostock the ground no longer covers the tavern's floorboards.
- Left out: the few centimetres under ordinary eaves, trees, gateways, stone arches and bridges.

**The mayor's house**
- **The garden is hidden on all three floors.** In the cellar it used to show all round, level with the floor, which is why the house seemed to slide.
- **The street closes in at the door only.** Going up or down stairs never opens it again. Half way, where one floor gives way to the next, only you are lit, so the change no longer jumps.
- **The hall and the study each get daylight from their own windows.** The cellar gets none, and its lanterns burn by day.
- **Whatever stands outside is taken away once the dark is whole,** in the taverns as well. Trees and lamp posts used to stand against it as black shapes.

**The Marigold**
- **Nobody below sees the sea.** Daylight comes in at the portholes and slides about the floor as she rolls. Her timbers creak, and the surf is quieter than on deck.
- **The sea comes up with the light over the last steps of the stair,** just after the barber takes the hood down. The camera stands back a little, unless you have set the zoom yourself.
- **The day passes while you hunt the rats.** You come up to a low sun.
- **Before bed the captain has you look at the sunset,** about 17 seconds, with the first of the islands off the bow. Click, **E** or **Esc** ends it early. Leaving in the middle loses nothing but the view.
- **You land at the world's hour, day or night.** Online it was always 10:00 before. The captain, the barber and the others no longer promise a time. Asked when you'll land, the captain says "Noon or midnight, the plank's the same width."
- **Her deck lanterns light at night.** They never had. Nobody saw it, because everyone came in by day.
- She now sails a little further north, where the sunset has open water beside it and land off the bow.
- **The crossing is always in fair weather,** so there is a sunset to see. At the pier you come up into the world's own weather.

**The taverns** are as before: a few steps of street show at each door, daylight falls in at the dormers, and the hearth and candles burn for whoever is inside.

**Mac playtest route (about 20 minutes, solo).** **F3** shows position and frame rate.
1. In GitHub Desktop choose `main`, fetch and pull. Open Godot, let the import finish and press **F5**.
2. **The mayor's house** at (1424, 3982). Walk in from the south, go down to the cellar, then up to the study. Does the house still seem to move?
3. Press **N** to sail again. It doesn't touch your purse. Play it through from the bunk, or press **N** aboard to skip to the next part.
4. Below deck: can you tell you're at sea before you've seen it?
5. Climb to the deck slowly the first time. Is it a moment?
6. Clear the rats, report to the captain, press *Thank you, Captain* and watch. Too long, too short, or right?
7. Sleep, and go ashore. Note the hour. Try it again with the clock at night (**T** ashore moves it on).
8. **The snow.** Press **W**, then *Antlers · winter*, *30 cm*, *Storm*, *Cedarhearth*. Go into the tavern at (3848, 6751) and stand on its porch. The market stall is at (3878, 6735). The logging camp's tents are 1 km southeast, at (4638, 6176).
9. **Puddles and thunder.** Press **W**, then *Rooster · summer*, *Thunder*, *Midnight*. Walk the farm road at (1440, 3876) through the puddles, then into the tavern at (1474, 3978) and down to the mayor's cellar. Try **System → Lightning flashes** off. Then **W**, *Fair*, and see the puddles in the sun.
10. Note the frame rate in the cellar, in the mess, at the sunset, and in both storms.

**To judge.** Is it too dark below deck? Is the light on the floor enough of a sign of the sea? Do the captain's four lines suit the captain? The picture shown while they sleep still has a golden evening in it, whatever hour they wake to. Is arriving at midnight a good first look at Pebblewick, or should new travellers be spared it? Does the bare ground under a tent look natural, or too neatly cut? Are the puddles too many or too few, and do they look like water at your screen's size? Is the lightning strong enough to feel, and gentle enough to live with? Does the thunder sound like thunder on the Mac's own speakers?

**Not tested here.** How any of it feels or sounds, and the M1 Air's frame rate. [Why](decisions.md#inside-the-outside-is-hidden) · [How it works](workshop.md#indoors) · [Checks](playtesting.md#inside-the-outside-is-hidden)

## 0.59.1 · Keep running · 24 December

**Creator direction.** "Pressing a button, such as accessing your inventory, or E to pick something up, or to talk to someone, shouldn't cancel mouse tracking movement." A conversation may close by itself when you stray, "and you keep moving". And "run up behind another player, pull them to swap positions, and keep right on truckin'!"

**On `main` for playtest** since 24 December, at the creator's word, before anybody had played it. Version `0.59.1`, protocol 52, tile check still `b6f69e722c06`, archive still 15. **Host and players update together,** because the server was stopping you too.

- **No key stops you.** Pages, picking up, setting down, talking, torch, bow, moonstone and the camera angle all leave you running. A click stops you, and so does **Esc** with nothing open.
- **E talks in passing.** The conversation closes by itself 6 metres off, a little over a second at a full run. Click once to stop and stay with them. Clicking on somebody stops you and speaks to them.
- **P at a run.** You change places without losing any speed, and the other person goes on as they were.
- **The pointer on an open page or a conversation doesn't steer.** You hold the way you were going until it comes off again. Over the map it still steers.
- **Resting, working and the System window still stop you.** You do those standing. So do the two solo test panels, **F9** and **W**.
- **Mended on the way:** online, **E** at the font while still running often did nothing, because steering already on its way cancelled the rest.
- **The same aboard the Marigold.**

**Mac playtest route (about 6 minutes).** Solo first, then with a friend or a second window.
1. Pull `main` in GitHub Desktop. Open Godot, let the import finish and press **F5**.
2. Run along the street in Pebblewick. Press **I**, **C** and **L** on the way, then move the pointer onto the satchel and click something. Do you keep your line? Does the moment when the pointer crosses the screen bother you?
3. Run past Nib and press **E**. Read what you can. Do it again and click once to stay.
4. Kill a rat and press **E** as you run over what it left.
5. Online, run up behind your friend and press **P**. Try it while they stand, while they walk the same way, and in a doorway.

**To judge.** Is 6 metres right for a conversation? Is holding your course while you point at the satchel better than turning toward it? Is running past people with P friendly, or pushy?

[Why](decisions.md#0591--keep-running) · [How it works](technical-architecture.md#0591--hands-and-feet) · [Checks](playtesting.md#0591--keep-running)

## 0.59 · Seasons, weather and the turning sky · 24 December

**Creator direction.** Months measured by the moon, each with its zodiac figure, as in Clan Lord. The figures stand in the night sky, never explained, for a scholar to work out. Snow north of Saint Jonn's Bridge and not south of it, lying all winter from Crosswind north and on high ground. Snow is slow, slides, and shuts the steepest slopes. Rain is bad for torches and snow isn't. Northern lakes freeze over for a short time. Weather is random, the server's, and the same for everyone. Then: the stars "as accurate as possible" by the hour, month and year; footprints; snow that packs down where people walk; lakes "super slippery with lots of inertia".

**On `main` for playtest** since 24 December, at the creator's word, before anybody had played it. Version `0.59.0`, protocol 51, archive 15, tile check `b6f69e722c06`. Host and players update together. Saves don't change.

**Later the same day,** after the creator had played it: spring buds, the rescue when a lake thaws, and two horizon stops on F9. A server needs it for the rescue. **Then, on 0.59.2:** the ice is heard before it goes, and staying out there has a price. The creator put both on `main` to try. It is still 0.59.2 and protocol 53, so it plays with any other 0.59.2. The server needs it, and players need it to hear the ice.

![Autumn, a snowstorm by Cedarhearth, a path trodden in the snow, and the first midnight of winter](art/seasons.jpg)

| | World time | Real time |
| --- | --- | --- |
| Day | 24 hours | 100 minutes |
| Month | 28 days, one moon | 46 hours 40 minutes |
| Season | 3 months | 5 days 20 hours |
| Year | 12 months, 336 days | 23 days 8 hours |

The world's first winter begins at 09:20 UTC on 24 December 2026.

- **The sky** is one sphere turning about a fixed point in the north: 15° an hour, about 1° further each night, a twelfth of the way round each month, and exactly back after a year. Each month has a figure in it, upright in the usual view at midnight on the month's first night. Seen from high ground that falls away to the north, on a dark clear night, by standing still.
- **Clouds** cast shadows that cross the land. Everyone sees the same ones.
- **Leaves** turn and fall everywhere. Grass goes to straw. In spring the trees [bud before they leaf](art/spring.jpg): only buds in the first month, small bright leaves in the second, full leaf by the third. Spruce and pine stay green all year.
- **Snow** slows, slides and shuts steep slopes. Roads are never closed.
- **Footprints** last about four minutes. Walking the same line packs the snow, and a trodden path is nearly a fifth quicker at 40 cm. Everybody shares it. New snow fills it.
- **Bare lake ice** slides you 12 metres after you let go. On grass it is 1.6.
- **Torches** go out in the rain, sooner in harder rain, and may not light again at once. Snow does them no harm.

**The sky has figures again, and they are ours.** The first twelve were Clan Lord's and were [taken out later on 24 December](decisions.md#24-december--clan-lords-own-work-taken-out). The creator has chosen [twelve of our own](decisions.md#24-december--earth-sun-and-moon), three to a season, in [zodiac.json](../game/data/zodiac.json). No player is told. **Every other star now stays put:** the same on every computer, never coming or going, only dimmed by dusk, haze and moonlight. The year, the moon, the seasons and the weather are as they were. The version is `0.60.1` and the protocol 55, so host and players update together. On `main` since 24 December, at the creator's word. Built and tested on Linux, not yet seen on a Mac.

**The lakes that freeze by themselves** begin at Crosswind. Since 0.100 one can walk there, and out on the ice in the coldest weeks.

**When a lake thaws,** whoever is out on it is brought to the nearest mainland, never an islet, however wide the lake. Whoever walked to an island over the ice is brought off it too. Both work awake, or at the next login, with a line that doesn't say who did it.

**It is heard coming.** The lake groans from about four minutes before, and cracks in the last 75 seconds. It is never a false alarm. **Whoever stays out on it all the same** pays for it: no Balance left, and a tenth to half of their Health, more the further out they were. Nobody dies of it, and nobody pays who was asleep, on an island or not warned. Any torch goes out. The creator asked for the warning and to consider a penalty; the size of it is a first try.

**Mac playtest route (about 10 minutes, solo).** **W** opens a panel with every month, sky, depth of snow and hour. Nothing in it is saved.
1. Pull in GitHub Desktop. Let Godot import, press **F5**, then **W**.
2. *Sky: Fair.* Close the panel and watch the shadows cross the fields.
3. *Bear · spring*, then **F9**, *The Southern Forest*: buds. *Swallow · spring*: first leaves. *Lantern · autumn*: colours. Then *Storm* in summer with a torch in hand (**F**), at *Midnight*.
4. *Antlers · winter*, *30 cm*, *Cedarhearth*. Walk back and forth on one line ten times. Then *A steep hill*, and try to climb it.
5. *Freeze every lake*, *Lake shore*, and walk north onto the ice. Run, let go, turn round. Then *Break up the ice*, go far out and listen. It goes after two minutes: once run for the shore, once stay. Freeze it again and quit the game out there, then start it.
6. *Antlers · winter*, *Under the stars*. Stand still a few seconds. Can you make out the figure? **T** moves the night on an hour; watch them turn. Then *Full moon*, *Midnight*: the faint stars are gone and the bright ones still there. Try the other months the same way.
7. For a horizon by day: **F9**, *The bluff over the cove* or *The sea from the North Moor*, and stand still.

**Played by the creator on the M1 Air,** 24 December: performance is "still great", and rain, wind and snow "all sound great". Spring had full-sized leaves too early, which is changed above and not yet seen by the creator.

**Still to judge.** Do the ice's groans and cracks sound right? They were measured, not heard. Is the price of staying out there fair? Is snow slow enough to matter and not a chore? Is the ice fun? Do the twelve read as what they are, and are the lines between their stars faint enough, or too faint?

[Why](decisions.md#059--seasons-weather-and-the-turning-sky) · [How](technical-architecture.md#059--seasons-and-weather) · [Checks](playtesting.md#059--seasons-and-weather)

## 0.58.1 · Woods without a ruler · 24 December

**Creator direction.** "The dead-straight forest edges. Blend those and make it more natural. There's a similar horizontal line south of South Farms where the South Forest begins."

**On `main` for playtest** since 24 December, at the creator's word. Version `0.58.1`, protocol 50, tile check `b6f69e722c06`, archive still 15. **Host and players update together,** because trees block the way. It includes the blows and the passage below. Saves carry forward, and nobody wakes inside a tree.

![Both old lines from above, before and after](art/forest-edges.jpg)

- **Both lines are gone:** east 2688, from the southern woods to the North Road, and north 1728, below South Farms. The woods cross in tongues, draw back into bays, and break up into copses and glades. The other sides of the old land got the same treatment.
- **The leaf litter follows the trees.** It used to stop short of the line too.
- **Nothing else moved.** No tree was taken out of the older land, only added. Dens, residents, roads, signposts, lakes and the timber road are as they were.
- **The land east of North Farms is woodier.** The frontier always had a spruce wood there. Only its eastern edge was showing.
- **The [travel map](world-map.md) is redrawn,** and every running time on it stayed the same.
- **Orris and Ula say M for the map.** They still said N, which has put you back aboard the ship since 0.58.

**Mac playtest route (about 6 minutes, solo).** **F3** shows position and frame rate, **K** keeps creatures from hurting you.
1. In GitHub Desktop choose `main`, fetch and pull. Open Godot, let the import finish and press **F5**.
2. Press **F9** and choose **The Southern Forest**. Walk due north for a minute, past North 1728. Can you tell where the line was?
3. **F9**, The Southern Forest again. Follow the footpath east, then north to the South Road. It runs along both old lines. Watch the frame rate near (2420, 1730), the busiest of the places that changed.
4. Cross the road and keep north to (2688, 3300), where the wall of trees was plainest.
5. Buy a map from Ula, on the shore by the West Pier (four glints), and read what she says. Then press **M**.

**To judge.** Does any edge still look drawn? Is there now too much wood, or too little open ground, east of the farms?

[How it works](technical-architecture.md#048--the-open-frontier) · [Checks](playtesting.md#0581--woods-without-a-ruler)

## Blows that land · 23 December

**Creator direction.** "Add feedback when you hit an enemy, so it sounds like the weapon connecting. Currently every swing sounds like it wiffs and misses. Also a blood splatter."

**On `main` for playtest** since 23 December, at the creator's word. Still `0.58.0` and protocol 49. Only what a player sees and hears changes, so it plays with any other 0.58.0 and the server needs no update.

![A hit, the drops, the last blow, and what is left on the ground](art/blow-lands.jpg)

- **A hit has its own sound,** a heavy, wet blow with an edge to it, louder than the swing under it. A miss is only air.
- **Blood** flies the way the blade was going and marks the ground for nine seconds. The last blow spills more and leaves a pool. Spiders and crabs bleed blue, redjaws amber. A marsh light only flares. Blunt arrows draw none.
- **The creature flinches as the blade arrives.** It used to happen before the blade got there. A creature killed by a blade falls after the blow, not before it.
- **Friends' blows** are seen and heard the same way.
- **Wolves, bears, foxes and marmots have voices.** The other eleven kinds without one are now marked as silent on purpose.
- **Sound aboard the Marigold works.** Every footstep raised an error and cut off other sounds, and the ship's map stayed in use after landing (the fix is `0abeca70` from `character-quality-pass`).

**Mac playtest route (about 5 minutes, solo).** Sound on. **F3** shows position and frame rate, **K** keeps creatures from hurting you.
1. In GitHub Desktop choose `main`, fetch and pull. Open Godot, let the import finish and press **F5**.
2. Press **N** to sail in again. Walk about below: footsteps on boards. Go down to the hold and fight the rats.
3. Ashore, the mill rats at the grain sheds, (1519, 3995). Swing at one, then at the air beside it. Shut your eyes: can you tell which is which?
4. Something bigger: the bristlebacks northwest of the village, (1192, 3669). The crabs on the shore, (1230, 4265), bleed blue.
5. Fight several at once and watch the frame rate. With a friend online, watch and listen to *their* blows.

**To judge.** Is the blow too wet, too heavy or too loud after the twentieth? Is there too much blood, or too little? Does it stay too long?

[Why](decisions.md#blows-that-land) · [Sound](sound.md#choices-and-their-reasons) · [Checks](playtesting.md#blows-that-land)

## 0.58 · The passage to Pebblewick · 23 December

**Creator direction.** A newcomer's area inside a ship sailing from the mainland. You wake hooded, with nobody able to tell who you are, and find that out room by room: washroom, mess, barber, captain, five rats, sleep, and ashore at Pebblewick for good. Two washrooms, "the washroom of the gender they were choosing", with door pictures instead of words. A cloak in the closet to change people. NPCs who peer under the hood, regret losing you and joke about your height. Then: "it feels like a lot is cramped together", with room to learn to steer, and "a second below deck where the food stores and rats are that's a large open area". The hooded figure may be used for GMs. The old human model goes.

**On `main` for playtest** since 23 December, at the creator's word, to be tried on the live world. Version `0.58.0`, protocol 49, archive 15, tile check `0c6bdbd8ccd5`. It includes the archery yard below. Host and players update together. Once 0.58 has saved a traveller, 0.57 can't open them, so back up first.

| Your cabin | The mess |
| --- | --- |
| ![Cabin](art/passage/cabin.jpg) | ![Mess](art/passage/mess.jpg) |
| **The hold** | **In port** |
| ![Hold](art/passage/hold.jpg) | ![Port](art/passage/port.jpg) |

- **The Marigold has three floors.** Deck, living deck and an open hold. There is more than three times the floor there was in the first build, and the rats are spread down a hold of 264 m².
- **Your washroom makes you a man or a woman,** and you can swap in the other one until you leave the ship.
- **Seven people at breakfast,** one of each people. Tell one of them you are theirs, and [confirm it](art/passage/people.jpg).
- **The barber takes your hood down.** Hair and skin were listed there as *To come* until [0.60](#060--plashs-mirror--24-december).
- **The captain** gives you a dagger, and four glints when the hold is quiet. [On deck](art/passage/captain.jpg). Then you sleep, and wake in port.
- **In port** the cabin glass asks if this is you. The other washroom and the cloak in the closet still work. The gangway warns you that it can't be undone.
- **The fourteen painted figures are the travellers now,** solo and online, saved and shared. The original human and Human New are gone. Travellers from before become the nearest painted figure.
- **The hooded figure** is also for game masters: `cloak NAME` in the server window. `sail NAME` puts a traveller back aboard to choose again.

**Mac playtest route (about 10 minutes, solo).**
0. Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` if you want to go back to 0.57 with that traveller.
1. In GitHub Desktop choose `main`, fetch and pull. Open Godot, let the import finish and press **F5**.
2. Press **N**. Your own traveller sails in again and keeps everything. Pressing **N** aboard skips to the next step.
3. Steer about before you do anything. Is there room to learn it in the cabin, the lobby and the mess?
4. Take one washroom, then the other. Talk to somebody in the mess who is *not* yours as well as somebody who is.
5. After the barber, talk to the others in the mess again: the jokes about your height, and what they say about your cloak. Then try the closet.
6. Up to the captain, down to the hold, five rats, back, sleep. In port, change your mind once, then go ashore.
7. Watch the frame rate (**F3**) on deck and in the mess. It is the main thing to learn.

**On the live world.** Back up world-data, update the server first ([host guide, section 10](host-guide.md#10-update-to-a-new-version)), then every player. A new traveler starts aboard; `sail NAME` in the server window puts an existing one there.

**Not tested here.** The M1 Air's frame rate, how the steering feels indoors, sound, and a real newcomer who has never seen the game.

**To decide.**
1. **Painted outfits are fixed.** Shirts, dyes, the circlet and the Healer's white can still be owned and worn but no longer show on a traveller. Cutting one figure into pieces is the smallest experiment.
2. **Settled: the captain is a woman,** Hesper Rudd. The creator, on 24 December: "no, absolutely not. Captain Hesper Rudd is the strongest woman I know." Her name, words and looks are in [voyage.json](../game/data/voyage.json).
3. **All names aboard are placeholders.**

[Decisions](decisions.md#058--the-passage-to-pebblewick) · [How it works](technical-architecture.md#058--the-passage) · [Checks](playtesting.md#058--the-passage)

## 0.57 · The archery yard, and the bow online · 23 December

**Creator direction.** Training targets in the fighters' yard, and somebody there who gives you a training bow and some free ammo. Anyone can use it, "but it does nearly zero damage to any real creature". Targets get the same circle as creatures when the shot would hit them. Real bows and equipment are specified later. Then merge, to hear from players.

**Implemented for playtest** (`0.57.0`, protocol 48, tile check `0c6bdbd8ccd5`, archive 14). **Host and players update together.** Saves carry forward.

- **Linnet, a fletcher, stands in the Fighter's Yard** and lends a bow to anybody, of any calling. Ask "May I borrow a bow?" Saying hello fills your quiver to 20 arrows, free, as often as you like.
- **Four straw targets** stand 4, 6, 7.5 and 9 metres north of the open ground beside Linnet. The last needs almost the whole draw.
- **The orange ring** lies round the feet of whatever the arrow would hit if you let go now, straw or creature. It is bolder than in the trial, to show on bare earth. A pale ring shows where the shot will reach once it is drawn.
- **The straw answers.** It shakes, it thuds, and the log says "Dead centre.", "A good hit." or "The edge of the straw."
- **Blunt arrows.** Twenty make one sword blow. A creature still notices, and still comes for you.
- **It works online,** and the server decides every shot. Others see you draw and see your arrows fly.
- **Q** takes up the bow once you have been lent one, and puts it away. Before that, Q says who to ask.
- **Gone:** Shift+Q, which switched the trial's direction. Shots go away from the cursor.
- **Learning from a kill reaches 12 metres,** up from 9, so that an archer at full range is counted. This applies to swords and healers too.

| The ring | Linnet |
| --- | --- |
| ![A target ringed in orange in the Fighter's Yard](art/bow/yard.jpg) | ![Linnet lending a bow](art/bow/linnet.jpg) |

**Playtest route (about 5 minutes, solo or online).**
1. Pull `main`, let the import finish, and press **F5**. Go to the Fighter's Yard in Pebblewick. In solo play press **F9** and choose it from the list.
2. Ask Linnet for a bow. Is it clear what to do next without anybody telling you?
3. Stand beside Linnet and hit all four targets. Does the ring tell you when to let go?
4. Walk about and shoot from other places. Can you begin to judge the distance without the ring?
5. Leave the yard and shoot a bristleback. Is it clear why it isn't hurt?
6. Online, stand beside somebody who is shooting. Do their arrows look right?

**Worth asking players:** did you turn the way you expected? Was the wait for a long shot tense or only slow? What would you want a real bow for?

**Not tested here.** Play over a real internet link, the sounds, two-finger holds on a Mac trackpad, and the frame rate on the M1 Air. **Not kept:** whether the bow is in your hand and how many arrows are left. After signing in again, press Q, and the quiver is full. [Decisions](decisions.md#057--the-archery-yard) · [Checks](playtesting.md#057--the-archery-yard).

## 0.56 · A bow to try, and creatures that notice sooner · 23 December

**Creator direction.** Ranged combat by right click, hold and drag, and release. It stops a runner dead and turns them round, to aim behind them. A curved line shows how far the shot goes. Without a ranged weapon it only turns you. Creatures should notice from further off rather than ignore distant hits, ranges should stay manageable "even with training", and arrows should do less damage. "If a newbie is able to snipe some enemies at the expense of ammo, that's ok too."

**First playtest, 23 December: "feels GREAT!"** Two changes asked for, both in now:
- **The pull is measured from your character, not from where you clicked,** so that ranges can be learned with practice. The strength already was, on level ground, but the line hid it: every shot began at its shortest. Now the whole shot shows faintly at once. On high ground, where the camera lifts, it was measured from the middle of the screen; that is mended, and the view levels out while you aim.
- **A draw time, which training shortens.** The bright line grows along to where the cursor asks. The longest shot takes 1.5 seconds untrained (it was 1.2), and nearer ones less. **Aim** quickens it, toward half that and never quite there. It never sends an arrow further.

**This was the solo trial, on a branch.** It reached `main` with [0.57](#057--the-archery-yard-and-the-bow-online--23-december), which changed how you get a bow, what it does to creatures, and where it can be used. What follows is the trial as it was played.

- **Q takes up a bow** with 20 arrows, and puts it away again. It needs both hands, so the sword, torch or moonstone goes away.
- **Hold the right button to aim, and let go to shoot.** You stop, turn away from the cursor and stay put. Pull the cursor further from you for a longer shot. **Space** does the same, for a trackpad.
- **Steering stays on.** If you were running, you run on when you let go.
- **The bright line is the shot you would get now.** It turns orange when something is in the way. Let go early for a shorter shot. Let go at once, or bring the cursor back onto yourself, and you keep the arrow.
- **Nine metres at most,** whatever you have trained.
- **An arrow does half what a blow does** and costs the same Balance.
- **Whatever you hit knows it.** What fights comes for you, further than it would normally follow. What runs, runs.
- **Out of arrows,** the line is grey and the log says so. Press **Q** twice for more.
- **With no bow,** the right button only stops you and turns you round. Bites from behind hurt more, so that is worth something.
- **Bristlebacks, stoats, striders, hounds, mossbacks and vicious rats notice you from further off.** [The numbers](bestiary.md#noticing-from-further-off).

| At once, part way, and there | Drawn |
| --- | --- |
| ![The line growing toward a bristleback](art/bow/grow.jpg) | ![The bow drawn](art/bow/draw.jpg) |

**Mac playtest route (about 10 minutes, solo).**
1. In GitHub Desktop switch to `claude/focused-gauss-u70u7a`, pull, let the import finish, and press **F5**.
2. Before taking the bow, run, then hold the right button. Do you turn the way you expect?
3. **Q**, then shoot at nothing for a minute. Click near yourself, then far off, without dragging. Does the same place on the screen always give the same shot? Is 1.5 seconds a good wait for the longest?
4. Find a bristleback. Shoot it, run, and hold the right button while it chases you. This is the moment the whole idea is for.
5. **Shift+Q** makes shots go *toward* the cursor instead. Do step 4 again both ways.
6. Try **Space** on the trackpad.
7. Shoot a hare or a deer, then something in a pack.
8. On a hilltop, aim and watch the view level out. Does that get in the way?
9. Walk a road you know without the bow. Do creatures wake too soon now?

**Not tested here.** How it feels, two-finger holds on a Mac trackpad, the sound of a shot, and the frame rate on the M1 Air. **Worth knowing:** on open ground a perfect archer is never touched by anything slower than a runner. [What that looked like](decisions.md#056--a-bow-to-try). [Checks](playtesting.md#056--a-bow-to-try).

## 0.56 · A System window, 5 to mend and M for the map · 23 December

**Creator direction.** Self-heal on a number key, "like 5", and the map on **M**. A system menu with some basic settings, and a list of keys: not editable, "but should show all the dev keybinds for now".

**Implemented for playtest.** It is on `main`: the creator asked for the merge on 23 December, before playing it. Version `0.56.0`, protocol 47, the tile check and archive 14 are unchanged, so it plays with any other 0.56.0.

- **5 mends you** as a Healer, and stops it. In a conversation 5 is still the fifth choice.
- **M opens the map.** **N** does nothing now.
- **Esc opens System,** once there is nothing left for it to stop or close. So does the cog at the lower right.
- **Settings:** sound, volume, full screen, camera angle, frame rate and position, and quit. Online, also back to your travelers. They are remembered on your computer. Before this, only sound was.
- **Keys:** every key, development ones included. The ones that do nothing where you are, solo or online, are grey.

| Settings | Keys |
| --- | --- |
| ![Settings](art/system/settings.jpg) | ![Keys](art/system/keys.jpg) |

**Mac playtest route (about 5 minutes, solo).**
1. In GitHub Desktop switch to `main`, pull, let the import finish, and press **F5**. If your traveler has not been in 0.56 yet, copy the save first, as [One world](#056--one-world--23-december) says.
2. Walk, then press **Esc** twice: once to stop, once for System. Is that second press ever a surprise?
3. Change the volume, the camera angle and full screen. Quit from the window, press **F5** again and see that they stayed.
4. Open **Keys** and try a few with it open.
5. **M** for the map. As a Healer with the moonstone in hand and some Health missing, **5**.

**Not tested here.** Hearing the volume change, and full screen on a Mac. If Godot shows the game inside its own editor window, Full screen is greyed out and says so. [Checks](playtesting.md#056--the-system-window) · [Decision](decisions.md#056--the-system-window-and-two-keys).

## 0.56 · One world · 23 December

**Creator direction.** Merge the whole Open Frontier into the current game. The hive's redjaws stay, in the frontier's bodies. The creator asked for it on `main` on 23 December. [The numbers for the toll](decisions.md#056--one-world) are in; its price is unchanged.

**Implemented for playtest** (`0.56.0`, protocol 47, tile check `dda3985cc141`, archive 14; host and players update together). It is on `main`. Saves carry forward. Once 0.56 has saved a traveller, older versions can't open them, so back up first.

- **One map.** 951 tiles: the Reach, the frontier's lakes, forests and settlements, and the hive under the North Farms. 5,151 creatures of twenty-four kinds.
- **Everything `main` had is still there:** the hive and the doorways you can see through, clear water, the draw, fishing, felling and the forge.
- **Clear water everywhere,** on the frontier's lakes, rivers and marsh too.
- **The redjaws have new bodies.** All nine castes, told apart by size and colour. [The Queen before and after](art/hive/queen-0.56.jpg).
- **The map and the signposts of 0.55 reach the frontier.** You are in the right spot on the painting out there too, still under fog: nobody sells maps of it yet. Nine new signposts point the way, and the old ones no longer call those roads shut.
- **The painted travellers moved from N to J,** because **N** opened the map then. The map has since moved to **M**.
- **F9 opens the list of places,** now with seven stops *Under the farms*. **Shift+F9** steps through them.
- **Wolves, moose and bears are tougher** than on the frontier branch, to match how `main` made dangerous creatures. The four hardest have the raise you asked for, and are as hard to hit as the Queen or harder. [What that means in a fight](decisions.md#056--one-world).

**Mac playtest route (about 20 minutes, solo).** **F3** shows your position, **T** skips an hour. Watch the frame rate throughout: it is the main thing to learn.
0. Your traveller carries over. To be able to return to an older version with them, first copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing`.
1. Quit Godot. In GitHub Desktop choose `main` and pull. Open Godot and let the import finish. It takes several minutes the first time. Press **F5**.
2. **F9**, *The mouth, North Farms*. Walk in. Do the new redjaws read as well in a fight as the old ones?
3. **F9**, *The Queen's Chamber*, with **K** for safety. Look at her, then leave.
4. **F9**, *The Blackspruce*. This is the heaviest view in the game. Run through it for a minute.
5. **F9**, *Chum's Toll, at the bar*. Look at the water under the bridge, then press **T** until it is dark.
6. **F9**, *Tamarak* and *Fort Rostock, west gate*. Do the ground and water look like one world with Pebblewick?
7. Fish from the West Pier for a minute, to see that nothing there changed.

**Not tested here.** The M1 Air's frame rate, how it feels to play, and a real group in the new country. [Checks](playtesting.md#056--one-world).

## 0.55 · A map with fog on it, and signposts that point · 23 December

**Creator direction.** Lost players need signposts or directions that work, or a way to get to know where they are. Then: "a world map with a fog of war that's lifted for specific regions by purchasing maps or getting them as quest rewards", with "a small gold marker of where your character is", which "will also help us stay true to the concept map". The creator asked for a trial of it.

**Implemented for playtest.** It is on `main`: the creator asked for the merge on 23 December. Version `0.55.0`, protocol 46, tile check `7d1fdda5303c`: host and players update together. Saves stay at archive 13, and older ones open as before.

- **The map is the concept painting.** Press **M** (it was **N** at first) or the new button at the lower right. It opens on you, follows as you walk, and does not stop you walking. Scroll or pinch to zoom, drag to look round, and one button finds you again.
- **You are the gold arrowhead.** It points the way you face and shows even in the fog. Nobody else is ever drawn on it.
- **Four parts, each its own map:**

| Map | How you get it |
| --- | --- |
| Pebblewick | Everyone starts with it |
| North Farms | Orris gives it with the pay for three rats. Someone paid before 0.55 can ask |
| South Farms | Ula sells it, 4 glints |
| North Beach, to Moonpool | Ula sells it, 8 glints |

- **Everything else stays fog,** including Cedarhearth, Tamarak and Fort Rostock, which are painted but not built. Ula is the salt dyer on the shore south of the pier.
- **Twenty-five signposts** stand where roads part, with arms that lead where they say. Come near and a card gives each place, an arrow the way to steer, and the minutes to run there. Shut roads say so. They replace the old posts, which pointed nowhere in particular.
- **B** now also says how far off the nearest signpost is, and which way.
- **Hidden places stay hidden.** No sign or label names them. *The painting itself does show the redjaw burrows and the crack in South Farms to anyone who has those maps.*
- **Wrong directions put right.** Orris, Sella, Iri, Vey and Ula each gave a direction that no longer matched the land.
- **Also fixed:** Tarn’s goods had grown so many that his window ran off the screen and hid the question about the rod. Goods now turn by the page.

| The map on your first day | A signpost and its card |
| --- | --- |
| ![The map page](art/map/page.jpg) | ![A signpost](art/map/signpost.jpg) |

**Mac playtest route (about 10 minutes, solo).** **F3** shows your position.
1. In GitHub Desktop switch to `main`, pull, and press **F5**. The first start imports the painting and takes a little longer.
2. Press **M** on the green. Is it clear at once where you are? Zoom, drag, find yourself again, then walk with it open.
3. Walk up to the signpost on the green, then follow its arm to North Farms without using anything else.
4. Kill three rats at the grain sheds north-east of the font, collect your pay from Orris, and watch the fog lift.
5. Buy a map from Ula, south along the shore from the pier. Then walk off into the fog: does the marker alone help enough, or too much?

**Not tested here.** The trackpad gestures, the lettering in the Mac’s own font, and the frame rate on the M1 Air. Prices and the shapes of the four parts are first guesses. [Checks](playtesting.md#055--a-map-and-signposts) · [Decision](decisions.md#055--a-map-with-fog-on-it).

## 0.54 · Doorways you can see through · 23 December

**Creator feedback.** Walking from the hive's entrance into the hive, the whole screen went black despite a torch, until inside the next zone, and the same at the deeper ones: "disorienting and confusing. I thought it was a bug." The creator also asked for a full map of the hive in the style of the concept maps.

**Implemented for playtest.** It is on `main`: the creator asked for the merge on 23 December, before playing it. Version `0.54.0`, protocol 45 and the tile check are unchanged, so it plays with any other 0.54.0.

![Before and after](art/hive/doorway.jpg)

- **Nothing goes dark.** The black was put there on purpose, to hide the jump between floors. It is gone at all ten doorways. Now you see the next floor ahead, with its own light and whatever is waiting in it, and the one you left behind you. Your torch stays lit and the picture doesn't jump as you cross.
- **The crack in the South Farms** leads from daylight straight into the dark, so there the one view melts into the other in half a second.
- **Online,** friends and creatures just beyond a doorway can be seen from this side. That part needs the host to run this build too.
- **Walls no longer break into black teeth** in tunnels that run north and south, which showed most at the 30° view.
- **[A map of the whole hive](art/concepts/maps/redjaw-hive.jpg)** (spoilers), kept with the concept maps and not in the game.

**Mac playtest route (about 10 minutes).**
1. In GitHub Desktop switch to `main`, pull, and press **F5**. Take a torch.
2. Go in at (1757, 4946) and walk down through the first doorway, then back up. Does it feel like one tunnel?
3. Go on to the Gardens, and to the Warrens if you can. Try the 30° and 45° views.
4. Watch the frame rate (**F3**) within 25 m of a doorway.

**Not tested here.** The M1 Air's frame rate. Both floors are drawn near a doorway: about 60,000 to 100,000 more triangles in the tunnels, and a third to a half longer a frame in software. That is about as many triangles as the biggest rooms. At the mouth it is the other way about, half the time it took, because the fields outside are no longer drawn. [Checks](playtesting.md#054--doorways).

## 0.54 · Clear water · 23 December

**Creator direction.** Another pass at the water: it looked painterly but "slightly low quality and pixelated". Make it look like real water, with fluid motion, some translucency, clouds reflected, and fish under the surface where they belong. And "it would be cool to see the moon reflected in the water also", even when it is directly overhead.

**Implemented for playtest.** It is on `main`: the creator called it beautiful and asked for the merge, with the fishing work in mind. Only the picture changed. Version `0.54.0`, protocol 45 and the tile check are as they were, so it plays with anyone on 0.54.0.

- **You can see into it.** Water is now a clear surface over a real bed: sand and shingle, sunlight playing over them in nets, shadows of piles, boats and people. Colour comes from depth, green in the shallows, teal out to sea, darker in rivers.
- **It moves like water.** Forty-four waves of different lengths, each at its true speed, so the surface gathers and crosses without repeating. The tides, surf and currents of 0.45 are the same underneath.
- **Things disturb it.** Wading, boats and the swell round the pier's piles send out rings that spread, cross and come back off the bank.
- **It mirrors the sky:** haze, drifting clouds, nearby lamps, and the moon in its real phase.
- **[The moon](art/alive/water-moon.jpg)** lies in the water in the ordinary view. It comes up on the right, is nearest you at its highest, and leaves on the left. This is a small cheat: the moon painted in the sky keeps low over the horizon, and a true reflection of it would never be in view.
- **[Fish](art/alive/water-fish.jpg).** Silver shoals along the beach, bass further out, trout holding against the river’s current, slow carp in Moonpool. They dart away when you wade close. The same places always have them. They are scenery and can’t be caught.
- **[Fishing](crafting/fishing.md) comes first where people fish.** Within a cast of the pier, the beach beside it and the rocks in Aroo’s River there are none of the scenery fish, so every fish you see there can be caught. The moon in the water dims while your line is out, because the rings and the wake you have to read are as pale as it is.
- **Moonpool keeps its secret.** Clear water would have shown the hidden causeway to anyone who looked down. While it is shut it now lies under the bed, and you see it rise through the water when it opens.
- **Also fixed:** a straight seam in the clouds, due north. It is now due south, where the camera never looks.

![Before and after](art/alive/water-before-after.jpg)

**Mac playtest route (about 10 minutes, solo).** **F3** shows your position, **T** skips an hour, **Y** moves the moon on.
1. In GitHub Desktop switch to `main`, pull, and press **F5**. Watch the frame rate from here on: this is the main thing to learn.
2. Walk out on the West Pier to (1300, 3928). Look at the bed under the piles, then fish (Tarn lends the rod): does the float, its rings and the fish’s shadow read as well as before?
3. Walk south along the beach to (1318, 3885) and stand in the surf for a minute. A silver shoal lives just beyond it.
4. Press **T** until about 23, with a full moon (**Y**). Find the moon in the water, from the pier and from the beach.
5. Walk to the Wend at (2041, 3720), wade across and look at your wake and the white water.

**Not tested here.** Frame rate on the M1 Air: with the software renderer here, a view full of sea takes a quarter to a third longer than before, and land no longer. How it feels in motion: I judged single frames and short sequences. [Checks](playtesting.md#054--clear-water).

## 0.54 art pass · The hive, redrawn · 23 December

**Creator direction.** Bring the hive up to the new player models. The cells and eggs looked low quality, and this first dungeon should make a great impression.

**Implemented for playtest.** It is on `main`. The creator asked for that on 23 December, before playing it. Looks only: version `0.54.0`, protocol 45, tile check `b503c7563fbc`, archive 13, footprints and positions are all unchanged, so it plays with any other 0.54.0.

![Before and after](art/hive/before-after.jpg)

- **Comb and eggs.** Real six-sided cells with depth: honey, capped, empty, and here and there a grub. Eggs let light through and something curled up in them stirs. The eggs that hatch, the Queen’s comb and [Queen’s amber](art/hive/amber.jpg) match.
- **Everything else that stands about** was sculpted again: resin, fungus, glowworms, roots, pillars, larders, shed skins and spoil. Comb, resin, roots and worms now sit against the walls instead of floating before them.
- **Walls and floors.** Lumpy worked clay that glowing things light from the side, cracked and damp floors, comb underfoot in the Brood, still pools, and rubble, roots and stray comb along the walls. Dust hangs in the air.
- **A little brighter** between the lights, and cooler, so honey and resin look warm and creatures are easier to see. The Old Cut is as dark as before.

**Mac playtest route (about 10 minutes).**
1. In GitHub Desktop switch to `main`, pull, and press **F5**. The first start imports the new models and takes a little longer.
2. Go in at (1757, 4946) and walk down to the yellow floor. Stop in the first big chamber: does it feel like a place? Watch the frame rate.
3. Go as deep as you dare. The Great Garden, the Warrens and the egg chamber are the heaviest to draw.
4. Is it still dark enough to be a hive? Can you pick out creatures and eggs in a fight, above all on the comb floor?

**Not tested here.** The M1 Air’s frame rate: the heaviest views draw about 190,000 triangles in 100 calls, up from about 63,000 in 76. The redjaws were then the plainest thing in the hive; they have new bodies [since 0.56](#056--one-world--23-december). [Checks](playtesting.md#054-art-pass).

## 0.49 · The Redjaw Hive · 23 December

**Creator direction.** The first large hunting dungeon: a sprawling maze under the North Farms, with a second way in from the South Farms that only pathfinders can use. It gets harder the deeper you go, down to an egg chamber and the Queen. About 100 ranks can start in the shallow parts. The Queen needs an organised group of five to ten at 500 to 600 ranks or more. It should teach new players how creatures notice them.

**Implemented for playtest.** It is on `main` since `0.54.0` (protocol 45, tile check `b503c7563fbc`, archive 13 unchanged; host and players update together), where it joined fishing, felling and the forge. The creator put it there on 23 December before playing it. The branch called it 0.49.

- **Four floors and a maze on each,** 79 chambers in all, joined by ten doorways. You walk down a tunnel and are one floor down, still walking. [Map, with spoilers](art/concepts/maps/redjaw-hive.jpg) · [who is where](art/hive/plan.jpg).
- **Each floor has its own light and its own lesson.** Yellow Runs, green Gardens, red Warrens, honey-coloured Brood. [Pictures](art/hive).
- **Noticing is the lesson.** Foragers outside see barely past their jaws and walk slower than you. Workers call their neighbours. Scouts see far, draw a breath and shriek. Warriors’ dens hum, then boil out along the tunnels at a time nobody can predict. Others lie half buried until you step on them. No creature follows through a doorway, so there is always a way to safety.
- **They hunt by the tunnels, not through the earth.** One on the far side of a wall doesn’t know you are there.
- **The egg chamber** hatches around you as you walk. **The Queen** calls her brood four times as she weakens, more of them for a larger group. She returns 90 to 144 minutes after she falls and leaves Queen’s amber one time in four. Nothing uses it yet.
- **The amber is drawn for** (0.49.1). It [lies glowing](art/hive/amber.jpg) where she fell. Whoever took part in the fight has 90 seconds to reach for it with **E**, or to leave it for a friend, and one of those who reached gets it at even odds. No party is needed: [the fight is the party](decisions.md#0491--the-draw).
- **Corrie,** whose field it was, stands on the path to the hole and explains the rules in their own way.
- **312 redjaws in nine castes,** 24 of them outside. They drop chitin and ichor, which Nib buys at 3 glints each.

**Mac playtest route (about 20 minutes, by day; F3 shows your position).**
1. In GitHub Desktop switch to `main`, pull, and press **F5**.
2. Walk to the North Farms and find Corrie at (1733, 4947). Ask about walking past them. Then do it: how close can you pass a forager?
3. Follow the path to the mouth at (1757, 4946) and go in. (The walk into the dark felt like a fault. It is [changed](#054--doorways-you-can-see-through--23-december).) Watch the frame rate at the bottom of the way in and in the first big chamber.
4. With about 100 ranks, hunt the yellow floor. Can you find your way back out? Find a scout and see what happens if you let it finish.
5. With a Pathfinder of rank 2 or more, look for the crack at (1846, 2945) in the South Farms.
6. When friends are on: go down to the red floor and stand in a barrack until it hums.
7. **Try the draw without the Queen.** Double-click Kettlewick.command, wait for both windows, then type **3** in its Terminal window and press Return. Practice amber appears beside Mara. Press **E** in each window, or in only one. It crumbles once it is drawn.
8. If a group ever brings the Queen down and she leaves amber: did everyone understand what to do, and was 90 seconds enough to raise the fallen? Alone it simply lies in her bundle.

**Not tested here.** How any of it feels, and the M1 Air’s frame rate underground. The difficulty comes from [scripted parties](economy.md#049--the-redjaw-hive), which follow orders better than people do and are worse at improvising. [Checks](playtesting.md#049--the-redjaw-hive) · [Decisions and open questions](decisions.md#049--the-redjaw-hive).

## 0.48 · Growing over years · 22 December

**Creator direction.** Review the progression, find the strongest builds, balance Fighters and Healers, and pace ranks over several years. People should grow slowly into further country and gain something from helping others in easier country.

**Implemented for playtest** (`0.48.0`, protocol 21, tile check `d9be37906ffb`, archive 13; host and players update together). It is on `main`. The creator put it there on 23 December before playing it, so nothing here has been felt by a person yet. 0.47 cannot read saves made by 0.48: back up shared worlds first.

- **Every rank helps, each a little less.** No skill runs straight up for ever or stops dead after a few ranks. The strongest Fighter build found is now worth about the same as sensible, even training; it was nearly twice as strong.
- **Slower country.** The forest, the surf hounds and the mossbacks are harder. The elder mossback needs a practised group. Near Pebblewick nothing changed.
- **Healers can grow alone** to about 650 ranks, and are worth more to a group than a third Fighter.
- **Dangerous creatures are harder to hit** without Aim and Force. Fighters hardly notice. Healers and wayfarers miss more the farther they go, and help a group most by mending and raising. Nothing changed near Pebblewick.
- **No carrying.** You learn from the part of a fight that people at your level fought. One blow beside a veteran no longer pays in full.
- **Raising teaches,** more for a harder blow, once the creature that did it has fallen too. [Being hurt or felled over and over earns nothing](economy.md#what-raising-teaches).
- **A helping hand.** If a companion shares with you, guard or mend them in country you have outgrown and you learn a little too.
- **Travellers keep every rank and possession,** but are weaker than before with the same ranks.
- **Varn makes Fighters.** Pebblewick’s champion stands at the yard gate day and night, takes Travellers into his guild once they have ten ranks (about half an hour), and cheers everyone on as they grow. Sella now makes only Healers. Brunna, new in the hollow on the Reedsward, teaches Fury at about 50 ranks.
- **Pace, projected:** 30 to 60 ranks on the first evening, about 630 to 840 after a year at five hours a week, 1,340 to 1,500 after five. Someone always alone reaches about 290 to 340, then 520 to 590. [All the numbers](economy.md#048--growing-over-years).

**Decided:** disciplines [stay at 1,000 to 1,500 ranks](decisions.md#creator-decision-disciplines-open-at-1000-to-1500-ranks), about a year of play, with quests, bonuses and a library to come. Anyone [may receive any number of shares](decisions.md#creator-decision-anyone-may-receive-any-number-of-shares). A wayfarer is [a healer, not a fighter](decisions.md#creator-direction-a-wayfarer-is-a-healer-not-a-fighter).

**Mac playtest route (about 15 minutes, by day; F3 shows your position).**
1. In GitHub Desktop switch to `main`, pull, and press **F5**. With a new traveller fight the mill rats at (1519, 3995). It should feel as it did.
2. With your usual traveller, try the three dusk stoats at (2122, 3910), then the two Holt hounds at (2312, 3904). Do they feel like the next step or like a wall?
3. With a friend on the same version: have them share with you (**S**). At the mill rats let them strike while you draw bites or mend. The log should say "You learn by helping." Then kill one yourself and see what it says.
4. Take a Fighter and a Healer to the Holt hounds together. The Healer should see "Your swing misses" more often than the Fighter. Does it feel like a healer out of their depth, or just unlucky?
5. With a new traveller, hunt a rat, then walk east from the font to Varn, in the red cloak at (1471, 3933). Train with Bram and Ena until he will take you. Is half an hour right, and is he someone you’d want to be? With a Fighter of 50 or more ranks, talk to him twice and then find Brunna at (1980, 2860).

**Not tested here.** How any of this feels to a person. The bots steer well and never tire, and the years are a projection from their fights. [Checks](playtesting.md#048--growing-over-years).

## Makers · building has begun · 23 December

**Creator direction.** The [crafting specification](crafting/README.md) stands, with one push back: build engaging mechanics wherever possible, "such as a fishing mechanic that's engaging". Separate sessions build the pieces, and the planning session reviews each and merges it to `main`.

- **Now:** [progress](crafting/progress.md) says what is built, tested and on `main`. `main` is at 0.54.0 (protocol 45; host and players update together), with [the Redjaw Hive](#049--the-redjaw-hive--23-december) in it.
- **To play: [fishing](crafting/fishing.md)** (0.52). Borrow a rod from Tarn at the West Pier, East 1333, North 3930, and start on the beach just north of it. Six kinds, one old fish, and a rule to find. [Eight-minute Mac route](crafting/fishing.md#mac-route).
- **To play: [felling and splitting](crafting/felling.md)** (0.53), four ash trees in the meadow behind the tavern, East 1473, North 4011. Lay a tree where you want it, then open the log along its grain. [Five-minute Mac route](crafting/felling.md#mac-route).
- **To play: [the forge](crafting/forge.md)** (0.51), at East 1496, North 3922 in the Fighter's Yard. Beat a bar into an axe head. It teaches itself as you go. [Five-minute Mac route](crafting/forge.md#mac-route).
- **Design:** [the game in each craft](crafting/play.md) has fishing, felling and the forge in full.
- **For builders:** [the build spec](crafting/build.md) has the packages, the shared contracts and what finished means.
- **The gate:** nothing after the first three activities is built until the creator has played them.

## 0.48 · The open frontier · 22 December

**Creator direction.** The world should feel large and immersive without being boring, and settlements a couple of minutes apart make no sense. Bring the environments up to the standard of the newer characters. Add many more animals and monsters, right for their country, that act with some intelligence. Then, while it was being built: much larger north-east lakes, Crosswind in the shape on the concept map, a timber mill east of Chum's Toll, soldiers at the toll who turn away the weak, and a list of landmarks on F9.

**Implemented for playtest** (`0.48.0`, protocol 21, tile check `3b5a470c6e06`, archive 12; host and players update together). It was built on the branch `claude/gracious-noether-rtqzey` and joined the rest [in 0.56](#056--one-world--23-december). Play that instead.

- **The size of it.** [Four times the land](art/frontier/map.jpg): 934 tiles from 236, 25 km² to walk. The old roadblocks are open. Walked at full speed, Pebblewick is 11.3 minutes from Fort Rostock, 11.3 from Cedarhearth and 10.5 from Tamarak.
- **Something on the way.** Three main roads, a rim road, a timber road and eleven side trails, with camps, ruins, cairns, mileposts and people along them.
- **Settlements.** [Cedarhearth](art/frontier/cedarhearth.jpg) on its cleared hill, the logging camp on Talon Bend, [Tamarak](art/frontier/tamarak.jpg) on stilts, [Fort Rostock](art/frontier/fort.jpg) behind its timber walls, and the [mill](art/frontier/mill.jpg) that sawed its logs. Each of the first, third and fourth has a spring where the fallen of that country wake.
- **Chum's Toll is guarded.** [Captain Edda and three soldiers](art/frontier/toll-night.jpg) hold a bar across the bridge. Travellers with 500 ranks or more, over every skill together, walk through. Anyone else is turned back or pays 12 glints for one crossing. Coming back is free. The server decides. Both numbers are in [gates.json](data-files.md#guarded-gates).
- **Lakes.** Talon Bend and Keg Lake are about a kilometre across and can be walked to. Crosswind, Mudpool and Longreach are drawn at full size on the distant map. The land around them opened in 0.100.
- **Wildlife.** [Fifteen new kinds](art/frontier/wild.jpg), nine new ways of behaving and 4,860 creatures in 1,597 dens (343 before), each in its own country: seals and pipers on the shore, herons, toads and wisps in the marsh, deer and foxes in the fields, wolves on the downs, moose, boar and bears in the woods, marmots on the moor, Redjaw near their burrows. [How they behave](bestiary.md#the-wild-things-of-048) (spoilers).
- **The look.** New painted ground for each region, undergrowth, eight new kinds of tree, and butterflies, drifting leaves and fireflies. Log cabins, stilt huts, tents, watchtowers and signposts are now original models in the game's own style.
- **F9 lists landmarks** in solo play: [30 places](art/frontier/landmarks.jpg), new ones first. Click one to go there. **Shift+F9** still steps through every region.

- **Fitted to 0.46 and 0.47.** The painted travellers can carry the torch in either hand. The toll's choices and the eleven new trade goods have icons in the new windows, and the cave is on the landmark list. The new goods also fill a satchel sooner.

**Mac playtest route (about 15 minutes, solo).** **F3** shows your position, **T** skips an hour ahead.
1. Start as in [0.56](#056--one-world--23-december).
2. Press **F9** and choose *Chum's Toll, at the bar*. Try to walk through, then press **E** at Captain Edda. Press **T** until it is dark.
3. **F9**: *Fort Rostock, west gate*, *Cedarhearth*, *Tamarak*. Walk round each for a minute.
4. **F9**: *The Long Downs*. Run at some deer, then walk at them. Stand still if wolves find you.
5. Walk one road all the way, Pebblewick to Chum's Toll (about 8 minutes). Is it long and interesting, or only long?

**Not tested here.** Frame rate on the M1 Air, first of all in the Blackspruce and at the toll after dark. Whether eleven minutes feels right on foot. Whether the animals read as clever or as busy. [Checks](playtesting.md#048--the-open-frontier).

**Settled since.** A Fighter can reach 500 ranks (about 2,000 kills). The raise for the four hardest creatures is [confirmed](decisions.md#056--one-world). The timber road round the toll is by design.

**Open for you.** [Two questions](decisions.md#open-questions-from-048): whether 11 minutes on foot feels right, and whether 2,000 kills is a fair price for free passage.

## 0.47 · A new interface · 22 December

**Creator direction.** A better character screen, better inventory management, a satchel with a limit that a larger bag raises, a player list and a friends list. Redo the conversation window, which looked "a little sloppy/lazy". And Ommet "should be some crazy brain surgeon": residents are [eccentric, strange and unhinged on purpose](decisions.md#creator-direction-residents-are-unhinged-on-purpose).

**Implemented for playtest** (`0.47.0`, protocol 20, tile check `3506b890a74a` unchanged, archive 12; host and players update together). It is on `main`.

- **[One window, four pages](art/interface/pages.jpg).** Character, Satchel, Ledger and Travelers (shared play). They share one place, so nothing opens on top of anything else. Buttons at the lower right show their keys, how full the satchel is and how many friends are here.
- **Character.** Your traveler, large and turnable, with a place for everything worn and carried, both hands included: sword, moonstone or torch. Choose a place to see what you own for it and put it on. Below is what you are learning and what you have learned, in words.
- **Satchel.** Eight spaces. Five of one good share a space, and a garment takes a whole one. Tarn sells a canvas pack (14 spaces, 6 glints) and a hide pack (20 spaces, 12 glints and 4 hound hides). What doesn't fit stays on the ground. **Older saves lose nothing**: an overfull satchel keeps everything and only stops taking more.
- **Setting goods down.** One or all of a kind. Anyone can pick them up for ninety seconds, which is also the first way to give a friend something.
- **Travelers.** Who is online and your friends, here or away, with Share, Sense and Befriend beside them. A friend's arrival is announced. The list is private to your account and nobody is told they were added. It still shows only names and sharing.
- **[Conversation](art/interface/conversation.jpg).** The resident's live portrait, their trade and what they say, then grouped choices with prices, icons and reasons. Number keys choose. Nib sells one or all at once.
- **Ommet, brain surgeon.** New greeting, warnings, asides, white wool and a head mirror. What untraining does and costs is unchanged.
- **Smaller things.** Refusals now say why. The icon library replaces the hand-drawn icons. A Credits page on the sign-in screen, because those icons ask for credit.

![Before and after](art/interface/before-after.jpg)

**Mac playtest route (about 10 minutes, solo).**
1. Pull `main` in GitHub Desktop and press **F5**.
2. Press **C**, **I** and **L** in turn, then the buttons at the lower right. On the character page choose **Shirt** and change it.
3. Hunt rats in the malt yard, gather, and set some barley down from the satchel. Step away and pick it up again.
4. Sell to Nib with the number keys and with **Sell all**. Buy a canvas pack from Tarn on the West Pier.
5. With a friend online, press **O**. Befriend them, have them leave for over a minute and return.

**Not tested here.** How the text and icons read on the Mac's screen, frame rate with the window open, and whether eight spaces feels right rather than annoying. [Checks](playtesting.md#047--a-new-interface) · [Decisions](decisions.md#047--a-new-interface).

## 0.46 · Dark nights, the moon and a cave · 22 December

**Creator direction.** Nights dark enough that a torch is often needed and the distance is hard to see. A moon that goes through its phases in 28 days, is recorded, and decides how dark the night is. A day of 100 real minutes. A cave near Pebblewick, nearly pitch black without a torch. A torch for either hand.

**Implemented for playtest** (`0.46.0`, protocol 19, tile check `3506b890a74a`, archive 12; host and players update together). It is on `main`.

- **Nights.** Under a [new moon](art/alive/night-new-moon.jpg) you see a few steps. Under a [full moon](art/alive/night-full-moon.jpg) you can walk without a torch. The distance goes with the moon: nothing past about 50 m from new moon to half, and a dim, open view under a full one. Days look as they did.
- **The moon** takes 28 of the world's days to go round, a little under two real days. It rises, sets and is lit as its phase says. The server works it out from its clock, so everyone sees the same one and it survives a restart. At nightfall the log says what kind of night is coming.
- **[The torch](art/alive/night-torch.jpg).** Everyone has one, old travellers included. **F** lights it or puts it out, **Shift+F** changes hands, or use the hand sockets in the satchel. In the left hand your sword stays out, but a Healer's moonstone is stowed. In the right hand the sword is put away. It never burns out, and other players see its light.
- **The cave,** "the Wickless" for now, is north of Pebblewick: [four chambers](art/alive/cave-torch.jpg) in a loop, one way in, nobody living there yet. From the first step in, nothing outside can be seen. [Daylight or moonlight falls in at the mouth](art/alive/cave-mouth.jpg) and fades over the first several steps.
- **Hands and wrists.** Hands now close round what they hold, and short sleeves no longer leave a gap at the wrist. The gap was there before the torch.

**Mac playtest route (about 10 minutes, solo).** **F3** shows your position, the moon and how dark it is. **T** skips an hour ahead and **Y** moves to the moon's next phase (Shift for back).
1. Pull `main` in GitHub Desktop and press **F5**. Press **T** until about 23, then **Y** a few times and watch the green go from full moon to new.
2. At new moon, walk east out of the village's lights to about (1600, 3990) without a torch. Then press **F**.
3. Follow the path from (1454, 4077) to the cave mouth at (1406, 4099). Go in without a torch, then with one.
4. Turn round in the first chamber and look at the mouth. Try it by day, at full moon and at new moon.

**Not tested here.** Frame rate on the M1 Air with a torch in hand, above all in the cave, where its shadows move all the time. How dark the darkest night looks on a real screen. [Checks](playtesting.md#046--dark-nights-the-moon-and-a-cave).

## 0.45 · Rivers, surf and tides · 22 December

**Creator direction.** "Update the water with fluid physics - fast moving rivers and surging ocean waves with changing tides." Then: "fix that dock/pier and remove the plane rectangle underneath the boards. Let's make it look like a real pier." And on the tide: the level should truly rise and fall, and be realistic enough to use for puzzles later.

**Implemented for playtest** (`0.45.0`, protocol 18, tile check `0ddd6028b005`, archive 11; host and players update together). It is on `main`.

- **Rivers.** The Wend and the Aroo [run at speeds worked out from their real banks](art/alive/wend-rapids.jpg): quick in the narrows (almost 4 m a second), slack where they widen. Fifteen boulders stand in the Wend, and the current splits and turns white round them.
- **Surf.** Swell comes in from the west, slows, closes up and turns to face the beach, breaks, runs up the sand and drains back. Harbours and coves are calmer than open beaches.
- **Tides.** [High at 3 and 15, low at 9 and 21](art/alive/tide-low-high.jpg) by the world's hour, so everyone sees the same tide. The whole surface rises and falls 0.57 m, which moves the shoreline about 6 m. Wet sand and a line of weed mark how far it came, and the boats at the pier rise and fall with it.
- **The pier.** Rebuilt in timber: separate boards on beams, braced piles standing in the water, mooring posts, a rope, a ladder, and a landing across the end. The slab is gone. The boards stand 1.3 m above mean water, up from 0.56, and a gangway slopes down to the beach. The piles are dark and weedy as far as the tide reaches.
- **A longer day.** 100 real minutes, up from 50, [as the creator decided](decisions.md#creator-decision-a-100-minute-day). The host's version sets it in shared play.
- **Wading.** Travellers crossing a ford stand knee-deep and leave ripples.
- **Water still stops you where it did.** The only new places to walk are the pier's landing and its gangway. The tide only covers sand that was already walkable, and it stays walkable. Currents and waves don't push anyone. The creator has since suggested that they should: [proposal](decisions.md#proposal-wading-against-the-current).
- **Sound fits the current map** (added after 0.45.0, same version and protocol). The walled wind stays in Pebblewick, surf only where the sea is, a hammer rings in the Fighter's Yard by day, and mill rats squeak. Inside the Wickless the wind and birds stop. [Listening route, about 12 minutes](sound.md#mac-listening-route). The new fit has not been heard yet.

**New healing sound (22 December, after 0.45.0).** The creator asked for the "weird bell sound" to go, and for something low, slow and eerie, "like something coming from a moon". Healing is now a [low moonstone hum](sound.md#choices-and-their-reasons) that opens and closes a little more than once a second, and raising the fallen is the same voice climbing an octave. Client sound only: version, protocol and tile check stay the same. To hear it: open `game/audio/audition.tscn`, press **F6** and click `care`, then `raise`; or heal yourself in play with **M**. It was measured, not heard, before it was handed over.

**Mac playtest route (about 10 minutes, solo).** **F3** shows your position, **T** skips an hour ahead and **Shift+T** goes back.
1. Pull `main` in GitHub Desktop and press **F5**. Walk up the pier from (1328, 3928) to its landing at (1289, 3928) and watch a few waves come in.
2. Press **T** until it is about 9, look at the piles and the beach, then again at about 15.
3. Walk east to the Wend at (2013, 3768) and follow the bank south past the boulders: (2022, 3664), then (2058, 3540).
4. At about 19, stop on the [bluff at (1030, 4313)](art/alive/viewpoint-sunset.jpg) and look down at the cove.

**Not tested here.** Frame rate on the M1 Air, above all beside the Wend, the dearest water to draw. Whether the pace of the waves and the river feels right. [Checks](playtesting.md#045--rivers-surf-and-tides).

## 0.44.1 · Both lines of work together · 22 December

The mayor's house and stacked floors (0.42.3, on `main`) and the living village (0.43 and 0.44, on `claude/beautiful-cerf-j6ya7j`) were built side by side. This version joined them, and was merged to `main` on 22 December.

**Host and players update together:** `0.44.1`, protocol 17, tile check `d5b9e6882853`, archive 11. Saves from either line load.

- The [mayor's house](art/alive/mayor-night.jpg) has lit windows, a porch lamp and a lamp on each floor after dark.
- Its pale walls are drawn slightly darker, because the brighter 0.43 sun bleached them at noon.
- Meadow plants clear away over the open cellar.
- Residents belong to the street: they don't bump into, talk to or wait for anyone upstairs or in the cellar.

**Mac playtest.** Do the 0.44 route below, then the [mayor's house check](playtesting.md#mayors-house) once by day and once at about 21.

## 0.44 · Firelight and cliffs · 22 December

**Creator direction.** Dress a cottage, build the cliff edges, and make fire that moves and gives light, for both campfires and torches.

**Implemented for playtest** (`0.44.0`, protocol 16, tile check `5fb425de4e75`, archive 11; host and players update together):

- **Fire.** Flames, embers and smoke move. Campfires, [torches](art/alive/torch-lane.jpg) and the tavern hearth light what is round them, and the light flickers. The nearest fire throws moving shadows after dark. Eleven torches stand along Pebblewick's lanes and one hangs at Vey's door. They are lit one by one at dusk and go out at dawn.
- **Vey's cottage.** The weaver's house south of the green has a [timber frame, thatch, shutters, flower boxes, ivy and a smoking chimney](art/alive/vey-cottage.jpg). A loom stands under its lean-to and dyed cloth moves on a line. Walls, windows and lean-to are settings, so the same kit can dress other houses.
- **Cliffs.** Rock walls, coves, fallen blocks and sea stacks at the three viewpoints. The edge stops you: nobody falls. You can walk out along both northern headlands. The beaches beneath them are for looking at, not reaching. Two small dens that stood on the viewpoints are gone and one crab den moved, so the Reach has 343 creatures in 178 dens.
- **Two faults of 0.43 fixed.** Meadow plants were lit from below, so they stayed dark beside a fire. The camera stayed partly raised while walking and fighting on the highest ground; it now rises less when walking and never in a fight.

**Mac playtest route (about 10 minutes, solo).** **F3** shows your position, **T** skips an hour ahead and **Shift+T** goes back.
1. Pull this branch in GitHub Desktop and press **F5**. From the font, walk south to Vey's cottage at (1430, 3882) by day.
2. Press **T** until it is about 21. Walk round the torches, then east to Bram's fire at (1474, 3894). Walk round it and watch your shadow.
3. Set about 19. Walk north-west to the [bluff at (1030, 4313)](art/alive/viewpoint-sunset.jpg). Stop at the edge, wait a second, then try to walk off it.
4. If you have time, the [north cliff](art/alive/cliff-last-light.jpg) is at (907, 5157) and the [south bluff](art/alive/south-bluff-sunset.jpg) at (1033, 1994).

**Not tested here.** Frame rate on the M1 Air, above all at night beside a fire, where shadows roughly double what is drawn. How the edge feels to walk along. [Checks](playtesting.md#044--firelight-and-cliffs).

## 0.43 · A living Pebblewick · 22 December

**Creator direction.** Make the world feel more alive without copying any particular game: conversations that vary, possibly with AI, residents who move, and day and night. Review how the world looks beside the new characters. Keep the fixed camera unless a free one would clearly help.

**Implemented for playtest** (`0.43.0`, protocol 15, tile check `00a3fa8a6659`, archive 11; host and players update together):

- **Day and night.** A day lasts 100 minutes (50 until 22 December). The server keeps the hour. Lamps, fires and windows light at dusk. Nights stayed bright enough to play until 0.46.
- **Residents with a day.** Twenty-two of the 23 residents keep hours. In the village they walk between places; the outlying ones potter near home. They stop for travellers, gather in the evening and talk among themselves. Sella never leaves the font.
- **Conversation that varies.** More than 300 new lines depend on the hour, your health, how well they know you and recent events. Nothing repeats until a resident runs out. Directions to teachers and trials are unchanged.
- **Questions in your own words (optional AI).** Off unless the host turns it on. It can't teach, sell or give anything. [Setting it up](host-guide.md#open-questions-optional).
- **The look.** Meadow, clear path edges, moving water, leafy trees, a working sky, and views that open at cliff edges. [Look review](look-review.md).

**Mac playtest route (about 10 minutes, solo).**
1. Pull this branch in GitHub Desktop and press **F5**. Walk the green. **T** skips an hour ahead and **Shift+T** goes back.
2. Watch the village at 8, 12 and 20. Greet the same person three times.
3. At 21, visit [Bram's fire](art/alive/camp-night.jpg), then the tavern.
4. Set the hour to about 19. Walk north-west to the bluff at (1060, 4300), stop at the edge and wait a second. **F3** shows your position.

**Not tested here.** Frame rate on the M1 Air, a real AI service, and how any of it feels. [Checks](playtesting.md#043--a-living-pebblewick).

## 0.42.3 · Three floors in Pebblewick

**Creator feedback.** The previous gallery left no walkable room underneath it. Complex buildings need full floors above one another, including basements.

**First walk.** Take the northwest lane from the Font past the notice board to the [mayor’s house](art/penobay/mayor_lane.jpg). In the [hall](art/penobay/mayor_hall.jpg), walk behind the benches. Take the [west stairs](art/penobay/mayor_stairs.jpg) to the [study](art/penobay/mayor_study.jpg) and come back the same way. Take the east stairs down to the [cellar](art/penobay/mayor_cellar.jpg). Try standing in the centre of each room while a friend stays on the runner below or above you.

Built as 0.42.3 (protocol 15, map `dec3e23262db`). Archive 11 saves still work. [Building rules](workshop.md#walk-in-buildings) · [Checks and Mac playtest](playtesting.md#mayors-house)

## Painted travellers · second pass, playable since 0.58

Fourteen new [painted characters](art/painted-cast.jpg), including the first Fen, began as a solo preview. Since [0.58](#058--the-passage-to-pebblewick--23-december) they are the bodies every traveller has. They have fixed outfits. [How they work and known flaws](traveler.md#painted-travellers--everyones-body-since-058) · [Checks](playtesting.md#painted-travellers).

**Feedback, 22 December 2026.** “Works.” Jesse said they look good. Accepted as “a solid pass”. The creator then asked for a second pass on clothing, hoods and small flaws before merging.

**Second pass.** Nine capes now move with weight and eight figures have a [raised hood](art/painted-hoods.jpg) on **H**. The approved models are otherwise unchanged apart from paint repairs on four of them.

Still open: the creator's view of the cloth, frame pacing on the M1 Air, the small flaws listed with the models, and whether outfits stay fixed or become wardrobe pieces.

## 0.42.2 · The grain sheds and the Healer trial

**Creator direction.** Newcomers should learn their first 50–100 ranks close to home. A single rat should cost about a third of their Health and fall in two or three hits. A Healer must rely on two other players before receiving a moonstone.

**Playtest.** The original grain sheds build used map `eb60fdb656b2`. The Reach now has 347 creatures in 180 dens. Existing Healers keep their path. Solo players can practise on Sella, but a new pledge as a Healer requires shared play.

**First walk.** Go northeast from the font through the malt yard to the [two grain sheds](art/penobay/grain_sheds.jpg). Try one grey rat and one brown rat separately. Stop at Bram and Ena before setting out. With two friends, follow the north beach to Moonpool. Have them take separate shore stones while you stand at the spring. Cross and follow the lanterns to [Pip’s pool](art/penobay/growing_pool.jpg). Take a moonstone back to Sella. [Measurements and checks](playtesting.md#0422--the-grain-sheds-and-the-healer-trial).

## 0.42.1 · Leaving Pebblewick

**Creator feedback.** The walk from town to Moonpool took five to eight minutes without an encounter. Exploring should become markedly riskier with distance. Keep the world continuous when entering buildings.

**Implemented for playtest.** The first danger pass had 339 creatures in 176 dens, including a quick surf hound. Home locations and the mix of creatures determine risk. A newcomer and a veteran meet the same animals.

**First walk.** With invincibility off, walk northeast from the font past Orris. Walk straight up to the [tavern porch](art/penobay/tavern_porch.jpg), through the [room](art/penobay/tavern_room.jpg) and out the opposite side. Try the other direction with a companion on the street. This building alone opens in this pass. [How it works](workshop.md#walk-in-buildings).

After the first hunt try both previews at Sella before pledging. Bram lends a heavy sword hilt. Try one short fight with it and one without. Follow the north beach toward Moonpool, then try a wide detour around a pack. Check how long you have to see trouble and turn back. [Linux measurements and Mac checks](playtesting.md#0421--leaving-pebblewick).

## Stage 1 landscape review

Press **K** in solo play to explore without taking damage from creatures. The gold **Invincible** bar shows when protection is on. Press **K** again to resume normal combat. Resetting or relaunching clears the switch. Shared play has no such control.

[Western coast alongside the painting](art/penobay-west.jpg) · [Full region alongside the painting](art/penobay-comparison.jpg) · [Playtest results](playtesting.md#stage-1-landscape-review)

The gold line marks the 236 authored tiles. Dark areas beyond it show distant terrain, including the connected headwaters. The three frontier roads remain closed. A traveller saved on ground that has become water or solid scenery may reappear on nearby open ground or at the Font.

For a quick solo review, press **F9** to visit regions and **Shift+F9** to go back. Check the grain and farm lanes at play zoom, then walk the north beach fork up to the stone circle. The bluff rises to 37.4 m. Continue northeast toward the river bend or follow the coast to the stones. The mouth of Aroo’s River now meets the playable basin. WendFord crosses a separate arm of the southern wetlands. Its 40 m crossing still needs Pathfinding 1. The 30 m route to Ebbrock still needs Pathfinding 2.

| Area | Godot survey | Play camera |
| --- | --- | --- |
| North Farms | [Farm tracks](art/penobay/north_plan.jpg) | [Grain](art/penobay/north_fields.jpg) · [Redjaw](art/penobay/north_hive.jpg) |
| South Farms | [Plots](art/penobay/south_plan.jpg) | [Farmyard](art/penobay/south_farms.jpg) · [WendFord](art/penobay/wendford.jpg) |
| Aroo’s River | [Lower bend near Moonpool](art/penobay/aroo_plan.jpg) | [Bank](art/penobay/aroo_bank.jpg) |
| Moonpool | [Island](art/penobay/basin_plan.jpg) | [Beach](art/penobay/moonpool_basin.jpg) |
| Smuggler’s Rest | [Cove and Ebbrock](art/penobay/cove_plan.jpg) | [Wick’s camp](art/penobay/smugglers_rest.jpg) |

## Pebblewick village review

Compare the [painted plan](art/concepts/maps/pebblewick.jpg) with the [north-up Godot view](art/penobay/pebblewick_plan.jpg). The green has a smaller loop, the east road skirts the training fence and a separate lane leads into the yard. The healing radius, arrival point, regional destinations and save format are unchanged. The regional revision above includes this village.

From the [Font](art/penobay/pebblewick_green.jpg), walk west to [Tarn’s pier](art/penobay/pebblewick_pier.jpg). On the way back follow the ring clockwise to the [tavern](art/penobay/pebblewick_lane.jpg), take the lower fork to the [yard](art/penobay/pebblewick_yard.jpg), then head southwest to [Bram’s camp](art/penobay/pebblewick_camp.jpg). Try the circuit in both camera directions and check frame pacing by the trees on the M1 Air. [Review and checks](playtesting.md#pebblewick-village-review)

## 0.42 · The Penobay Reach (Stage 1) · 20 December

Built and verified on Linux (`0.42.0`, **protocol 12**, **archive 11**, **bake version 6**). Existing 0.41 saves (`archive < 11`) migrate automatically to Pebblewick's Font (`(1438.5, 3934.5)`) with all training, clothes, glints, and progress preserved. Client and server update together.

**Two-layer world & 192 m pipeline.**
- **Regional canvas:** 36 × 44 grid of **192 m × 192 m** tiles (`6,912 × 8,448 m`), with gross regional relief (`game/world/relief.png`, 864 × 1056) and macro ground (`game/world/macro_ground.png`, 1728 × 2112) based on the coastline, Aroo's River, Saint Jonn's River, uplands, and southern marsh of the [regional map](art/concepts/maps/penobay-reach.png). See [generated overview](art/penobay-overview.png).
- **On-demand server chunking:** The server boots from `world/baked/index.json` (16 KB) and wakes only 3 × 3 chunks around active players (evicting idle chunks after 30 s). Baked world size for all 236 Stage 1 tiles is 4.45 MB (compact RLE ground + delta-RLE heights).
- **Client streaming & LOD:** Each 192 m tile renders as a 3 × 3 grid of 64 m sub-meshes for frustum culling, and props apply runtime `visibility_range_end` (75 m plants/goods, 130 m medium, 200–260 m buildings/trees/coastal). The distant horizon mesh (`vista.gd`) uses a 48 m step (~25k vertices) for fast startup.

**Stage 1 playable areas (using the 87 CC0 workshop props).**
- **Pebblewick** (`7_20` / `6_20`, matching [pebblewick.jpg](art/concepts/maps/pebblewick.jpg)): West Pier with flush planks, rowboats, fish rack and Tarn; Village Green with Fountain/Font and Sella; *The Salt and Lantern* tavern; Unofficial Mayor's House + notice board; Healer's Moonstone Shrine gazebo (Ena); Starter Fighter's Yard corral (Kest, Orla, Hale); Adventurer Tents & campfire (Bram); fisher cottages and clear dirt roads north, east, and south.
- **North Farms & South Farms** (`7–9`, `15–25`, ~1.6–2.0 min from Pebblewick): Cultivated fields, wooden fences, barns/cottages, farm tracks, starter dens, and stubbed surface **Redjaw Hive** entrances (red clay mound at the north edge of North Farms + hidden rocky crack in South Farms).
- **North Beach → Moonpool Basin (NW, ~2.36 km, ~6.2 min):** Coastal route with landmarks every ~1.2–1.5 min leading to the two-stone tidal lagoon (`7_31`, south-to-north rising causeway and Seren).
- **South Beach → Smuggler's Rest (SW, ~2.20 km, ~5.8 min) & Ebbrock (offshore W):** Coastal route to Wick's hidden sea cove and the `LowTide` (Pathfinding 2) path out to Ommet on Ebbrock (`4_10`).
- **Blocked frontier approaches:** Temporary palisade/barricade gates close the routes onward toward **Cedarhearth** (NE), **Fort Rostock** (East), and **Tamarak** (SE). Outlying 0.40 teachers/residents (Hesk, Oda, Brunna, Grell, Iri) stand in temporary Stage 1 frontier pockets until Stage 2.

**Explicitly skipped in Stage 1:** No new creature or character models, no 18-node Class Web / new skills / crafting / underground Redjaw Hive layer, and no hand-dressing of Cedarhearth, Fort Rostock, Tamarak, or the 5-lake chain.

[Architecture](technical-architecture.md#042--the-penobay-reach-stage-1) · [Tests](playtesting.md#042--the-penobay-reach-stage-1) · [Penobay Reach Design](penobay-reach.md)

**Mac playtest route (10–15 minutes).**
1. In GitHub Desktop pull `main`, open `game/project.godot` in Godot 4.7.2 and press **F5**. Confirm fast startup and that existing saves relocate cleanly to Pebblewick's Font.
2. Press **F3** and tour **Pebblewick**: walk west down to the West Pier (check flush planks, boats, surf), back across the Village Green past *The Salt and Lantern* and the Moonstone Shrine, and east to the Fighter's Yard and Bram's tents. Note FPS on the M1 Air (target 60 FPS) and prop pop-in distances.
3. Head north into **North Farms** (find the northern red clay mound stub), then cut west to **North Beach** and follow the coastal landmarks north to **Moonpool Basin** (~6 min) — check landmark pacing, coastline readability, and the distant vista horizon.
4. Or head south through **South Farms** (find the rocky crack stub) and **South Beach** to **Smuggler's Rest** and **Ebbrock** (~6 min), and check the blocked **East Frontier Gate** toward Fort Rostock.

**Tested here (Linux, Godot 4.7.2).**
- Full rebake: `Baked 236 tiles · problems 0`.
- All 7 core gameplay suites (`route`, `combat`, `traveler`, `hunt`, `replay`, `settlement`, `care`), `workshop` (including 0.000000 m parity across the 192 m tile seam), `chunking` (lazy boot, chunk wake/eviction, geography, v10→v11 migration), `teachers`, `ways`, `lagoon`, `group`, `untraining`, `departure`, `raising`, `accounts`, `sharing`, `select` — all 0 failures.
- Multi-process & isolated storage scripts: `sh tools/life.sh`, `sh tools/shared.sh` (`Shared failures 0`), and `sh tools/online.sh` (`Online failures 0` twice) all passed.
- Seven original Stage 1 software renders at 1280 × 720 (since replaced in the village review) inspected at play zoom: 36–82 draw calls, 265k–391k primitives across Pebblewick Green, West Pier, Fighter's Yard, North Farms, Moonpool Basin, Smuggler's Rest, and the East Frontier Gate.

**Still needs Mac playtesting.** M1 Air 60 FPS frame pacing, prop LOD fade-out feel, mouse steering on the new coastal slopes, soundscape transitions across Penobay Reach, and visual polish/scale impressions in live play.

## Penobay Reach world & class direction · 20 December

Worldbuilding, concept maps and class-web direction for the redesign are recorded in [The Penobay Reach](penobay-reach.md), with the [regional map](art/concepts/maps/penobay-reach.png) and [Pebblewick village map](art/concepts/maps/pebblewick.jpg).

## Character studio · local art review

Open [the studio scene](../game/character_studio.tscn) and press **F6** to inspect the available body choices, swap clothes, zoom, pause and step through poses. [Controls and review notes](traveler.md#character-studio). F5 still starts the game.

## Dwarves · solo preview

In fresh solo play press **Shift+F7** thirteen times for the male Dwarf or fifteen times for the female Dwarf. One more press shows the equipped outfit on each. Try **C** to exchange the [Dwarf cloaks](traveler.md#dwarf-cloaks). Check the beard under the hood, the long hem on turns, both grips and M1 Air frame pacing. These previews leave the saved and shared body choices unchanged.

## Elves · solo preview

From a fresh solo game press **Shift+F7** nine times for the male Elf or eleven times for the female Elf. One more press shows each with equipped gear. **C** swaps [cloak styles](traveler.md#elf-cloaks). Check the sword and moonstone through turns, the hem at a sprint and frame pacing on the M1 Air. The previews last for this session only.

## Zo and Thoom · solo preview

From a fresh solo game press **Shift+F7** five times for male Zo, seven for male Thoom, seventeen for female Zo (Cairn) or nineteen for female Thoom (Ripple). The following press shows the equipped gear on each. See [the rig and wardrobe notes](traveler.md#zo-and-thoom). Check both hood openings, mantle fit, the sword and moonstone in motion, and frame pacing on the M1 Air. These are session-only visual previews.

## Human character direction · 18 December

The creator selected [Fern Traveller as the standard for future character work](traveler.md#human-character-standard). In solo play, press **Shift+F7** once for Fern and three times for Tide, the rigged female human. The next press after each concept outfit shows equipped gear. With the mantle slot empty, press **H** in either concept outfit to try the fitted hood. Press **I** to inspect the satchel mirror. The [playtest notes](traveler.md#fern-traveller--solo-human-playtest) cover the hood, grips and equipped gear. The default body, shared body list and save format are unchanged.

Linux checks passed for the seven gameplay suites, life and shared play. Blender checked 89 sampled grip poses. The creator’s Mac review still needs to cover frame pacing and clothing clearance in motion.

## 0.41 · Verticality (an exploration) · on `main`, ready for your Mac review

Built and tested on Linux; merged to `main` at your request on 17 December, together with the prop, sound, icon and surface libraries already there. Version 0.41.0, **protocol 11**, same traveller archive 10: the server and every player update together, because the ground and the walking rules changed. Saves are untouched. **Everything here is prototype tuning to try the idea**, with the questions it raises for you in [decisions](decisions.md#041--verticality).

**The world is no longer flat.** One new picture, [`game/world/relief.png`](art/relief.jpg), gives the whole region hills and valleys, from the sea at 0 m to the Lookout at 42 m. The town climbs from the quay (the square about 3 m, the East Gate 7 m), the farms roll at 8–12 m, the Highsward is a plateau at about 22 m, Gloamholt climbs to the east, and the land rises toward the cliffs that close the region. Your layouts are untouched: every tile, prop, den and resident is where it was, only higher or lower.

**Water lies low.** The sea is 0. Each pond lies level in the lowest ground around it. The Wend runs gently downhill, from about 12 m in the north to 6.5 m where it leaves the region, in a valley 10–15 m deep beside the Highsward and Gloamholt; the Reedsward is its flood plain. Ground within 12 m of any water is level with it, so every shore, bridge, pier, ford and the lagoon kept its shape, and the land climbs away from there.

**Slopes change your pace.** Uphill is slower, downhill slightly faster, on the server, in your own client's prediction and for creatures alike. A 10% slope costs about a fifth of your speed, 20% about a third, and nothing ever drops below 30%; downhill gains at most 12%. Gentle ground (under 3%) is treated as flat, so the town and the roads feel as before. Stairs never drop below 60%.

**The Lookout.** A new hill on the Highsward (800 east, 800 north), 18 m above the plateau, with a trail winding up its south and east sides, and on top a 12 m tower with a stair wrapping round it: three flights with railings and landings, a new workshop prop (`props/grey/stair.tscn`) you can place and resize like any other.

**The view from high ground.** The camera keeps its fixed direction and its 34° tilt at ordinary heights. When you stand well above the land around you (more than about 3 m, fully at 22 m) it eases lower and looks out instead of down, until the horizon and sky come into the frame: the distance is drawn coarsely with haze, the sea and far hills beyond the region close the view. Walk down and it eases back. On top of the hill you get about half of the effect; on top of the tower all of it.

![The stair, the tower head looking south-west and north, and Tollboard Bridge in its valley](art/verticality.jpg)

**What I found, honestly.**
- From the ordinary camera, **slopes are nearly invisible**: looking down at 34° on plain green ground, a 20% hillside looks flat. You feel it (the pace changes) before you see it. This is the main thing to judge on the Mac. Things that would help, none built: contour-following detail (terraces, path edges, rock bands), slope-tinted ground, or a slightly lower everyday camera.
- **The tower hides you** on its far sides: the camera is fixed, so on the north and west flights the hero is behind the stonework. The south and east flights and the top are in view. A see-through cut-away or keeping stairs on the two visible faces are the usual answers.
- The far view is cheap to draw but **untested on the M1 Air**. When lifted, tiles out to about 220 m are kept (instead of 70 m), which is the likely cost.
- Distant houses and trees appear at about 220 m rather than being visible from the start; beyond that the land is paint only.

[Decisions and questions](decisions.md#041--verticality) · [Architecture](technical-architecture.md#041--relief-stairs-pace-and-the-vista) · [Workshop: painting hills, placing stairs](workshop.md#paint-the-ground) · [Tests](playtesting.md#041--verticality)

**Mac route (about 10 minutes).**
1. In GitHub Desktop pull `main`, open `game/project.godot` in Godot 4.7.2 and press F5 (the first start re-reads the tiles; allow a few seconds).
2. Press F3. Two new lines: **Height** and **Above the land around**. Walk from the font east through the town to the East Gate and watch the height climb from about 3 m to 7 m. Does the town feel any different? It should barely.
3. Follow the East Road east. About 110 m before Tollboard Bridge (at 810 east) a new earth path leaves the road northward. Take it: it climbs the edge of the Highsward (your pace drops), crosses the plateau and winds up the Lookout. Try cutting straight up the hillside instead of the trail, then run straight down.
4. On the summit, find the stair at the tower's north-east corner and climb it: south down the east side, west along the south side, north up the west side (hidden there), onto the top. Watch the camera on the way up.
5. On top, walk around and steer with the mouse. Is the horizon where you want it? Is the hero too small or too low in the frame? Does steering still feel right?
6. Come down and walk to Tollboard Bridge, then along the river: does the valley read?
7. Tell me: (a) is the height feel right, too much or too little; (b) the pace numbers; (c) whether slopes need to be visible from the ordinary camera, and which fix appeals; (d) the tower's hidden sides; (e) frame rate on the Air at the tower top (F3).

**Tested here.** Linux, Godot 4.7.2. Before any change: all 33 headless suites, `tools/life.sh`, `tools/online.sh` and `tools/shared.sh` passed. After: the same 33 plus a new `relief` suite (34), `tools/life.sh`, `tools/online.sh`, `tools/shared.sh` and the headless editor all pass. Four existing suites needed changes because they assumed flat ground or fixed traces; each is listed with its reason in [playtesting](playtesting.md#041--verticality), including new replay digests. Eleven software renders at 1280 × 720, which I looked at.

**Not verified here.** No Mac, Apple GPU, mouse or Windows run: the camera's feel, steering while lifted, the pace numbers and the frame rate are untested by a person. No packaged downloads were built and no internet play. Creature fights on slopes were only checked for pace, not balance.

## 0.40.1 with free assets · branch `claude/assets-on-main`

**What arrived.** The four free libraries you approved, re-fitted to the west region. Nothing about play, saves or the protocol changes: still version 0.40.1, protocol 10, archive 10, and no tile was touched. Third-party assets are CC0 or CC BY only, because the repository is public ([decision](decisions.md#third-party-assets-cc0-or-cc-by-only)).

- **36 Poly Haven props you can drag into a tile** like the workshop's own: more `rocks` (mossy rocks, rock faces, coast and shore rocks), new `wood`, `plants` and `goods` folders in `game/props`. They block by their footprints; ferns, grass, flowers and branches are Walk Through. `props/_shelf.tscn` (F6) shows every prop side by side. [Props](props.md)
- **Sound** that follows the west: the walled wind in Tallowquay, surf on the shores and in the harbour (a murmur at the lagoon), footfalls by painted ground (cobbles, decks, soft ground), a voice for each creature kind, and the care, raise, lesson and interface cues, online too. **F8** mutes, **F1/F2** change volume (F9/F10 stay the jump and helper). Nobody has heard it yet. [Sound](sound.md)
- **Icons and surface textures**, new files only, not used yet. [Icons and textures](icons-and-textures.md)
- **Credits** ship in every export. [Assets](assets.md)

![The new props beside the workshop's own on the Highsward at zoom 18](art/props/west-zoom18.jpg)

**Mac route (10 minutes).**
1. Pull and press F5. The first import takes a minute or two (new models, textures and sounds). Afterwards GitHub Desktop should show no changed files; if it does, tell me which.
2. **Listen** by the font, then walk east into the Kilnside malt yard (a hammer, squeaking rats, stone underfoot), then west to the Netting quay and out on the pier (surf over the town, wooden steps). F8, F1, F2. The longer [listening route](sound.md#mac-listening-route) covers the shore, the lagoon, the fields, the bridge and Gloamholt.
3. **Place props:** open a quiet tile such as `world/tiles/11_13.tscn` (the Highsward), drag in `props/rocks/mossy_rock_c.tscn`, `props/goods/barrel_a.tscn` and `props/plants/fern_a.tscn`, press F5 (with `--at=highsward`, or F9) and walk into them: the rock and barrel stop you, the fern does not. Undo it in GitHub Desktop (discard the tile and its bake).
4. **Browse:** open `props/_shelf.tscn` and press F6. Which pieces would you use first, which never?

**Tested here.** Linux, Godot 4.7.2, on main (155125d) before and on this branch after: all 33 headless suites, `tools/life.sh`, `tools/shared.sh` and `tools/online.sh` passed, with the seeded replay and hunt timings identical; the workshop bake changed no tile. `audio/trace.gd` (98 checks) walks the west region with the sound forced on; `tools/props_check.py` checks every prop. A throwaway tile (not committed) of new and old props, baked and walked into from four sides: blocking props held the traveller at their circles, walk-through plants were crossed. The dedicated server loads, plays no sound and holds the same memory as main (254 MB). An exported Linux client pack holds `CREDITS.md`, the sounds and the new prop scenes and models. [Details](playtesting.md#0401-with-free-assets)

**Not verified here.** Nothing seen or heard on the Mac; no hands-on editor session (dragging, rings and F5 were exercised through files and scripts); no online play with the sound (raise and lesson cues online were emulated); frame rate with many scanned props on the M1 Air.

## 0.40.1 · The ways can be walked · branch `claude/confident-johnson-1tnunw`

**What was wrong.** In your solo test the open causeway stopped you about 10 m out from the beach. Every concealed way had the same fault, in solo play, on a real server and in client prediction: since 0.39 the straight edges of the shore are smooth walls you slide along, and the code for walking inside a way still pushed you off those walls, so you stopped a few metres out (the reed gap and the low-tide path too). The tests missed it because they built their worlds from a bare movement model without those walls, so their travellers crossed.

**What changed.** Inside a way, ground edges (water, cliff, shore) never stop you; props, residents and walls still do, and creatures still never pass. Stepping a little off the side of a way now slides along it, like a wall, instead of stopping dead. A closed causeway still only lets you walk back toward the shore. Movement everywhere else is unchanged (the replay traces match). Version 0.40.1, **protocol 10**, same archive 10: the server and every player update together.

**Also decided.** The ledger keeps words instead of lesson counts (your answer to the first 0.40 question, recorded in [decisions](decisions.md#040--teachers-and-a-shared-discovery)).

**Mac route (3 minutes).**
1. Pull the branch in GitHub Desktop and press F5. Press F9 until the place reads "on the north shore": the west lagoon (tile 2_15) is about 35 m north.
2. Stand on one flat stone and press **F10** to leave the helper there. Run round to the other stone and wait for the water to draw back.
3. Walk to the beach end of the causeway and straight out to Seren on the islet, then back. Try steering a little off the line on the way: you should slide along the edge, not stop.
4. If your solo traveller has Pathfinding, cross the Wend reed gap about 90 m north of Tollboard Bridge (tile 14_10) and back.

**Tested here.** Linux, Godot 4.7.2, before and after: all 33 headless suites, `tools/life.sh`, `tools/online.sh` and `tools/shared.sh` passed; the replay traces are unchanged. New step-by-step walks in ways and lagoon cross the reed gap, the low-tide path and the causeway both ways (solo with the helper, and server travellers with a predicting client), and they fail on 0.40.0, reproducing your stop at 973.6 m ([details](playtesting.md#0401--the-ways-can-be-walked)).

**Not verified here.** No Mac, mouse or Windows run; the walks are scripted headless steering, solo and on an in-process server with a predicting client. No real network play for this fix (`tools/online.sh` and `tools/shared.sh` passed, but neither crosses a way).

## 0.40 · Teachers and a Shared Discovery · branch `claude/confident-johnson-1tnunw`, ready for your Mac review

Built and tested on Linux; not yet on `main`. Version 0.40.0, **protocol 9, traveller archive 10**: the server and every player update together. Back up `world-data` before updating a server; old saves open unchanged. Everything new is prototype tuning, listed with the questions it raises for you in [decisions](decisions.md#040--teachers-and-a-shared-discovery).

**Thirteen teachers and an unteacher.** Eight new teachers join Bram, Kest, Orla, Ena and Tovin. Two are in town; the others are off the paths, and four of them teach only someone who meets a condition they never state (they say something in character instead). Ten new skills, each with a real effect: a Healer's touch that carries, quick hands for the badly hurt, healing that spills to those beside, raising from deeper falls, deeper Spirit; for Fighters, drawing creatures to you and hitting harder when nearly done for; for everyone, finding concealed ways, knowing hounds, and walking the shallows. Several teachers improve the same thing in different proportions, so the best path is not obvious. New residents reuse existing bodies in their own colours.

**Words instead of numbers.** Ask any teacher "How am I doing?" and they answer in their own words, in steps of uneven size. The ledger now shows *Fresh materials, Begun, Well along, Last lesson* or *Spent* for the set in use instead of lesson counts. **This changes your 0.36.3 revision** (completed and remaining lessons shown): please look at it. Your client is no longer sent your exact experience, practice, debt or ranks at all, only what the screen shows. The ledger has 5 slots (was 3).

**Concealed ways.** Pathfinding lets a traveller cross where others can't: a gap in the reeds of the Wend, and a low-tide path to an islet. Others just see them walk across the water. Creatures never follow.

**Falls have depth.** How hard you fell (the blow, and how long you have lain) against how deep a Healer can reach. A Healer who can't reach is told so in words; the fallen see whether help nearby could still raise them, so they can wait or go home. Healers pressing together reach deeper than one. Raised still means nothing lost. In a scripted test at the forest edge, two Fighters with a Healer who has trained raising came home whole against the Holt hounds in about 27 of 40 tries, against 13–16 without a Healer ([table](economy.md#040--teachers-raising-and-untraining)).

**Untraining.** One hidden unteacher unpicks every lesson for a price; the experience comes back to spend again, less a share lost for good (30% the first time, more each time after). Two steps, worded so the loss is clear.

**The lagoon.** A shared discovery on the west lagoon that one person can never open. Two stones, a spring and a causeway to an islet with a teacher on it. Nothing explains it; two residents say something oblique.

![The lagoon at rest, one stone, both stirring, open, set, and the islet](art/lagoon-states.jpg)

**Also.** Every login leaked about 90 objects (0.4 MB) on the server since 0.39: creatures held each other in a ring and were never freed. Fixed; 200 logins now grow memory by nothing, and the "objects leaked at exit" warning is gone.

[Teachers, places and numbers (spoilers)](teachers.md) · [Decisions](decisions.md#040--teachers-and-a-shared-discovery) · [Economy](economy.md#040--teachers-raising-and-untraining) · [Data files](data-files.md#teachers-skills-and-remarks) · [Architecture](technical-architecture.md#040--teachers-ways-falls-and-the-lagoon) · [Tests](playtesting.md#040--teachers-and-a-shared-discovery)

**Mac route (about 20 minutes). Spoilers: this route tells you where things are. If you'd rather find them, skip to step 10 and come back.** North is up on the [overview](art/west-overview.png); the font is in Brassring. F9 jumps between named places and Shift+F9 back (solo only).
1. In GitHub Desktop switch to `claude/confident-johnson-1tnunw`, open `game/project.godot` in Godot 4.7.2 and press F5.
2. **Words.** Ask Bram "How am I doing?". Open the ledger (L): the set in use should show a word, not a count. Are the words enough to plan by?
3. **Town teachers.** Ask Sella "Who else teaches?". If your solo traveller is a Healer, find Maud in Bellward (north of the square) and learn Reach; if a Fighter, find Hale in Threadmarket (south) and learn Challenge. Read the one-line descriptions: too little, or right?
4. **The cove.** Ask Tarn the sailmaker "Anywhere worth seeing?". The cove is far down the south shore (tile 2_2), reached by one way in. Find Wick and learn Pathfinding if you have saved experience.
5. **A concealed way.** With Pathfinding 1, follow the Wend about 90 m upstream (north) of Tollboard Bridge (tile 14_10) and walk straight across: you should cross where the bank stops everyone else. Without the skill the same spot stops you.
6. **A hidden teacher who won't teach yet.** Kest mentions a man in a hollow on the Reedsward (Varn, tile 10_5). Visit him: a Fighter without much training gets something gruff instead of lessons (anyone else is told he teaches Fighters). Then the stone ring on the Highsward (Oda, tile 12_14): she won't teach anyone alone.
7. **The lagoon** (tile 2_15, the west lagoon on the north shore). Ask Ula the salt dyer (on the shore south-west of town, tile 2_7) about "The west lagoon" first. Walk round it: find the two flat stones and the spring. Stand on one stone and watch. Then press **F10** to leave a development helper standing on that stone (solo only), run to the other stone, and watch the water draw back. Walk the causeway to Seren. Step off the stone: the water returns a few seconds later, and you can still walk back to shore. As a Healer, try your moonstone on the spring while it is open. F10 beside the helper sends them away. Take the helper to Oda's ring too: she counts them as company.
8. **Untraining (only on a traveller you don't mind changing).** With Pathfinding 2, the low-tide path runs from the Netting shore out to the islet with the tower stub (tile 1_9). Ommet asks twice. Saying yes really unpicks your solo traveller.
9. **Online,** after backing up `world-data`: update the server and two clients together. Fall to the Holt hounds with a Healer friend nearby and read your fallen panel; let the Healer try to raise you, then wait a minute and let them try again. Open the lagoon together, one on each stone.
10. Tell me which teachers you found without the route, whether the refusals hinted enough, whether words instead of counts feel right, how the lagoon felt to work out, and the questions at the end of [decisions](decisions.md#040--teachers-and-a-shared-discovery).

**Tested here.** All 33 headless suites (the 25 from 0.39 plus eight new: leaks, wire, teachers, ways, raising, untraining, group and lagoon), `tools/life.sh`, `tools/online.sh` twice and `tools/shared.sh` passed on Linux after each part and on the final tree, plus an exported Linux server pack driven by `tools/online.sh` twice, and the headless editor opening without errors. The seeded replays still match 0.39's digests. Software renders at zoom 18 of the lagoon in six states and three hidden teachers' places, which I looked at. Measurements: memory no longer grows with logins; the server tick with four travellers and the idle server are within a few per cent of 0.39 (the lagoon costs about 20 µs a tick); the exported server holds 243–246 MB with nobody in. Several test expectations changed on purpose (archive version, ledger slots, how a test reads experience now that clients aren't told it): every one is listed with its reason in [playtesting](playtesting.md#040--teachers-and-a-shared-discovery).

**Not verified here.** No Mac, Apple GPU or Windows run, so frame rate on the M1 Air at the lagoon is untested. No hands-on editor session: the new way and site markers on tiles were placed by editing the scene files, then baked and checked headless. No packaged downloads built with export templates and no internet play. Nobody has played any of it with a mouse: the teachers' words, the refusals, how readable the lagoon's steps are, whether the causeway and the reed gap can be found, and how raising feels were checked by scripted tests and renders only. The forest-edge numbers come from simple bots, not people. The development helper was tested headless only.

## 0.39 · Things That Live There · on the same branch, superseded by 0.40

Built and tested on Linux; not yet on `main`. Version 0.39.0, protocol 8, traveller archive 9 (unchanged): the server and every player update together. Back up `world-data` before updating a server. Everything new is prototype tuning, listed in [decisions](decisions.md#039--things-that-live-there).

**Creatures.** Eight kinds in 20 variants now live in the west, 91 creatures in 44 dens, getting more dangerous the further you go from the font. Each kind has a habit: **skittish** (rats and hares run from you; a cornered barn rat or old jack hare bites back), **ambusher** (crabs lie half sunk and still on the shore and rush out when you're close), **pack** (strike one stoat or hound and its den-mates come), **territorial** (bristlebacks, as before), **roamer** (striders walk long rounds across the Highsward and chase a long way, then walk back), **sentinel** (mossbacks guard the river crossings, turn to watch you from afar and hit very hard). Variants differ by colour and size, and each by one thing you can notice: it runs sooner, notices you from further, calls its mates from further or chases further. No numbers, levels or health bars. The rat and bristleback keep their models; the six new kinds are plain placeholder shapes. Each new kind drops a raw thing (hare pelt, shell, stoat fur, quill, hound hide, scute) that Nib buys for a little. The [bestiary](bestiary.md) lists everything, **with spoilers**: read it after you've walked the route if you want to discover them first.

![Every creature and variant at play zoom](art/creatures-sheet.jpg)

**What a kill teaches.** The fixed limit per creature is gone. A kill now teaches in full while the creature is at least your match, less as you outgrow it, and nothing once you are well past it. "Your match" is a hidden combat standing worked out from your ranks: attack skills count fully, defence partly, healing little, so a Healer outgrows rats more slowly than a fighter. The log says **"You defeat the granary rat."** while it teaches, **"…It had little left to teach you."** when it barely does, and **"You slaughter the granary rat."** when it teaches nothing. Sharing with companions follows the same rule for each of them, so a strong friend can't carry a newcomer through the forest. A fresh traveller's first three ranks take about as many kills as in 0.38 ([table](economy.md#039--what-a-kill-teaches)). The strongest creature, the elder mossback, is the practical ceiling until more land exists.

**Also.** Walls, houses, fences and piers slide when you walk into them at an angle, as the old walls did (in 0.38c you stopped almost head-on). A prop or tile script that is broken now stops F5 with its name instead of baking wrong data. Nib lists only goods you carry, two kinds at a time. Creatures far from everyone sleep, so 91 creatures cost the server less than 17 did.

[Bestiary (spoilers)](bestiary.md) · [Decisions](decisions.md#039--things-that-live-there) · [Economy](economy.md#039--what-a-kill-teaches) · [Data files](data-files.md#creatures) · [Architecture](technical-architecture.md#039--creatures-as-data) · [Tests](playtesting.md#039--things-that-live-there)

**Mac route (about 15 minutes).** North is up on the [overview](art/west-overview.png); the font is in Brassring.
1. In GitHub Desktop switch to `claude/confident-johnson-1tnunw`, open `game/project.godot` in Godot 4.7.2 and press F5.
2. **Rats and the slaughter line.** Walk about 100 m east along the East Road into Kilnside: the malt yard just south of the road has four granary rats. Kill one and read the log. If your solo traveller already has a few ranks it will say "You slaughter the granary rat."; a fresh traveller sees the words change from "defeat" to "little left to teach" to "slaughter" over about fifteen rats.
3. **The farms (250–400 m).** Keep east into Lowfold, either side of the road: hares bolt from you; the larger rusty **barn rats** run and bite when cornered. North in Ryebarrow, look for a big dark **old jack hare** among the hares by the granary. South-east of Lowfold, the farm-edge bristleback is the first thing that chases.
4. **The shore.** West of Ryebarrow, on the north shore beyond the town, walk slowly along the sand: **shingle crabs** lie still and half sunk until you're about two metres away. A red one is a cove crab and hits much harder.
5. **The near field (420–560 m).** South of the East Road in the Reedsward hollow, strike one **reed stoat** and watch the others come. North of the road at about 500 m, the road stoats sometimes include a **dusk stoat** (dark grey). North on the Highsward, **grey striders** walk long rounds: let one chase you and see how far it follows, then watch it walk back.
6. **Variants.** Compare a plain bristleback with a **pale** one (paler, a little bigger, notices you sooner: far Reedsward and the north Highsward) and, if you dare, the **black** one in the south of the forest.
7. **The river.** Cross Tollboard Bridge. A **mossback** sits just off the road on the far side: it turns its head to follow you from about ten metres. Don't fight it alone. There is one at every crossing.
8. **Where a lone traveller should not go:** Gloamholt beyond the river (hounds that come three at a time; a new traveller falls in seconds), the track south from the Reedsward to Shingle Ford (it passes right beside a stoat den), and the mossbacks. The elder mossback in the far east of the forest is beyond anyone today.
9. **Online,** after backing up `world-data`: update the server and two clients together. Hunt together: whoever lands the last blow reads the kill line, judged by their own training. A veteran who shares with a new traveller and slaughters rats passes the newcomer nothing; the newcomer's own rats still teach them in full.
10. Tell me which creatures you could tell apart at play zoom, which habits you noticed without being told, where it felt too safe or too sharp, and whether "slaughter" is the right word.

**Tested here.** All 26 headless suites (the 22 from 0.38c plus walls, creatures and pace, and the replay with new digests), `tools/life.sh`, `tools/online.sh` twice and `tools/shared.sh` passed on Linux, plus an exported Linux server pack driven by `tools/online.sh`, the headless editor opening without errors, and software renders of every creature at zoom 18 and 22 and three places in the world. Measurements: a solo step is cheaper than in 0.38c everywhere measured; an idle server tick fell from about 200 to 61 µs; a scripted fresh traveller earned three ranks in about 17 minutes (0.38c's bot needed 46, mostly walking). Details and every changed test expectation: [playtesting](playtesting.md#039--things-that-live-there).

**Not verified here.** No Mac, Apple GPU or Windows run, so frame rate on the M1 Air with creatures on screen is untested (the busiest creature view drew 116 draw calls, the busiest place 69). No hands-on editor session (the new Variant field on den markers was only exercised through files). No packaged downloads built with export templates and no internet play. Habits, chases and fights were checked by scripted tests and renders, not played with a mouse: whether each habit is recognisable, whether variants read at play zoom and how sharp the forest feels need your eyes. Whether a small group with a Healer can manage the forest has not been played or simulated. Creatures don't follow the time of day yet, and there is no swarm.

## 0.38c · The west in grey · on the same branch, superseded by 0.39

The third checkpoint of The New West. Built and tested on Linux; not yet on `main`. Version 0.38.2, protocol 7, traveller archive 9: the server and every player update together. Back up `world-data` before updating a server.

**One grey world, built from tiles.** Kettlewick, the coast road, Gullcross, the east farms and fields and the test valley are gone. The world is now a single region of 19 × 19 workshop tiles (about 1.2 km square), the same for solo and online play. On the west coast is the town of **Tallowquay**: the square **Brassring** with the font, Sella and most teachers; **the Netting** (harbour, quay, pier) west; **Bellward** (temple yard, bell tower, a grid of lanes) north; **Threadmarket** (market place, drill yard) south; **Kilnside** (malt yard with rats, the town wall, the East Gate) east. Farms on three sides: hedged strips of **Ryebarrow** (granary rats) north, the paddocks of **Lowfold** east, the walled fields of **Sorrelmead** south. Beyond them the east field: the dry, open **Highsward** north of the East Road and the wet **Reedsward** south of it, where most bristlebacks live. Then the river **Wend** with three crossings (**Tollboard Bridge** on the road, **Shingle Ford** in the south, the half-hidden **Heron Steps** in the north) and **Gloamholt** forest with Iri's clearing. A handful of small unnamed things wait off the paths, and the north-shore lagoon (tile 2_15) is kept empty for the first shared encounter. Everything is grey box: painted ground, gentle height, plain blocks. Every name is one line in `game/data/names.json`. [Overview](art/west-overview.png) · [Guide](workshop.md) · [Decisions](decisions.md#038c--the-west-in-grey) · [Architecture](technical-architecture.md#038c--the-west-region) · [Tests](playtesting.md#038c--the-west-in-grey)

![Brassring, the square of Tallowquay, with the font](art/west-town-centre.jpg)

**Old travellers.** Anyone saved before 0.38.2 was standing on the old map: they wake at the new font with everything they carried, learned and owed.

**Mac route (10–15 minutes).**
1. In GitHub Desktop switch to `claude/confident-johnson-1tnunw` (or pull `main` once it is merged). Open `game/project.godot` in Godot 4.7.2; the first import takes a minute or two. Press F5. Your solo traveller wakes at the font.
2. Walk west down to the harbour and out along the pier (about 170 m). Look back: can you see where the square is?
3. Walk north through Bellward and out to the Ryebarrow farms, then east along the farm tracks to the East Road. Note roughly how long it took.
4. Follow the East Road east past Wenna across the field to **Tollboard Bridge** and cross it. Time the run from the font to the trees (about two minutes at full speed). Is that the right distance?
5. Go south along the river to **Shingle Ford** and cross back; then north to find **Heron Steps** without the map. Try not to look at the [overview](art/west-overview.png) first.
6. Wander off the paths. Did you find anything nobody told you about?
7. F9 jumps between named regions (solo only), Shift+F9 back, if you get lost.
8. Edit: open `docs/art/west-overview.png`, find the tile of the square (`4_9`), open `game/world/tiles/4_9.tscn` in Godot, drag one house a few metres, press F5 and walk into it. Undo it.
9. Online: update the server (after a backup) and one client together. Log in with an old traveller: they should appear at the font with their satchel and ledger intact. Walk to the bridge with a friend.
10. Tell me which places felt right and which felt empty, too far or too close, and what you would rename.

**Tested here.** All 22 headless suites (the 21 from 0.38b plus the new west suite), `tools/life.sh`, `tools/online.sh` twice and `tools/shared.sh` passed on Linux, plus an exported Linux server pack driven by `tools/online.sh`, the headless editor opening sample tiles and props without errors, and software renders at play zoom of the square, the dock, a farm, both field halves, all three crossings and the forest edge. Details and every changed test expectation are in [playtesting](playtesting.md#038c--the-west-in-grey).

**Not verified here.** No Mac, Apple GPU or Windows run, so frame rate on the M1 Air is untested (the busiest view draws 171k primitives, a fifth of the old town's 840k). No hands-on editor session: dragging, the Inspector and editor saves were not exercised, only opening tiles headless. No packaged downloads built with export templates and no internet play. Distances, navigation and how the quarters read were judged from renders and calculations, not by walking them with a mouse. Walls and houses block with rows of circles: walking into one almost head-on stops you rather than sliding, which may feel different from the old rectangle walls.

## 0.38b · World workshop · on the same branch, superseded by 0.38c

*The test valley (tiles 8_8 to 9_9) in the route below was replaced by the west region in 0.38c; use the 0.38c route above. The workshop itself works the same way.*

The second checkpoint of The New West. Built and tested on Linux; not yet on `main`. Version 0.38.1, protocol 6: the server and every player update together. Traveller archive 8 is unchanged.

**Build part of the world in Godot without code.** A tile is an ordinary 64 m scene in `game/world/tiles`. Drag rocks, trees, walls and the arch in from `game/props`: each blocks walking by itself, from the shape of its base. Paint the ground (grass, earth, cobbles, sand, water, cliff) and gentle height as two small pictures in any paint app. Drop markers for a den, a resident, a named region and the arrival point and choose from the Inspector. Press F5: changed tiles are baked into plain data and the game starts. **F9** jumps to the arrival point and back (solo only). The example is a 2 × 2 block at 512 m east and north, well away from Kettlewick: a test valley with a ruin, rats, a bristleback across a pond, Wenna the hollow warden and a cobbled path, and three simpler neighbours. The server reads only the baked data, and a player whose tiles differ from the server's is refused with a plain message. [Guide](workshop.md) · [Decisions](decisions.md#038b--world-workshop) · [Architecture](technical-architecture.md#038b--the-world-workshop) · [Tests](playtesting.md#038b--world-workshop)

![The test valley](art/workshop-ruin.jpg)

**Mac route (about 10 minutes).**
1. In GitHub Desktop switch to `claude/confident-johnson-1tnunw`. Open `game/project.godot` in Godot 4.7.2. The first import takes a minute.
2. In the FileSystem dock open `world/tiles/8_8.tscn`. Switch to the Top view (number pad 7, or the Perspective menu › Top View). North is up.
3. Click `Rock1` beside the pond and drag it a few metres. Drag `props/trees/pine.tscn` into the view near the arrival post (green). Drag `world/markers/den.tscn` onto open grass, set Creature to `rat` and Count to 3 in the Inspector, and rename it `MyDen` in the Scene dock.
4. Open `world/tiles/8_8_ground.png` in Pinta or GIMP. With the grey from `world/ground-colours.png` paint a path four pixels wide somewhere. Save.
5. Press F5, then F9. Walk into the rock and the pine: both should stop you. Walk to MyDen: three rats should be there. Walk your new path. Press F9 to return.
6. Add a tile: in FileSystem duplicate `9_9.tscn` as `10_8.tscn`, open it, delete its props, press F5 and walk east from 9_8 into it.
7. Break something on purpose: paint the ground under MyDen blue (water), save and press F5. Read the page, then undo it.
8. Commit the tile, the pictures and `world/baked` together. Tell me what was slow or confusing and how long each step took.

**Not verified here.** No hands-on editor session: I cannot click or drag in the Godot editor, so dragging props, gizmos, the Inspector dropdowns, Page Down snapping, the picture refresh in the view and saving from the editor were not exercised. Every tile, prop and marker scene opened in the editor headless with no errors; the bake, the F5 start, the error page text and play were run headless and in a Linux software render. No Mac, Apple GPU or native Windows run; no packaged downloads built with export templates; no internet play. Online players cannot reach the tiles yet (F9 is solo only); 0.38c connects them. Performance on the M1 Air and the look of the tiles at play zoom need your eyes.

## 0.38a · Stakes and plain-text content · on the same branch, ready for your Mac review

The first checkpoint of The New West. Built and tested on Linux; not yet on `main`. Version 0.38.0, protocol 5, traveller archive 8: the server and every player update together, and older travellers migrate on load.

**Words and numbers in plain text.** Residents' titles, greetings and topics, the teachers and their lessons, what each rank gives, items, shops and prices, the two creatures and their dens, and every place, people and creature name now live in [game/data](../game/data). Change one, save and press F5. A mistake stops the world and names the file and the entry, for example `data/items.json, shop "quay" sells "rusty", but there is no item with that id. Did you mean "rust"?` [How to edit them](data-files.md). The map, scripted replies and profession curves are still code.

**Departing has a price.** A Healer's raise is free. Pressing E to return to the font adds a hidden debt: what you earn next pays it before anything reaches a lesson or saved practice. Finished lessons are never lost, and paying it doesn't use up what a creature can teach. One departure costs half of the next lesson in the skill you're training, capped at one lesson; a traveller with nothing trained owes about one rat. You see "The font asks a price of your lessons." and later "The font’s price is paid.", never a number. All values are prototype tuning in [teachers.json](../game/data/teachers.json); 0 turns it off. [Tuning](economy.md#038a--departure) · [Decisions](decisions.md#038a--stakes-and-plain-text-content) · [Tests](playtesting.md#038a--stakes-and-plain-text-content)

**Mac route.**
1. In GitHub Desktop, switch to `claude/confident-johnson-1tnunw` and press F5.
2. Open `game/data/residents.json` in TextEdit (Format › Make Plain Text) or any code editor. Change Orris's `hello` line (`"host"`), save, press F5 and speak to him at the Copper Kettle.
3. Break a file on purpose: delete a comma, or change `"rust"` under `shops` to `"rusty"` in items.json. Press F5 and read the page. Undo it and press F5 again.
4. Collect Fitness from Bram and train it. Let a bristleback drop you and press E. Look for "The font asks a price of your lessons." Hunt rats. After two or three, "The font’s price is paid." appears and lessons count again. Completed lessons in the ledger never drop.
5. Online, with two clients on the 0.38.0 server: let one fall and have a Healer raise them. No price line should appear and their lessons should continue at once. Back up `world-data` before updating the server.
6. Tell me whether the price feels like a reason to wait for a Healer, or just a nuisance.

**Not verified here.** No Mac, Apple GPU or native Windows run. No editor F5 run: the check, the error page and the log lines were tested headless and in a Linux software render. No packaged downloads built with export templates and no internet play. The departure amounts have not been felt in play.

## Review and new roadmap · 17 December · for your decision

The creator paused character and creature model work and asked for a project review and a roadmap update. [Review](review-0.37.md) · [Roadmap](roadmap.md). The creator chose an original world inspired by Clan Lord, with a frog people in place of the Thoom, and retired the 12k triangle budget after a stable 60 FPS on the M1 Air. The agreed order is The New West (0.38: stakes and plain-text content, the world workshop, then a grey walkable west), Things That Live There (0.39), Teachers and a Shared Discovery (0.40), Makers (0.41) and the private alpha (0.42). Remaining [decisions](review-0.37.md#decisions-for-you): departure cost, the first region, retiring Kettlewick, placeholder creatures, sound and the reference maps. Documentation only. Nothing was run and no gameplay changed.

## 0.36.3 · Training Ledger · on main, ready for your Mac review

Built by Codex as two local commits (`99b3ff3`, `38956c7` on `work`), recovered from GitHub and merged onto 0.36.2 with the male elf. Renumbered from Codex's 0.37 / 0.37.1 to 0.36.3, because 0.37 already names the character work. Protocol 4, traveller archive 7. Older saves migrate on load.

Collect training materials from a teacher, then train from your own ledger (**L**) anywhere. Carry three sets and switch freely. Each skill keeps its hidden unfinished progress. The ledger shows only lessons completed and remaining in the current set, never experience bars or lifetime ranks. Once a set runs out, a message names the skill and further experience is wasted until you start another set. Teachers give a different number of lessons per set: Kest 5, Orla 6, Bram 7, Ena 8, Tovin 9. [Teachers](player-guide.md#training) · [Tuning](economy.md#instruction) · [Decisions](decisions.md#0363--training-ledger) · [Tests](playtesting.md#0363--training-ledger)

![Training Ledger](art/training-ledger.png)

**Mac route.**
1. Pull `main` in GitHub Desktop, press F5. Press E at Bram, take Fitness and Renewal, press L and train Fitness.
2. Hunt rats. Only finished lessons change the counts; there is no bar to watch.
3. Switch to Renewal and back. Fitness should keep its place even though nothing shows it.
4. Choose a profession at Sella, then visit the specialists just south of Bram (Fighters west, Healers east). Try a combination lesson.
5. Run a set out. Check the warning names the skill, then renew at the teacher or switch.
6. Online: update the server and every client together (protocol 4). Back up `world-data` first.

**Not verified here.** No Mac, Apple GPU or Windows run, and no feel or pacing playtest. Lesson counts and coefficients are prototype tuning.

## 0.36 · The Online World

**Future direction** · [The Tidal Gate, encounter paintings and character sheets](art/concepts/README.md) guide upcoming work. The playable build is described below.

**Built and tested on Linux. Ready for the first real online playtest.** A friend on Windows and you on a Mac can share one persistent world over the internet, with accounts, encryption, player-owned travelers and a server that keeps running without you. See the [host guide](host-guide.md), [player guide](player-guide.md), [design](multiplayer.md), [decisions](decisions.md#036--the-online-world) and [test results](playtesting.md#036--the-online-world).

![Sign-in gate](art/online/login.jpg)

[Create account](art/online/register.jpg) · [Characters](art/online/characters.jpg) · [Player list and selection](art/online/world.jpg) · [Fall notices](art/online/fallen.jpg) · [Version message](art/online/version.jpg) · [Exported client in Kettlewick](art/online/exported-client.jpg)

## 0.36.2 · Race on the live server · built, release to publish

**F7 now works online.** Press F7 to step through human, Human New, elf, male dwarf, female dwarf, halfling man, halfling woman and the male elf trial. The server keeps the choice with your traveller, everyone nearby sees it, and it survives sign-out and restarts. Only the appearance changes. Downloads for Windows (client and server), Mac and Linux come from `sh tools/package.sh` and go on a v0.36.2 GitHub release, published by the Release workflow when the v0.36.2 tag is pushed. Server and clients must all be 0.36.2. [Decision](decisions.md#0362--race-on-the-live-server) · [Tests](playtesting.md#0362--race-on-the-live-server)

**Mac route.** Update the server to 0.36.2 (host guide section 10). Sign in from the Mac and a second client. Press F7 a few times and check that the other window shows the same body. Sign out and back in, and check that it stayed. Not yet run on a Mac, an Apple GPU or Windows.

## 0.37 · New characters · on main

![Human, male dwarf, female dwarf and elf](art/characters/dwarf-line.jpg)

**Dwarves.** Both new bodies have a shorter rig, six refitted clips and their own garment cuts. His beard stays on under the hood. [Pair](art/characters/dwarves.jpg) · [Faces](art/characters/dwarf-faces.jpg) · [Motion review](art/characters/dwarves.mp4) · [Build notes](traveler.md)

A new human traveller and a new elf, built by script on one shared skeleton with the same six clips. Every garment has been remade in a separate cut for each body: the flax, Healer linen and madder shirts, breeches, boots, the four mantles, the hood and the circlet. [Healer linen on both](art/characters/healer.jpg) · [Mantles](art/characters/mantles.jpg) · [Hood and circlet](art/characters/headwear.jpg) · [Motion](art/characters/motion-ember.jpg) · [Residents](art/characters/residents.jpg) · [Details, source and cost](traveler.md). Item ids, saves, the Healer-only white, Ember ownership and the hood are unchanged. A dressed human or elf is 10.8–12k triangles in one draw, against 11.6–20k in several draws before.

**Follow-up, cloth and the hood.** Cloth now has a woven surface and leather a grained, polished one, so neither looks like plastic. The hood covers the forehead, its brim sits on the brows and it shades the eyes. [Close range](art/characters/materials.jpg) · [Hood](art/characters/headwear.jpg).

**Mac route.** The pictures in this section show the human and elf as first built; the follow-up below refined them.
1. Pull and press F5. Look at your traveller up close in the satchel (I). Change shirts, including the white linen if your traveller is a Healer, plus the pants, boots, each mantle you own and the hood. Zoom in: do the shirts and mantles read as wool and linen, and the boots as leather? With the hood up, does the brim sit on the brows and shade the eyes?
2. Press **F7** to cycle human → Human New → elf → male dwarf → female dwarf → halfling man → halfling woman → human. Repeat step 1 on both dwarves. The choice lasts for this solo session.
3. Walk, run, fight a rat and let yourself fall, once in Ember and once in a long mantle on each body. Watch for arms through cloaks, and for legs through the tunic hem.
4. Visit Kettlewick. Ula is now an elf; Orris and Bram have real beards. Vey, Nib, Ula and Sella no longer wear hats: can you still tell them apart at play zoom?
5. Check F3 at normal and maximum zoom in the common, against your earlier 60 FPS.
6. Tell me how the faces, ears, hair and the head size feel at play zoom, and which garment looks least natural.

**Not verified here.** No Mac or Apple GPU run, no native Windows run, and no online body selection. Remote players are always drawn as humans until a networked race choice is added (proposed next).

## 0.37 follow-up · Halflings and a refined human and elf · on main, ready for your Mac review

![Human, elf, halfling man, halfling woman](art/characters/halfling-lineup.jpg)

A halfling man (1.12 m) and a halfling woman (1.07 m), built by the same scripts, on their own skeleton with their own six clips, wearing every garment in their own cut. [Heads](art/characters/halfling-heads.jpg) · [Looks](art/characters/halfling-looks-a.jpg) · [More looks](art/characters/halfling-looks-b.jpg) · [Motion](art/characters/halfling-motion-ember.jpg) · [Play zoom](art/characters/halfling-play.jpg) · [In Kettlewick](art/characters/halfling-game.jpg) · [What changed in the workflow, source and cost](traveler.md#037-follow-up--halflings-and-a-sharper-workflow).

**The human and elf, refined.** At your request the workflow improvements made for the halflings now apply to the human and elf too. Same bodies, faces, hair and motion; cleaner necks and mouths, level hems and cuffs, skirts that fall straight, slightly fuller mantles, and no sleeve through the cape or breeches through the linen. [Heads before and after](art/characters/refined-heads.jpg) · [Hooded linen in motion, before and after](art/characters/refined-motion-linen.jpg) · [Looks](art/characters/refined-looks-a.jpg) · [More looks](art/characters/refined-looks-b.jpg).

**Mac route.**
1. Pull `main` in GitHub Desktop and press F5. Press **F7** five times to reach the halfling man and once more for the halfling woman (the order is human, Human New, elf, male dwarf, female dwarf, halfling man, halfling woman). It is solo only and isn't saved.
2. As each halfling, open the satchel (I) and look at the face, curls, ears and freckles. Try the shirts, each mantle you own, the hood and the circlet.
3. Walk, run, fight a rat and let yourself fall. Watch the stride at full speed (does it read as a sprint or a scurry?), the cape over the arms, and the linen over the legs.
4. Stand next to a resident for scale. Check that the swing streak and the hand stone sit on the sword and in the hand.
5. Check F3 at normal and maximum zoom in the common.
6. Tell me: is this the right height and build? Do they read as adults? Which face or hair would you change first?
7. As the human and as the elf, look at the mouth and neck in the satchel, then walk and run in Ember and in the hooded linen. Are the fuller mantles and straight skirts an improvement on what you approved?

**All six together.** The dwarves were made on main while the halflings were made on a branch; they are now merged. [Line-up of all six](art/characters/six-lineup.jpg). The dwarf models are exactly the ones already on main. They were not given the refinements, so their necks, hems and mantles are as you last saw them.

**Decisions waiting for you.** Whether the dwarves should get the same refinements as the human and elf. Whether the elf may sit 1–2% over the 12k triangle budget in a mantle, or should have her hair or hands thinned. Whether halflings should differ in play at all (speed, reach), or stay cosmetic as now. Whether a halfling should appear among the residents.

**Not verified here.** No Mac or Apple GPU run and no frame times. The refined human and elf were reviewed in still frames and motion sheets, not in live play. The swing streak's new size was checked by measurement, not by eye. Mixed transitions (a swing while running, a hit during a turn) were not rendered. Remote players, companions and name tags are still drawn as humans.

## Lighting and colour pass · ready for your Mac review

![Kettlewick before and after](art/light/common.jpg)

A warmer sun, cooler and deeper shade, calmer colour, sunlit patches across the ground and soft contact shade under characters and creatures. Lamps, windows and the healing glow are unchanged. [Field](art/light/field.jpg) · [Gullcross](art/light/gullcross.jpg) · [Bristlebacks](art/light/contact.jpg) · [Shade](art/light/madder.jpg) · [Glow](art/light/glow.jpg) · [Details and tests](playtesting.md#036-follow-up--lighting-and-colour). Press F5 and walk the common, the eastern fields and Iri's frames. Check F3 against your earlier 60 FPS. All values are in [daylight.gd](../game/daylight.gd).

The [0.36 review](review-0.36.md) and the [creator tools now on the roadmap](roadmap.md#creator-tools--accepted-direction-from-the-036-review) come next.

## Trial · a male elf close to his concept sheet · merged into 0.36.2, was branch `claude/keen-brahmagupta-b0pd98`

![Concept sheet beside the Godot render](art/characters/fine-elf-sheet.jpg)

One character rebuilt with painted colour, bump and baked shadow maps, a painted and feathered hairline, alpha-cut loose hair and a modelled plait. A second pass reworked his face, skin tone and hairline: [face against the sheet, before and after](art/characters/fine-elf-face.jpg). The branch also carries main's Human New with a smooth-shading fix: [both trial bodies](art/characters/trial-bodies.jpg) · [their heads](art/characters/trial-heads.jpg). [Heads, current human against the trial](art/characters/fine-elf-heads.jpg) · [Cloth](art/characters/fine-elf-cloth.jpg) · [Clips](art/characters/fine-elf-motion.jpg) · [In the coast beside The Tidal Gate](art/characters/fine-elf-world.jpg) · [What changed, what is short and what it costs](traveler.md#trial--a-male-elf-with-painted-maps-branch-only)

**Mac route.** Check out the branch in GitHub Desktop, press F5 and wait for the import. Press **F7** seven times until the log reads "male elf (fine-detail trial)"; the first press is Human New, the Krea and AccuRIG character. Zoom fully in, turn with V, walk, run, swing and fall. Compare with the bodies before him in the F7 cycle. Report the FPS from F3 in the common at zoom 11 and 18 beside your usual 60.

**Tested on Linux.** Route, combat, traveler, hunt, replay, settlement, respawn and the three life launches passed before and after the first build, after merging main's Human New, and after the face pass. Route cycles all eight bodies. The human, elf and halfling files rebuilt byte-identical at the first build; the face pass changed only the trial's recipe. Real renders reviewed at portrait, sheet, close-up, play and painting scale, and Human New through the same script.

**Not verified.** No Mac or Apple GPU run, so no frame rate. He costs 24.9k triangles and about 45 MB of video memory, two to three times the budget. Human New is 29.7k triangles.

**Creator feedback, 16 December.** The trial is "getting much closer to what I am hoping to set our standard. The face is still a little off." Human New's quality "looks great also".

**Your call.** (1) Which route should make the faces? Human New's sculpted, painted face is better than the trial's morphed one; the trial's cloth, hairline and maps respond to the game's light and can be dyed and rebuilt. A proposal, not built: generate each people's head from its concept sheet as Human New was made, and fit it to this pipeline's body, clothing and rig. The smallest test is one elf head. (2) Before more generated assets go on public main, the Krea, Tripo and AccuRIG terms need recording. (3) Should the camera come closer than zoom 11, since at today's zooms most of the gain is invisible? (4) Fixed outfits like these, or the wardrobe rebuilt this way one garment at a time?

## Decisions waiting for you

1. **Where the world lives.** I recommend a Linux VPS in Virginia for about $10 a month, so the world stays up while your Mac sleeps, and a name of your own for its address. The others are in [the host guide](host-guide.md#which-one-to-rent). Nothing has been bought or exposed.
2. **Opening the port.** Allowing UDP 32732 on the VPS or router is the step that puts the world online. It is yours to take.

## Mac walkthrough

1. **Rehearse on one Mac.** Pull main with GitHub Desktop. F5 still plays your solo traveler. Double-click Kettlewick.command. Mara and Thorn sign in by themselves on a private development server.
   - ⌘-click Thorn in Mara's window and watch for the subtle ring. Press S to share. Press O for the player list.
   - Let Thorn fall to a bristleback. Mara hears of it at once. After three minutes together she also learns the region, 20 seconds after the fall.
   - From the fallen window, ⌘-click Mara and try S U S U.
2. **Bring the server up.** Follow [host guide sections 3–5](host-guide.md#3-make-the-downloads). Build the downloads with the server's connect.cfg and make an invitation. Send your friend the Windows ZIP and, separately, the code. Make yourself an account the same way. Use the Mac ZIP, or Join Kettlewick.command with the server address.
3. **Bring your travelers across.** Use [host guide section 9](host-guide.md#9-bring-your-earlier-travelers-across). Your 0.32–0.35 saves are copied onto your new account and never changed.
4. **The acceptance route.**
   - Meet in Kettlewick and describe where you are rather than pointing.
   - Choose clothing at Tarn's or in the satchel, and check that each of you sees the other's.
   - Travel through Gullcross to the eastern fields. Share with each other, then hunt.
   - Separate. Let one of you fall out of earshot. The other should hear of the fall, then the rough region. The fallen one can signal with S U S U. Find each other by description and rescue.
   - Return home and both sign out. Let your friend play on while you are away. Sign in the next day and check positions, clothing, possessions and training.
5. **Record what you notice.**
   - Does movement feel the same as F5? Note any snapping or rubber-banding.
   - How SmartScreen or Gatekeeper looked to your friend.
   - Any message that confused either of you.
   - F3 frame rate at normal and maximum zoom.
   - Whether the region clue was too vague or too precise.
   - Whether S U S U was understood without explanation.

**Not verified here.** I have not launched the Windows or Mac builds natively or played over the real internet. Retina rendering, Apple GPU frame pacing and SmartScreen wording are also unchecked. Everything else is in the [test results](playtesting.md#036--the-online-world).

<details>
<summary>Guide’s notes and discovery spoilers</summary>

The wind pump marks the northern wooden span. Save time to regroup across it. The stone bridge by the split willow leads to a quieter bank. Look for [two pale cairns](art/expedition/gap.jpg) in the thorn bank between the two broad routes. The second hedge has a long southern end. [Iri’s drying frames](art/expedition/madder.jpg) stand beyond it. Learn the source of the dye and bring the news to Vey in Kettlewick. Existing Ember owners keep their original mantle and unlock the other cuts without receiving a duplicate.

</details>

## Creator feedback

**0.36 request** — Turn the 0.35 slice into a real online world for friends over the internet, with accounts, persistence, security, standalone clients and the first sharing and rescue communication. No new geography, sound, PvP or professions. Feedback from the first online playtest goes here, separate from the test results.

**0.36 first online playtest** — The creator hosted the packaged server on a Windows PC with UDP 32732 forwarded on the home router. They played on a Mac with their brother, who was on Windows. The brother said it felt great and responsive. On the Mac it felt slightly stuttery at 70–80 FPS. The cause was that movement only advanced on the fixed 60 Hz steps, so a screen drawing about 75 frames a second showed every fifth frame twice. Clients now draw between steps. A recording of that build showed the ground still jolting 2–3 times a second. The server had been using only the newest direction each step, so a Mac sending inputs in bursts got a one-step correction several times a second. The server now applies inputs in order ([smooth frames](playtesting.md#036-follow-up--smooth-frames)). With both changes and the Windows server updated, the creator reported movement on the Mac as "super smooth". The creator called it a huge success. This is the first native Windows server run and the first real two-player session over the internet.

**0.35 first pass** — The farms, eastern exploration and white shirt worked well. Gullcross felt too close, stationary enemies too easy to avoid and rats slightly too small. [Rescue communication and selection recollections](decisions.md#rescue-communication-for-discussion) are recorded separately from the implemented changes.

**Milestone handoff** — The creator confirmed 0.33 and 0.34 complete and playtested. Preserve the diagonal, motion, contact, facing, continuous care and blue glow. Sound and PvP stay deferred.


**0.34 Mac review** — The creator liked the glow intensity and requested a slightly slower pulse. Both layers now pulse every 1.12 seconds, up from 0.90 seconds.

**0.34 paired play** — The Healer sometimes appeared to face away on their own screen while the other player saw them facing the wound. The creator wants facing to remain trustworthy for directional damage and a prominent blue pulse on both participants. Self-care should light the Healer alone. Sound stays deferred.

**0.34 follow-up** — Continuous companion healing is slower than the well. Self-care is continuous by experiment. During overlap, add Spirit costs and double the personal Health drain. Both roles keep their ordinary outfit. See [clothing plans for 0.35](roadmap.md).

**During 0.34** — Requested a small red bar only while wounded and a smaller stone in the hand. Both changes are in the linked renders.

**Creator feedback on 0.31** — Approved in full, including Kettlewick, smaller passive rats, wider bristleback awareness, randomized respawns while camping and the default 30° view. The diagonal is substantially closer to the concept art. Preserve the feel and the single-player F5 workflow.

**Creator feedback on 0.32** — Multiplayer works on Mac. The chat entry extended below the window. The creator requested speech bubbles and steering while typing.
