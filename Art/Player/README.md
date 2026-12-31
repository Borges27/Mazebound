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
