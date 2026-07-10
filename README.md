# Crash Derby

A Roblox destruction derby game: ram opponents, wreck their cars, earn
in-round currency, and spend it on armor upgrades and bigger/tougher cars
between rounds.

This is a code-first Roblox project synced with [Rojo](https://rojo.space/)
- there is no pre-built `.rbxl` place file checked in. Everything (arenas,
cars, UI) is built procedurally by Luau scripts so the whole game lives in
version-controlled text.

## Setup

1. Install [Rojo](https://rojo.space/docs/v7/getting-started/installation/)
   - either the [VS Code extension](https://marketplace.visualstudio.com/items?itemName=evaera.vscode-rojo)
     (recommended, gives you a "Start Server" button), or the CLI + the
     matching [Roblox Studio plugin](https://rojo.space/docs/v7/getting-started/installation/#roblox-studio-plugin).
2. Open this folder in VS Code (or run `rojo serve` from a terminal in this
   folder).
3. Open Roblox Studio, create/open a baseplate place, click the Rojo plugin
   button, and connect to the running server.
4. Rojo will sync `src/` into `ReplicatedStorage.Shared`,
   `ServerScriptService.Server`, and `StarterPlayer.StarterPlayerScripts.Client`.
5. Playtest with **2+ local server** in Studio (Test tab -> Players dropdown)
   since the round loop needs at least one player and destruction between
   cars needs a second one to hit.

## How it plays

- Everyone spawns into a random arena in a car, sits in the driver's seat
  automatically, and rams opponents until one car is left (or the clock
  runs out).
- **WASD/arrow keys** drive, **Space** brakes/handbrakes, **G** opens the
  garage.
- Hitting another car above a minimum closing speed damages it based on
  impact force, reduced by their armor's damage reduction %. Hit hard enough
  and a bumper panel snaps off and flies away as debris. At low health a car
  starts smoking; at zero health it's wrecked and out for the round.
- Damage dealt, surviving the round, and winning all pay out currency
  (`CurrencyUpdate`/HUD, top-left).
- Spend currency in the garage (**G**) on armor tiers (more health + damage
  reduction) and bigger/faster cars. Cars are gated behind armor tiers, so
  you have to armor up before the biggest cars unlock.

## Architecture

```
src/
  Shared/             -- ReplicatedStorage.Shared - used by both sides
    Constants.luau       tunable numbers (round timing, damage formula, economy)
    CarDefinitions.luau   the 4 car tiers and their stats
    ArmorDefinitions.luau the 4 armor tiers and their stats
    MapDefinitions.luau    map ids/metadata (geometry lives in MapService)
    Remotes.luau           creates/fetches every RemoteEvent & RemoteFunction

  Server/             -- ServerScriptService.Server
    init.server.luau       boot order for all services
    DataService.luau       DataStore-backed player profiles (currency, owned/equipped cars & armor, stats)
    MapService.luau        procedurally builds/tears down each arena
    VehicleService.luau    builds a car out of parts and spawns it for a player
    DamageService.luau     impact detection, damage, crumple/detach/wreck effects
    UpgradeService.luau    RemoteFunction handlers for buying/equipping cars & armor
    RoundService.luau      lobby -> countdown -> round -> payout loop

  Client/             -- StarterPlayer.StarterPlayerScripts.Client
    init.client.luau        boot order for all controllers
    InputController.luau    reads input, drives the seated car's forces
    CameraController.luau   chase camera + impact shake
    HUDController.luau      health/speed/currency/round-state HUD
    GarageUIController.luau garage screen for buying/equipping upgrades
```

### The destruction physics, and the "tricks" behind it

- **Impact-based damage, not just touch.** Damage is computed from the
  *relative closing speed* between two parts when they touch, scaled by mass
  and reduced by the defender's armor %. A gentle nudge does nothing; a
  ram at speed hurts.
- **Crumple zones.** The hit panel's `Size` shrinks and its `Color` darkens
  toward black each hit, so cars visibly crumple as they take damage. This
  is deliberately done with plain `Part.Size`/`Color` (not real vertex
  editing) so it works on every Roblox version - see "Known limitations"
  below for the real-mesh-deformation upgrade path.
- **Panels tear off.** Bumpers are tagged `BreakablePanel` and attached with
  a `WeldConstraint`. A single hit above a damage threshold destroys that
  weld, hands the panel back to automatic network ownership, and gives it a
  velocity kick - it's now free-flying debris that the physics engine
  handles, cleaned up by `Debris` a few seconds later.
- **Load only what's on screen.** Arenas aren't pre-built; `MapService`
  constructs the chosen map's parts into `workspace.Arena` at round start and
  `:Destroy()`s the whole folder at round end. Only one map's geometry ever
  exists at a time instead of all maps sitting loaded simultaneously.
- **Client-simulated vehicle physics.** The driver's chassis has its network
  ownership set to that player (`BasePart:SetNetworkOwner`), and the client's
  `InputController` writes directly to a `VectorForce`/`AlignOrientation` on
  it every `Heartbeat`. That means the driving player's own machine is doing
  the physics simulation for their car (low input latency), while the
  server still owns health/damage and everyone else just sees the
  replicated result.

## Known limitations / what to verify in Studio

This was written outside of Roblox Studio, so **it hasn't been run in the
actual engine yet** - treat first playtest as a debugging pass, not a
victory lap. Specifically worth checking:

- Drive feel (`InputController`/`VehicleService` force & steering constants)
  will need tuning in Studio - the numbers are reasonable starting guesses,
  not measured.
- `Sound` effects aren't wired up - there's no impact/engine audio because
  doing so needs real Roblox asset IDs, which weren't guessed rather than
  risk pointing at the wrong asset. Grab some from the Toolbox and add
  `Sound` instances in `DamageService`/`VehicleService`.
- No mid-round respawn/elimination handling if a player's character resets
  (e.g. falls out of the world) - they'll just sit without a humanoid until
  the next round.
- Real vertex-level dents (deforming the actual mesh at the impact point)
  would need the newer `EditableMesh`/`EditableImage` APIs. That's a
  natural next step but wasn't shipped here since the exact API surface is
  still evolving and shipping unverified calls felt riskier than the
  size/color crumple approach above.
- Single-server only: no matchmaking, teams, or spectator mode yet.

## Suggested next steps

- Tune driving physics and add wheel-spin cosmetics.
- Add real impact/engine/wreck sound effects.
- True mesh-deformation dents via `EditableMesh`.
- More maps, a map-voting screen, and a proper podium/leaderboard at round end.
- Monetization: gamepasses for exclusive cars/armor skins, a currency
  developer product.
