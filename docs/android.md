# On an Android phone or tablet

**Creator direction, 2 January 2027.** Of TestFlight and the release button: "can we implement the same thing on google play and setup a test app there also?"

It is the same game as [on an iPhone](ios.md), with the same fingers and the same worlds, so everybody can play together. **No Android phone has run it yet.** What is built and tested so far is in the [test notes](playtesting.md#after-0125--google-play).

## Through Google Play

Google calls it **internal testing**: up to 100 people by their Google address, no waiting for a review, and it updates like any other app. [The release button](releasing.md) builds it. What Google needs once is [there too](releasing.md#google-play-once).

**The game can't update itself on a phone.** When the server has moved on, the gate says so and has a button that opens Google Play.

## By cable, without Google

For one phone of your own, from a Mac or Linux:

1. **On the phone:** Settings, About phone, and seven taps on the build number. Then Developer options, **USB debugging** on. Plug it in and allow it.
2. **On the computer, once:** Java 17 or newer, and Android's tools with `ANDROID_HOME` saying where they are: `sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.1.0"`. In Godot: Editor, Manage Export Templates, those for 4.7.2.
3. **Each time:**

```bash
sh tools/android.sh
```

It needs about 8 GB free for a while. **The one from the cable and the one from Google Play are signed differently,** so one has to be deleted before the other goes on. What you have when you play alone goes with it. Your account and travelers are on the server and stay.

## What is different from an iPhone

- **The way back,** a button or a swipe from the edge, does what Esc does on a computer: it closes what is open, and with nothing open it leads to the System window. It never closes the game.
- **The picture** is drawn with OpenGL, where an iPhone uses Metal. Shadows, water and haze may look different.
- **Only 64-bit phones,** with Android 10 or newer.

## What only a phone can tell

1. Does it start, and how long does it take the first time?
2. Is anything under the camera, with the phone turned either way?
3. Does a swipe from the edge, for the way back, get in the way of the stick?
4. How fast is it, and how warm does the phone get in ten minutes?
5. Join a shared world, and write a line.
