# mmoconcept
The Clearing is a playable movement and combat study for an untitled cooperative fantasy MMORPG. POC 0.26 trials original scenery alongside temporary geometry and experimental combat tuning. Progression and networking are future milestones.

## Keep one local copy on your Mac

1. Sign into GitHub Desktop. Choose **File → Clone Repository → URL** and enter `https://github.com/jssblngr/mmoconcept.git`. Choose a new local folder such as `~/Developer/mmoconcept` outside iCloud Drive. Keep any edited ZIP copy separate until you have transferred your changes.
2. Confirm **Current Branch** is `main`. In Godot Project Manager, import `game/project.godot` from that clone once. Check the path if another copy is listed.
3. For each update, stop play with **F8**, save and close the project. In GitHub Desktop choose **Fetch origin**, then **Pull origin** if offered. Reopen the same Godot project and press **F5**. The standalone app and old ZIP copies stay unchanged.

For local edits, create a branch in GitHub Desktop, commit your changes and push the branch. Share the branch name for review and integration. Keep `main` clean for playtesting. GitHub only receives changes you push. If Desktop reports conflicting changes, preserve them on a branch before pulling.

## Play POC 0.26C · The first rigged traveler

![Arch approach in Godot](docs/art/traveler.jpg)

Open **game/project.godot** in the standard [Godot 4.7.2 editor](https://godotengine.org/download/archive/4.7.2-stable/) and press F5. No plugins or export templates are needed to play from source. On a Mac, use Fn with function keys if needed.

Click once above the traveler, then steer without holding. Increase cursor distance to run. Click again to coast or bring the pointer to the center to brake. Cross the bridge and look for the small western trail in the grove.

See the [character turnaround and motion previews](docs/traveler.md). Walk north under the arch. Keep to the center of the road for a peaceful crossing, or turn right toward the first spider. Keep steering into it for automatic swings. The notch on Balance marks the cost of one swing. Coasting can carry an attack through. Center the pointer while steering to brake, or steer away to withdraw. When idle, you can still be bitten. The second spider is on the left before the bridge.

Try pressing forward for an entire fight, then reset and try breaking contact to recover Balance. Health does not regenerate in this build. R resets the whole encounter, including after falling. This is a test shortcut. Healers, departure and save files come later.

| Input | Action |
| --- | --- |
| Wheel, pinch or + / − | Zoom |
| Escape | Stop immediately |
| R | Reset health, position and both spiders |
| F3 | Toggle performance and position readout |
| F11 | Toggle borderless fullscreen |

On a fresh checkout, open the project once or run `godot --headless --import` from the game directory to import the models. Then run `godot --headless -s tests/route.gd` and `godot --headless -s tests/combat.gd` for route and combat checks. See [playtesting](docs/playtesting.md) for the Linux replay. To package with matching export templates installed, use `godot --headless --export-release macOS ../Clearing.zip`. The universal ZIP is a local test build without Apple notarization. Prefer the editor workflow if Gatekeeper blocks it.

## Session handoff

Start with [project status and reusable prompt](docs/project-status.md) and [collaboration guidelines](AGENTS.md). See the [roadmap](docs/roadmap.md), [decisions](docs/decisions.md), [architecture](docs/technical-architecture.md) and [playtests](docs/playtesting.md).

## Design notebook

- [Walking the Coast · POC 0.1 map and acceptance checklist](docs/coast.md)
- [Art direction and interface](docs/art.md)
- [Vision and character progression](docs/vision.md)
- [Movement, camera and contact combat](docs/movement.md)
- [Combat rhythm, Balance and recovery](docs/combat.md)
- [Milestones, hardware and technical decisions](docs/scope.md)

**Confirmed** records an agreed direction. **Proposed** marks a recommendation for review. **Experimental** identifies something a playtest must resolve. **Deferred** preserves ideas beyond the first playable slice. Update the relevant page when a decision changes and use Git history for earlier drafts.
