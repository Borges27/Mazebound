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
