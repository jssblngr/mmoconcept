# mmoconcept
The Clearing is the first playable movement study for an untitled cooperative fantasy MMORPG. POC 0.1 uses temporary geometry. Combat, progression and networking are future milestones.

## Keep one local copy on your Mac

1. Sign into GitHub Desktop. Choose **File → Clone Repository → URL** and enter `https://github.com/jssblngr/mmoconcept.git`. Choose a new local folder such as `~/Developer/mmoconcept` outside iCloud Drive. Keep any edited ZIP copy separate until you have transferred your changes.
2. Confirm **Current Branch** is `main`. In Godot Project Manager, import `game/project.godot` from that clone once. Check the path if another copy is listed.
3. For each update, stop play with **F8**, save and close the project. In GitHub Desktop choose **Fetch origin**, then **Pull origin** if offered. Reopen the same Godot project and press **F5**. The standalone app and old ZIP copies stay unchanged.

For local edits, create a branch in GitHub Desktop, commit your changes and push the branch. Share the branch name for review and integration. Keep `main` clean for playtesting. GitHub only receives changes you push. If Desktop reports conflicting changes, preserve them on a branch before pulling.

## Play Walking the Coast

![Godot prototype at the arch](docs/art/prototype.png)

Open **game/project.godot** in the standard [Godot 4.7.2 editor](https://godotengine.org/download/archive/4.7.2-stable/) and press F5. No plugins or export templates are needed to play from source. On a Mac, use Fn with function keys if needed.

Click once above the traveler, then steer without holding. Increase cursor distance to run. Click again to coast or bring the pointer to the center to brake. Cross the bridge and look for the small western trail in the grove.

| Input | Action |
| --- | --- |
| Wheel, pinch or + / − | Zoom |
| Escape | Stop immediately |
| R | Return to the starting road |
| F3 | Toggle performance and position readout |
| F11 | Toggle borderless fullscreen |

From the game directory, run `godot --headless -s tests/route.gd` for route checks. To package with matching export templates installed, use `godot --headless --export-release macOS ../Clearing.zip`. The universal ZIP is a local test build without Apple notarization. Prefer the editor workflow if Gatekeeper blocks it.

## Design notebook


- [Walking the Coast · POC 0.1 map and acceptance checklist](docs/coast.md)
- [Art direction and interface](docs/art.md)
- [Vision and character progression](docs/vision.md)
- [Movement, camera and contact combat](docs/movement.md)
- [Combat rhythm, Balance and recovery](docs/combat.md)
- [Milestones, hardware and technical decisions](docs/scope.md)

**Confirmed** records an agreed direction. **Proposed** marks a recommendation for review. **Experimental** identifies something a playtest must resolve. **Deferred** preserves ideas beyond the first playable slice. Update the relevant page when a decision changes and use Git history for earlier drafts.
