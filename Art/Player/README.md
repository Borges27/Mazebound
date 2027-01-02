# Player movement

Idle, walk and run for the players: low, hands ready, watching the sides. They replace Roblox's default animations.

| Animation | Length | Ground speed at normal playback | Asset id |
|---|---:|---:|---|
| `Player_Idle` | 10 s | - | 124032393399970 |
| `Player_Walk` | 4 s (6 strides) | 6.4 studs/s | 136665627598683 |
| `Player_Run` | 4 s (6 strides) | 12.8 studs/s | 73815103424792 |

Roblox's `Animate` script blends walk and run by speed, so both must keep the same length and the same foot at frame 0.
`src/_player.py` solves both gaits. At the default speed (16) only the run shows; the walk shows when a player is slowed.

## Rebuilding

`src/` needs the `make-anim` kit by fwjelaa (FWJ STUDIOS) and Blender. Copy the files of `src/` into the kit's `anims/`
folder and run there, for each animation:

    python kit/run.py make Player_Run

The result is the `.luau` file kept in `export/`. Run it in Studio's command bar to get the KeyframeSequence.

## In the game

Scripts cannot change the default animations of this game: Avatar Settings decide them. The asset ids above go
in Avatar Settings > Movement > Animation Clips > Custom Clips.

## Infection marks

What a sting does to the body, by `InfectionStage`:

| Stage | Chest | Head |
|---|---|---|
| Infection | Torn shirt, wound, first veins | Clean |
| Symptoms | Veins over the whole chest | Veins on the neck and the jaw |
| Critical | The same, thicker | Veins over the whole face, lighter around the eyes and the mouth |

- `src/infection.py` draws the pictures (Blender). They follow Roblox's body cages, so they fit any head.
- `studio/infection_marks.luau` builds `ReplicatedStorage.InfectionMarks` from the published images. Run it in Studio after changing an id, then save the place.
- `Client/InfectionMarks.local.luau` copies the marks onto each player and fades them with the stage. A dead body keeps them, a cured player loses them.

## Infected movement

| Animation | Stage | Length | Ground speed at normal playback | Asset id |
|---|---|---:|---:|---|
| `Infected_Arm` | Infection: only the left arm, over the usual movement | 4 s | - | 129191992553891 |
| `Symptoms_Idle` | Symptoms: sways, three coughs | 8 s | - | 114833585470995 |
| `Symptoms_Move` | Symptoms: wide, uneven steps | 4 s | 12 studs/s | 108961379395941 |
| `Critical_Idle` | Critical: propped on a knee, the legs give | 8 s | - | 121689657321413 |
| `Critical_Move` | Critical: folded, drags the right foot | 4.2 s | 8 studs/s | 123044015547211 |

The `Animation` objects are in `ReplicatedStorage.InfectedAnimations`. `Client/InfectedMovement.local.luau` plays them
for its own player. The lurch and the shivering are in `src/_infected.py`; rebuild them like the others.

## Jump, fall and landing

| Animation | When | Length | Asset id |
|---|---|---:|---|
| `Player_Jump` | Roblox shows its first 0.31 s, then blends into the fall | 0.7 s | 102758484910109 |
| `Player_Fall` | Until the ground, loop | 0.8 s | 138702720852129 |
| `Player_Land` | Landing from a jump | 0.7 s | 128707123990207 |
| `Player_LandHard` | Landing faster than 75 studs/s, a fall of about 14 studs | 1.6 s | 100407699121401 |

The jump and the fall go in Avatar Settings, like the walk. Roblox has no landing, so `Client/Landing.local.luau` plays
the two landings from the `Animation` objects in `ReplicatedStorage.LandingAnimations`. When the player keeps running,
the landing is only a short dip. The poses are in `src/_air.py`; rebuild them like the others.

## Sprint

| Animation | Length | Ground speed at normal playback | Asset id |
|---|---:|---:|---|
| `Player_Sprint` | 4 s (6 strides) | 18 studs/s | 73949451147517 |

`Client/Sprint.local.luau` plays it over the run from `ReplicatedStorage.LandingAnimations`, faster as the player does. It uses
the gait solver of the run. The pose of somebody out of breath is in that script (`FOLD`), on top of `Player_Idle`.

## Waking in the Box

| Animation | When | Length | Asset id |
|---|---|---:|---|
| `Player_Wake` | The first 13.4 s of the ride: out cold, a hand against the lights, sitting, one knee, up | 13.4 s | 109338276275234 |

`Client/Box.local.luau` plays it from `ReplicatedStorage.BoxAnimations`, always at the second of the ride, so it fits what the
player sees and everybody in the cage sees the same. The keys in `src/Player_Wake.py` are in seconds of the ride: when `LOOKS`
in that script changes, change them too. Arms and legs are lifted by themselves where they would go into the floor.

## Work

The tasks of the professions, as loops played while a prompt is held:

| Animation | Work | Asset id |
|---|---|---|
| `Work_Chop` | Splitting firewood, axe in both hands | 108334047723269 |
| `Work_Saw` | Sawing planks | 85058278851535 |
| `Work_Hammer` | Nailing planks and rails | 75088785524562 |
| `Work_Harvest` | Pulling up vegetables | 120766099858000 |
| `Work_Pick` | Berries and herbs | 78179151144931 |
| `Work_Stir` | The stew | 91978773779031 |
| `Work_Grind` | Medicine, with the pestle | 115292563163331 |
| `Work_Draw` | The map of the maze | 124938302417580 |
| `Work_Eat` | A bowl of stew | 70692405549013 |
| `Work_Treat` | Bandaging somebody else | 81888635341613 |
| `Work_Lift` | A log out of the pile | 92579065061522 |
| `Work_Lean` | Pouring, filling a bucket, storing | 115268733256661 |

- The `Animation` objects are in `ReplicatedStorage.WorkAnimations`, in the place file.
- `Shared/Works.luau` ties each work to its animation, its tool, where to stand and its sounds. The tools are built in `Shared/Props.luau`.
- The strikes are markers inside the animations. `Client/Working.local.luau` plays the sounds and the chips from them, so they land with the blow.
- `src/_work.py` and `src/_pick.py` hold what the works share; rebuild them like the others.
