# Ice Kings of Io

**Playable prototype · Redot 26.3 · GDScript · 51 automated checks passed**

In Ice Kings of Io, you mine drifting asteroids from a Viking longship. Each click launches a spear that deals damage on impact. Breaking ice earns Ice Cores, which you can spend on equipment that changes how you choose targets.

I used this project to practice turning gameplay requirements into testable software behavior. The main technical questions were how to coordinate events when several shots land at once, keep game state consistent during purchases and restarts, and verify that damage timing holds across different frame rates.

![Two violet Storm Lances fly from the longship toward a highlighted, cracked ice asteroid.](docs/images/icekingsofio-gameplay-4.png)

*Storm Lance equipped, targeting drifting ice asteroids.*

## Technical Highlights

- **Event-driven architecture.** Asteroids emit a `broken` signal when destroyed. The mining controller handles the reward and visual effects, keeping scorekeeping separate from asteroid health.
- **Procedural graphics.** GDScript generates each asteroid from nine points with randomized distances from its center. Drawing commands also render the ship, starfield and impact effects without external art assets.
- **State management.** Opening the upgrade screen pauses the simulation while the interface stays responsive. A successful purchase updates the balance, equipment and available upgrades together.
- **Defensive programming.** An asteroid marks itself as destroyed before signaling a reward. This prevents duplicate payouts when multiple shots arrive in the same frame.
- **Automated regression testing.** Two headless suites exercise 17 mining checks and 34 upgrade checks. They include a simulated three-minute idle run and a comparison of tether damage across four time steps.
- **Version control.** The portfolio repository starts from a tested Git snapshot. It tracks source, project files and tests together while excluding editor caches, local settings and build outputs.

## Development Approach

I defined the requirements and split development into two playable milestones. The first focused on targeting, impact feedback and rewards. The second added an upgrade screen and equipment that changes the mining strategy.

I evaluated direct targeting against requiring players to aim ahead of moving asteroids. After playtesting the first build, I kept direct selection and the original drift speed. I also set a measurable goal for the first upgrade: reduce the hits needed to break a starting asteroid from three to two.

I used ChatGPT to explore design options and refine the milestone briefs. Codex generated and revised the GDScript implementation and regression tests, ran checks and helped diagnose failures. I reviewed the results against the requirements, assessed gameplay through hands-on testing and directed Git checkpoints and the preparation of this separate portfolio repository.

## Play and progress

At first, the best target is one you can break before it drifts away. Once you unlock Electrified Ropes, the path to the target matters too. A distant impact can leave a line across the paths of several closer asteroids.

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

![The Upgrades screen shows Storm Lance owned, Electrified Ropes short by 995 Ice Cores, and Storm Lance Web locked.](docs/images/icekingsofio-upgrades-1.png)

*The upgrade interface displays equipment ownership, purchase requirements and progression dependencies.*

## Technical architecture

[The main scene](game/main.tscn) uses a single Node2D root. The game creates its actors and interface at runtime. GDScript drawing commands render the starfield, hull, ice facets, projectiles and break effects in a 960 × 720 logical viewport.

| Component | Responsibility |
| --- | --- |
| [Mining](game/scripts/mining.gd) | Coordinates spawning, input, the Ice Core balance, purchases, effects and restart. Inspector properties expose pacing and damage values. |
| [Asteroid](game/scripts/asteroid.gd) | Tracks drift and health. A destruction guard runs before the reward signal so simultaneous hits pay out once. |
| [Spear](game/scripts/spear.gd) | Checks remaining travel distance against the target radius each frame. A shot whose target disappears continues on its last heading until it leaves or expires. |
| [Tether](game/scripts/tether.gd) | Stores the impact position and skips the original target. Every half second it applies 1 damage to other intersecting asteroids, catching up elapsed ticks after slow frames. |
| [Upgrade catalog](game/scripts/upgrade_catalog.gd) and [screen](game/scripts/upgrade_screen.gd) | Separate tier data from layout. The interface remains active while gameplay pauses. Purchase logic rechecks prerequisites, ownership and funds before spending. |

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

## Current status

The prototype supports one ship, manual mining and two purchasable upgrades. Prices and timing are provisional. Multi-ship gameplay, the Web ability and saved progression remain outside this build.

Copyright © 2026 LostViking. All rights reserved.
