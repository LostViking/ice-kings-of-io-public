# Ice Kings of Io

**Playable prototype · Redot 26.3 · GDScript**

Pilot a stationary Viking longship through a field of drifting ice. Click an asteroid to launch a Mining Spear, collect Ice Cores when it breaks, and spend them on stronger equipment. The prototype explores how a single targeting action can change as the player upgrades the ship.

At first, the best target is one you can break before it drifts away. Once you unlock Electrified Ropes, the path to the target matters too. A distant impact can leave a line across the paths of several closer asteroids.

## Run the game

Tested on Windows with **Redot 26.3 stable** (build `26.3.stable.official.85e520394`) using the GL Compatibility renderer. The standard GDScript editor is sufficient. The project draws its graphics in code and has no external asset packs or package dependencies.

1. Download and extract the standard Redot 26.3 editor for Windows.
2. In the Redot project manager, choose **Import** and select [game/project.godot](game/project.godot).
3. Open the project and press **F5** to run the main scene. Press **F8** in the editor to stop.

Alternatively, from the repository root in PowerShell, point `$redot` at the console executable in your extracted editor folder and run the project directly.

```powershell
$redot = Join-Path (Read-Host 'Redot installation folder') 'redot.windows.editor.x86_64.llvm.console.exe'
& $redot --path game
```

## Play and progress

- **Left-click** a drifting asteroid once per shot. Spears track their target and deal damage on contact. Health pips, cracks and a flash show each hit. Empty space ignores clicks.
- Break an asteroid to earn **5 Ice Cores**. Missed asteroids drift offscreen without penalty. Mine 20 to afford the first upgrade.
- Click **↑ Upgrades** on the right to pause mining and inspect prices, prerequisites and ownership. Use **Close** or **Esc** to resume.
- Press **R** or click **Restart** to start over. Currency and purchases last only until restart or exit.

| Equipment | Ice Cores | Effect |
| --- | ---: | --- |
| Mining Spear | Starting equipment | Deals 1 damage. Starting ice takes three hits. |
| Storm Lance | 100 | Equips immediately. Violet lances deal 2 damage, breaking starting ice in two hits. |
| Electrified Ropes | 1,000 | Requires Storm Lance. Each impact leaves a three-second tether that damages other ice along its length. |
| Storm Lance Web | 10,000 | Locked preview. Requires Electrified Ropes and multiple ships. It cannot be purchased. |

## Technical architecture

[The main scene](game/main.tscn) uses a single Node2D root. The game creates its actors and interface at runtime. GDScript drawing commands render the starfield, hull, ice facets, projectiles and break effects in a 960 × 720 logical viewport.

| Component | Responsibility |
| --- | --- |
| [Mining](game/scripts/mining.gd) | Coordinates spawning, input, the Ice Core balance, purchases, effects and restart. Inspector properties expose pacing and damage values. |
| [Asteroid](game/scripts/asteroid.gd) | Tracks drift and health. A destruction guard runs before the reward signal so simultaneous hits pay out once. |
| [Spear](game/scripts/spear.gd) | Checks remaining travel distance against the target radius each frame. A shot whose target disappears continues on its last heading until it leaves or expires. |
| [Tether](game/scripts/tether.gd) | Stores the impact position and skips the original target. Every half second it applies 1 damage to other intersecting asteroids, catching up elapsed ticks after slow frames. |
| [Upgrade catalog](game/scripts/upgrade_catalog.gd) and [screen](game/scripts/upgrade_screen.gd) | Separate tier data from layout. The interface remains active while gameplay pauses. Purchase logic rechecks prerequisites, ownership and funds before spending. |

## Automated checks

Use the same PowerShell session and repository root as above. Both test scripts run directly in Redot without a separate test framework.

```powershell
& $redot --headless --path game --quit-after 120
& $redot --headless --path game --script res://tests/mining_test.gd
& $redot --headless --path game --script res://tests/upgrades_test.gd
```

The first command runs the main scene for 120 frames. Each suite prints its result and exits with a nonzero status if a check fails.

- [17 mining checks](game/tests/mining_test.gd) cover targeting, delayed impact, duplicate rewards, expired shots, restart and a simulated three minutes of unattended play.
- [34 upgrade checks](game/tests/upgrades_test.gd) cover modal input, button geometry, purchase rules, two-hit mining, tether damage across different time steps and cleanup.

## Development approach

I defined the gameplay goals, scoped each playable milestone and playtested the mining loop. I used OpenAI Codex to help implement GDScript, write regression checks, investigate failures and document the results. Playtesting informed the decision to keep direct targeting and the original asteroid pacing. Automated checks cover repeatable rules such as single rewards and exact purchase costs. Visual clarity and the feel of progression still require hands-on play.

## Current status

The prototype supports one ship, manual mining and two purchasable upgrades. Prices and timing are provisional. Multi-ship gameplay, the Web ability and saved progression remain outside this build.

Copyright © 2026 LostViking. All rights reserved.
