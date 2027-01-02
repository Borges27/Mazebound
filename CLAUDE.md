# MAZEBOUND — Game Design Document

## 1. Game Overview

**MAZEBOUND** is a multiplayer Roblox survival and social roleplay game inspired by the first Maze Runner movie.

Players live together in a settlement known as **The Glade**, surrounded by a mysterious maze filled with dangerous creatures called Grievers.

Every player receives a randomly assigned profession and contributes to the survival of the community. Players must cooperate, explore the maze, gather resources, discover its secrets and eventually escape.

The game combines:
- Multiplayer survival.
- Social interaction and roleplay.
- Profession-based gameplay.
- Leadership and decision-making.
- Exploration and combat.
- Resource management.
- Cooperative objectives.
- A structured story that unfolds during each session.

The main objective is to survive the Glade, discover how to escape the maze and make it through the final escape.

### World Layout

- **The Glade** is a square, open area in the center of the map where the players live. All settlement buildings are inside it.
- **The Maze** surrounds the Glade on all four sides. Each side of the Glade has one gate. The south gate opens in the morning and closes at sunset; the other three only open for the Invasion.
- **The Box** is the lift in the middle of the Glade. Every morning it brings supplies and Greenies, until one day it does not come. See section 2.
- **The exit** is a door in the outer part of the maze. It is the only way out, and it needs the Maze Key.
- **The maze changes every night.** Some of its eight sectors change their layout, so routes that Runners know can close and new ones can open. See section 19.

### Core Design Principles

1. Every profession must have a meaningful purpose.
2. Players should depend on each other.
3. Leadership decisions must have real consequences.
4. Death and infection should be meaningful.
5. The story advances through what players discover, never because a number of days has passed.
6. A failed attempt delays the community but never erases what it learned.
7. The game should encourage teamwork rather than individual progression alone.

---

## 2. Session Structure

A standard session should accommodate approximately **20 players**.

A session is a campaign of its own: the community starts from zero and the session ends with the escape or with the fall of the Glade. Nothing in the world is kept for the next session. What players keep is their reputation and their cosmetics.

| Part | Moment | What happens | Duration |
|---|---|---|---:|
| The Arrival | First morning | Professions are assigned and the south gate opens for the first time. | 2 min |
| The Days | Day and night, repeated | The community survives while Runners look for a way out. | 8 min each |
| The Nightfall | Sunset of the day the key is used | Everyone prepares for the night. | 2 min |
| The Invasion | That night | All four gates are open and Grievers attack. | 5 min |
| The Escape | Dawn | The survivors cross the maze together and leave through the exit. | 5 min |

**There is no fixed number of days.** Nobody knows when, or if, the community will escape. With three to five days a session takes about 35 to 55 minutes. All durations are initial values to be tested.

### The Days

Each day lasts about 6 minutes and each night about 2.

- **Day:** the south gate is open. Runners explore and investigate; the other professions produce, build, treat and prepare.
- **Sunset:** the siren sounds and the gate closes. Whoever is still in the maze is shut out until morning, alive but in danger.
- **Night:** some sectors of the maze change (section 19). The Glade is protected from the Grievers, but it is cold: it is time to rest, treat people, study the clues and prepare the next day.

Two things advance side by side and do not depend on each other:

- **Survival:** food, firewood, buildings, injuries and infections. It repeats every day.
- **The investigation:** the clues, the Alpha Griever, the key and the exit (section 10). It only advances when players discover something.

Everything carries over from one day to the next: resources, buildings, injuries, infections, maps and clues.

### The Box

- Every morning the Box brings supplies and the new Greenies: players who have just joined, and players who died (section 8.3).
- One morning the Box does not come, and it never comes back. The day is drawn when the session starts, between the 5th and the 7th morning (initial values). Players are never told which day it is, not even that it will happen.
- From then on there are no more supplies, nobody else arrives and the dead do not return. The nights get colder and frost destroys the Gardens (section 20), so the community lives on what it stored.

This is what keeps a session from going on forever. It adds pressure, but it never starts the Invasion and it never ends the session by itself.

#### The Ride

The Box is an iron cage in a deep concrete shaft, under a steel hatch in the middle of the Glade. It takes 27 seconds to come up.

| Seconds | What the newcomers live |
|---|---|
| 0-4 | They wake on the floor in the dark. Blurred lights go by |
| 4-10 | They look up the shaft, and the lights pass faster and faster |
| 10-15 | They stand and look round the cage, at each other and at the supplies |
| 15-18 | The alarm: red light, sparks and shaking, until it brakes |
| 18-21 | It stops. Dark and silence |
| 21-25 | The hatch opens and the daylight comes in |
| 25-27 | The cage rises into the Glade, its gates open and they can move, with no cut |

- Everybody in the cage sees the others lying on the floor, coming to and getting up, at the same time as themselves.
- This is seen through the player's own eyes on their first arrival of the session, and it can be skipped. On later arrivals the camera stays behind the player.
- When the ride ends, or is skipped, the screen tells the player their profession and what it is for. The task board appears after it.
- On the first morning everybody comes up together, once their games have loaded. Whoever joins later that morning comes up alone.
- On the other mornings the whole Glade hears it coming and sees the hatch open. The supplies are in the stores when it arrives.
- The cage stays up at least 20 seconds. When nobody is in it, it goes down empty and the hatch shuts.
- On the morning it does not come, nothing is heard and the hatch stays shut.

The seconds and speeds are in `Shared/Ride.luau`.

### How a Session Ends

- **Escape:** The Escape ends when every living player is out or when its time runs out. Players who got out win.
- **Fall of the Glade:** the session is lost as soon as no player is left alive.

The Invasion is never triggered by time. It only happens after the key is used.

### Time of Day

The Arrival is in the morning. Each of The Days goes from morning through sunset to night. The Nightfall is at sunset, The Invasion is in the dark and The Escape begins at first light.

`Server/Session.server.luau` runs the session and `Server/Box.luau` brings people and supplies. What opens the exit has to set the attribute `KeyUsed` of workspace to true: that day then ends with The Nightfall. Still missing: the lobby (a session starts with the first player), and the key itself.

---

## 3. Player Distribution

The intended maximum lobby size is 20 players.

Initial proposed distribution:

| Position / Profession | Players |
|---|---:|
| Leader | 1 |
| Second-in-Command | 1 |
| Keepers | 3 |
| Runners | 5 |
| Builders | 2 |
| Farmers | 2 |
| Medics | 2 |
| Cooks | 2 |
| Maintainers | 2 |
| **Total** | **20** |

The number of players assigned to each profession should be configurable.

This is the distribution of a full lobby. Smaller lobbies follow the rules in "Smaller Lobbies" below.

### Smaller Lobbies

A session must be completable with any lobby from 6 to 20 players. All numbers in this section are initial values.

**Starting.** The session starts when the lobby is full, or when the lobby countdown ends with at least 6 players. With fewer than 6, the lobby keeps waiting. If players leave after the start, the session continues.

**Slot order.** Slots open in a fixed order, so the most necessary work is always covered first. A lobby of N players uses the first N slots, and which player gets which slot is still random.

| Slot | Position | Slot | Position |
|---:|---|---:|---|
| 1 | Runner | 11 | Runner |
| 2 | Medic | 12 | Farmer |
| 3 | Builder | 13 | Cook |
| 4 | Farmer | 14 | Maintainer |
| 5 | Runner | 15 | Runner |
| 6 | Runner | 16 | Leader |
| 7 | Cook | 17 | Second-in-Command |
| 8 | Maintainer | 18 | Keeper |
| 9 | Medic | 19 | Keeper |
| 10 | Builder | 20 | Keeper |

Resulting distributions:

| Players | Runners | Medics | Builders | Farmers | Cooks | Maintainers | Leadership |
|---:|---:|---:|---:|---:|---:|---:|---|
| 6 | 3 | 1 | 1 | 1 | 0 | 0 | Titles |
| 8 | 3 | 1 | 1 | 1 | 1 | 1 | Titles |
| 10 | 3 | 2 | 2 | 1 | 1 | 1 | Titles |
| 12 | 4 | 2 | 2 | 2 | 1 | 1 | Titles |
| 15 | 5 | 2 | 2 | 2 | 2 | 2 | Titles |
| 20 | 5 | 2 | 2 | 2 | 2 | 2 | 5 dedicated |

**Leadership.** There is always a Leader and a Second-in-Command. When the lobby is too small for their dedicated slots, the position is a title held by a player who also has a profession. A Runner cannot hold either title, because the Leader is needed in the Glade. Keepers only exist when their slots are filled; without them, the Second-in-Command distributes the tasks.

**Covering an empty profession.** No objective may depend on a profession that nobody has. A profession is empty when it has no living, active player: the slot never opened, or the player died, left or has been inactive for 2 minutes. Its work then passes to another profession, with the same tools, tasks and speed:

| Empty profession | Covered by |
|---|---|
| Cook | Farmer |
| Farmer | Cook |
| Maintainer | Builder |
| Builder | Maintainer |
| Medic | Farmer |
| Runner | A volunteer named by the Leader |

- If the covering profession is also empty, any player can do the work at half speed.
- While a profession has an active player, its work stays exclusive to it, so players still depend on each other.
- If no Runner is left, the Leader has 20 seconds to name one. After that, the game picks a random living player, avoiding the Leader and the Second-in-Command when possible.
- Whoever covers the Medic can carry the Revival Kit and join a rescue mission as its Medic.
- The affected players are told what they now cover, and the tasks appear on their board.

**Scaling.** Fewer players must mean less work and less danger, not the same session with fewer hands.

| What scales | 6-9 players | 10-14 players | 15-20 players |
|---|---:|---:|---:|
| Task amounts and construction costs | 50% | 75% | 100% |
| Grievers in the Invasion | 3 | 5 | 8 |
| Antidotes hidden in the maze | 1 | 1 | 2 |

- The band is recalculated every morning and at The Nightfall from the living, active players. The number of antidotes is set once, when the session starts.
- The Alpha has no health to scale. What changes is how long a snare holds it, by the number of players in the arena (section 7).
- All four gates are still open during the Invasion. Only the number of Grievers changes.

**Late arrivals.** Players who join during a session are spectators until the next morning, when the Box brings them as Greenies. They take the first unoccupied slot in the slot order. Once the Box has stopped coming, or the key has been used, they are spectators until the next session. Leaving and joining again does not change anything: a dead player follows the rules of section 8.3.

### Random Profession Assignment

Professions are assigned randomly when the session begins.

Each profession has a fixed number of available slots. Players are distributed according to those quotas.

The assignment system should consider:
- Available profession slots.
- Players who have purchased Runner priority.
- Player reputation.
- Random selection.

### Runner Priority

Being a Runner is expected to be one of the most desirable professions.

A possible monetization system allows players to spend Robux before the session starts to receive priority when Runner positions are assigned.

If there are more priority buyers than available Runner positions, the positions should be randomly distributed among those buyers.

Purchasing priority should not guarantee a Runner position when there are insufficient slots.

This system must not allow players to purchase Runner priority after the session has started.

### Reputation System

Players can earn reputation through positive contributions to the community.

Possible reputation sources:
- Completing profession tasks.
- Helping other players.
- Surviving maze expeditions.
- Discovering new areas.
- Saving injured players.
- Participating in important objectives.

Reputation can increase a player's probability of becoming a Runner in future sessions.

Illustrative reputation thresholds:

| Reputation | Effect |
|---|---|
| 0 | Normal selection probability |
| 100 | Increased Runner probability |
| 250 | Significantly increased probability |
| 500 | High selection priority |

These thresholds and probability values are not finalized.

Reputation must be earned through gameplay and should not be directly purchasable.

The system should prevent players from repeatedly being assigned undesirable professions without a reasonable opportunity to become Runners.

---

## 4. Professions

There are six main professions.

Leadership positions are separate from regular professions.

### 4.1 Runner

Runners are responsible for exploring the maze.

They are the only profession specifically dedicated to discovering the maze's secrets and finding a way out.

Responsibilities:
- Enter the maze through the open gate.
- Explore corridors and discover new areas.
- Map maze sections.
- Search for clues about the Alpha Griever, and for shortcuts.
- Recover useful objects and resources.
- Investigate unusual locations.
- Return to the Glade before the gate closes at sunset.
- Find antidotes and bring them back to the Glade.
- Participate in special expeditions.
- Fight and survive encounters with Grievers.

Potential gameplay mechanics:
- Individual and shared maps (section 19).
- Sprinting, limited by stamina: 24 studs per second instead of the normal 16 (initial value). Only Runners, and whoever covers them, can sprint. Without it there is no time to reach the arena, fight and return in one day.
- Maze exploration progression.
- Griever encounters.
- Special expedition objectives.
- Discoverable shortcuts and secrets.

Runners are particularly important during the main story progression.

#### Sprinting

All numbers are initial values. They are in `Shared/Stamina.luau`, and `Server/Sprint.server.luau` decides who sprints.

- Hold Shift, press the left stick, or tap the Run button on a phone.
- A full sprint lasts 14 seconds, about 335 studs. It all comes back in 14 seconds standing still, or 22 walking.
- Whoever runs out is winded, and cannot sprint again until about a third is back.
- Nobody sprints with something in their hands, nor from the Symptoms stage of an infection on. An injured player sprints, but slower.
- Hunger and cold tire faster and make the recovery slower by the same amount. Together they multiply:

| State | Tires faster by |
|---|---:|
| Hungry / Weak | 1.3 / 1.6 times |
| Cold / Very Cold / Freezing | 1.2 / 1.4 / 1.7 times |

- A Griever runs at 28 studs per second, so a sprint buys time but never outruns it in a straight line.
- Tired players pant, and others near them can hear it. Winded ones fold over with their hands on their thighs.

### 4.2 Builder

Builders maintain and expand the Glade's infrastructure.

Responsibilities:
- Construct buildings.
- Repair damaged structures.
- Build barricades and defensive structures.
- Improve existing facilities.
- Construct beds and accommodation.
- Build tools and equipment.
- Repair walls and gates.
- Build the snares used against the Alpha Griever.
- Prepare defensive structures before the Griever invasion.

Possible resources:
- Wood.
- Metal.
- Fabric.

Some important construction projects may require authorization from the Leader.

### 4.3 Farmer

Farmers are responsible for food production and animal care.

Responsibilities:
- Plant crops.
- Water plants.
- Harvest food.
- Manage farmland.
- Care for animals.
- Collect animal products.
- Maintain food supplies.
- Transport ingredients to the kitchen.

Potential gameplay mechanics:
- Crop growth cycles.
- Farming resources.
- Animal maintenance.
- Food production.
- Shared food storage.

### 4.4 Medic

Medics are responsible for treating injured and infected players.

Responsibilities:
- Treat injuries.
- Prepare medicines.
- Collect medicinal plants.
- Monitor infected players.
- Slow down infections and reinforce the ropes of infected players.
- Keep and administer the antidote.
- Prepare medical kits.
- Manage the infirmary.
- Participate in rescue missions.

Medics are particularly important when a Runner gets stung by a Griever.

### 4.5 Cook

Cooks are responsible for preparing food for the community.

Responsibilities:
- Prepare meals.
- Collect ingredients.
- Cook recipes.
- Distribute food.
- Maintain the kitchen.
- Prepare food supplies for expeditions.
- Prepare rations before the final escape.

Food may influence:
- Stamina.
- Energy.
- Recovery.
- Physical resistance.

### 4.6 Maintainer

Maintainers handle general maintenance and logistical tasks.

Responsibilities:
- Clean the Glade.
- Repair equipment.
- Collect rubbish.
- Organize storage.
- Transport materials.
- Maintain facilities.
- Repair Runner equipment.
- Assist other professions when necessary.

This profession combines general maintenance, cleaning and logistical work.

---

## 5. Leadership System

Leadership positions are separate from professions.

The leadership structure consists of:

1. Leader.
2. Second-in-Command.
3. Keepers.
4. Regular Gladers.
5. Greenies.

### 5.1 Leader

The Leader is the highest authority in the Glade.

This position must have meaningful gameplay responsibilities and real decision-making power.

Responsibilities:
- Coordinate the community.
- Manage important decisions.
- Authorize special expeditions.
- Decide how to handle infected players, and who receives the antidote when there is not enough.
- Decide how the Runners split their effort between the main objective, antidotes and rescues.
- Choose the day on which the Maze Key is used.
- Decide who eats first when there are not enough meals.
- Authorize rescue missions.
- Manage emergencies.
- Set community priorities.
- Coordinate the final escape.

The Leader should have the authority to make decisions that affect the entire session.

For example, when a Runner becomes infected, the Leader decides what happens to that player.

### 5.2 Second-in-Command

The Second-in-Command assists the Leader.

Responsibilities:
- Help coordinate the community.
- Support important decisions.
- Supervise the Keepers.
- Take over leadership if the Leader is absent or incapacitated.

### 5.3 Keepers

Keepers supervise departments and coordinate their respective professions.

Responsibilities:
- Distribute tasks.
- Supervise department activities.
- Organize work shifts.
- Report problems to the Leader.
- Coordinate resources and priorities.

There are three Keepers in the proposed 20-player distribution. Lobbies with fewer than 18 players have none.

They do not necessarily need to correspond one-to-one with every profession.

### 5.4 Leadership Selection

The Leader and the Second-in-Command are chosen at random when the session begins, together with the professions.

- With 16 or more players, the Leader is one of the random slots. With 17 or more, so is the Second-in-Command.
- In smaller lobbies, the titles are drawn among the players who are not Runners.
- If the Leader dies, leaves or is inactive for 2 minutes, the Second-in-Command takes over and a new Second-in-Command is drawn the same way.

The order in which players joined, reputation and purchases have no influence on this.

### 5.5 Removing the Leader

Players can call a meeting to remove the Leader. It never happens by itself. All numbers are initial values.

1. The meeting is called at a fixed place in the middle of the Glade. Several players must press the button there within 10 seconds of each other: 2 players in lobbies of 6 to 9, and 3 in lobbies of 10 or more. One player alone can never call it.
2. All living players vote for 20 seconds, wherever they are, including Runners in the maze.
3. If more than half of the living players vote to remove the Leader, the Second-in-Command becomes the Leader and a new Second-in-Command is drawn. Not voting counts as keeping the Leader.
4. The removed Leader stays in the session but cannot hold a leadership position again. If they had no profession, they join the one with the fewest living players.

- There can be one meeting per day, whatever the result. The Nightfall belongs to the day it ends.
- Meetings can be called during The Days and The Nightfall. They cannot be called during The Invasion or The Escape.

---

## 6. Task System

Each profession should have access to a task board.

Tasks are divided into three categories:

### Daily Tasks
Regular activities that help maintain the Glade.

Examples:
- Collect resources.
- Prepare food.
- Repair structures.
- Harvest crops.
- Treat injured players.

### Department Tasks
Objectives specific to a profession.

Examples:
- Build a new structure.
- Discover a new maze section.
- Prepare medical supplies.
- Produce a certain amount of food.

### Emergency Tasks
Urgent objectives that appear when the community faces a problem.

Examples:
- Repair a damaged gate.
- Treat an infected Runner.
- Defend the Glade.
- Transport supplies.
- Prepare for a rescue mission.

Tasks should encourage cooperation between professions.

For example, Builders may need materials collected by Maintainers, while Cooks depend on Farmers for ingredients.

---

## 7. Grievers

Grievers are the main hostile creatures inside the maze.

They represent a serious threat to Runners and should make maze exploration dangerous.

### Griever Attacks

When a Griever attacks a Runner, several outcomes are possible:

- The Runner escapes.
- The Runner gets injured.
- The Runner gets stung and infected.
- The Runner dies instantly.

An initial proposed probability distribution for an attack was:

| Outcome | Probability |
|---|---:|
| Escape | 55% |
| Stung | 35% |
| Instant Death | 10% |

These are preliminary balancing values and must be tested.

The probability system should be balanced around the difficulty of encounters and the number of Grievers present.

### Alpha Griever

The Alpha Griever is a special and significantly more dangerous Griever.

It carries a strange device. Nobody knows at first that the creature exists, that it carries anything, or that the device is the **Maze Key**.

Characteristics:
- Larger than regular Grievers, but at most 25% larger: a regular one is 28 studs wide and the corridors are 40.
- Weapons only distract it. They never defeat it.
- It uses the same attacks as the other Grievers, and they are more dangerous.
- It sleeps in one of the three sectors around the arena: north, north-east or east. From farther away it could not be lured to the arena within a day.
- At night it roams the whole maze and returns to the same sector, so its tracks can appear in all eight.
- It only moves to another of the three sectors after a failed confrontation.
- It never appears because of the time or the day. Players have to find it.

#### The Arena

The arena is the one open area of the maze, in the north-east, and it never moves. In it there is a passage, open at both ends, between two heavy walls that close on each other. They are worked by two cranks that stand apart, outside the passage, and only close while both cranks are turned at the same time. Afterwards they open again.

The cranks work by day only. From sunset to dawn they are locked, because the same machinery is moving the walls of the maze. The key is won by day: whoever is shut out at night only has to survive until morning.

#### The Snares

- A snare is a steel cable anchored to the ground. It costs 2 metal and 1 fabric, and only Builders, or whoever covers them, can make one.
- Each attempt needs one, so the community should prepare two: one is a spare.
- Each person carries one snare and cannot sprint with it. Snares are best taken to the arena the day before the fight. They stay there, even when the maze changes.
- Each snare works once.

#### The Confrontation

1. **Find.** The clues tell which sector it is in (section 10).
2. **Prepare.** Builders make the snares and Runners set them in the passage of the arena.
3. **Lure.** One Runner lets the Alpha see them and runs to the arena, through the passage and out of the other end.
4. **Hold.** The Alpha follows, steps on a snare and is held between the two walls for a few seconds.
5. **Crush.** Two players turn the cranks together and the walls close on it. Once is enough to kill it.

If the walls do not close in time, the Alpha breaks free and that snare is spent. The group can lure it onto another one.

| Players in the arena | A snare holds it for |
|---|---:|
| 2-3 | 15 s |
| 4-5 | 10 s |
| 6 or more | 8 s |

- Two players are enough: while the Alpha is held, the one who lured it turns the second crank.
- It does not require every Runner. Others can look for antidotes or keep the way back open.
- The fight fails when nobody is left in the arena able to fight, when everyone leaves, or when the sun sets. The Alpha then moves to another of its three sectors. Used snares are lost, but unused ones stay.

All numbers are initial values. In a simulation of the layouts, walking from the south gate to the arena took about 2:15 to 2:30 each way, out of a 6-minute day.

---

## 8. Injuries, Infection and Death

It is important to distinguish between three different player states.

They must never be treated as interchangeable.

### 8.1 Injured

A player is injured when they take damage without being stung by a Griever.

Characteristics:
- The player survives the encounter.
- They can return to the Glade.
- Medics can treat them normally.
- No special Leader decision is required.

### 8.2 Stung / Infected

A player becomes infected after being stung by a Griever.

The player must reach the infirmary, walking or carried by another player.

- If they do not get back before the gate closes, they are shut out for the night like everyone else, and the infection keeps advancing.
- If they lose control in the maze, the NPC stays there.

Characteristics:
- The player is isolated in quarantine, in an infirmary bed.
- Medics monitor their condition.
- The infection progresses with the nights, not with a clock.
- The Leader must decide what happens to them.

#### Progression

The infection advances one stage at each dawn:

| Moment | Stage |
|---|---|
| Day of the sting | Infection |
| 1st dawn after it | Symptoms |
| 2nd dawn | Critical |
| 3rd dawn | Outcome |

The Invasion counts as a night, so the infection also advances at the dawn of The Escape.

- An antidote cures the player at any stage before the outcome.
- Medics can hold an infection at its current stage for one night, once per player.
- At the outcome, an untreated player has a 10% chance to recover. Otherwise they lose control (see "Losing Control").

`Server/PlayerCondition.luau` follows this table. Quarantine, holding an infection and the NPC are not built yet: a player whose infection reaches the outcome simply dies and never returns.

#### In the Infirmary

- **First stage:** the player is free inside the infirmary and helps the Medics with simple tasks.
- **From Symptoms on:** the player is tied to the bed, because they may turn against the others. They can still talk to visitors.
- **During The Escape** nobody is tied: infected players walk with the group.
- Ropes delay the danger, they do not remove it. If the player loses control, the ropes hold for 60 seconds, or 120 if a Medic reinforced them. These are initial values.

#### Losing Control

The player dies and becomes a spectator. From that moment their character is an NPC controlled by the game, never by the player.

- The change is visible: the body shakes, the player loses the controls little by little and sees the character get up without them. Only then do they become a spectator.
- The NPC keeps the player's face, clothes and name.
- It breaks free of the ropes, chases the nearest player and hits them.
- It injures but never infects.
- Two or three players together can defeat it. After that it cannot be cured or revived.
- If an infected player leaves the session, their character stays and follows the same rules.

This is what makes waiting a risk for everyone, and what gives the Leader a reason to consider an execution.

#### The Antidote

The antidote is the only certain cure. It is hidden in the maze and it is rare: 1 in lobbies of up to 14 players, 2 in larger ones.

- Only Runners find antidotes, or whoever covers for them. They can be picked up at any time, even when nobody is infected.
- An antidote only counts once it reaches the infirmary, where it can be stored for later. Using it now or keeping it is a real choice.
- If the carrier dies, the antidote stays with the body and can be recovered.
- An antidote that was not found, or was lost, is hidden somewhere else after the maze changes. It can also be found during The Escape.
- A Medic, or whoever covers the Medic, administers it. During The Escape this can be done in the maze.
- If there are more infected players than antidotes, the Leader decides who is cured.
- Antidotes cannot be bought with Robux.

#### Leader Decisions

The Leader has three possible decisions, and can change them until the outcome:

**Search for the Cure**
- The Runners receive the objective of bringing an antidote. If one is already stored, the Medics administer it.
- Time spent searching is time not spent on the investigation.

**Wait**
- The player stays in quarantine and the Medics try to slow the infection.
- It takes nothing from the Runners, but the infection may reach its outcome.

**Execute**
- Possible at any stage of the infection.
- The Leader announces it and a bell rings. The execution happens 30 seconds later, and the Leader can cancel it until then.
- If players call a meeting to remove the Leader in that time, the execution waits for the result. If the Leader is removed, it is cancelled.
- The infected player is eliminated.
- This is a permanent decision.
- The player cannot be recovered through a rescue mission.

A decision timer prevents the session from becoming blocked. If the Leader does not respond, the decision is to wait.

### 8.3 Dead

A player can die during an expedition or as a consequence of terminal infection.

Characteristics:
- The player's body remains in the maze if they die there.
- The player enters spectator mode.
- A rescue mission may be authorized by the Leader.
- The body is recoverable until the gate closes at sunset. After that the maze changes and it is lost.

Death caused by execution is permanent.

Bodies that are destroyed or become unrecoverable cannot be revived.

#### Returning with the Box

A dead player who was not revived comes back with the Box the next morning, as a Greenie.

- They return without their profession or leadership position, and cannot hold a leadership position again.
- They help any profession at half speed. The Leader can name them to cover an empty Runner slot.
- Executed players and players who lost control never return.
- When the Box stops coming, nobody returns. From then on a rescue mission is the only way to save a dead player.

---

## 9. Rescue Missions

When a Runner dies inside the maze, the Leader may authorize a rescue mission.

The objective is to recover the player's body and potentially bring them back to life.

### Rescue Mission Structure

1. A Runner dies inside the maze.
2. The Leader receives information about the death.
3. The Leader decides whether to authorize a rescue mission.
4. Runners and at least one Medic, or whoever covers the Medic, enter the maze.
5. The team searches for the body.
6. If the body is recoverable, the Medic may attempt a revival.
7. The team must safely return to the Glade.

### Revival Mechanics

A Medic can carry a special **Revival Kit**.

The kit allows the Medic to attempt to revive a recovered body.

Conditions:
- The body must still be recoverable.
- The body must not have been destroyed.
- The death must not have resulted from execution.
- The rescue must happen before the gate closes that day.

The probability of successful revival remains undecided.

### Rescue Mission Consequences

Rescue missions should involve meaningful risks.

For example:
- The Glade temporarily loses a Medic.
- Runners are exposed to additional danger.
- Resources may be consumed.
- The team risks further casualties.

A revived player is back at once and keeps their profession and position. Without a rescue they only return the next morning as a Greenie, or never, if the Box no longer comes. The Leader must decide whether that is worth the risk.

Directly selling revives for Robux is not currently the preferred approach. Cooperative rescue missions are considered more appropriate for the game's survival atmosphere.

---

## 10. Main Storyline

The main story is structured around discovering how to leave: following the clues, finding the Alpha Griever, understanding the device it carries, opening the exit, surviving one last night and escaping together.

The story is inspired by the first Maze Runner movie, but specific gameplay events and explanations can be original to MAZEBOUND.

### The Arrival

Players arrive at the Glade with the Box.

- Players receive their professions at random.
- Leadership positions are assigned.
- Players become familiar with the settlement.
- The south gate opens for the first time at the end.

### The Investigation

It happens during The Days. Each step depends on what players do, never on the day.

**1. Exploration.** Runners discover and map the maze. Nobody knows yet that there is anything to look for besides a way out.

**2. Clues.** Runners find signs that something different lives in the maze. Each kind tells something else:

| Clue | What it reveals |
|---|---|
| Footprints | Which way it went |
| Marks high on the walls | It is larger than the others, and it climbs |
| Body of an earlier Glader, with a drawing | Where the arena is and how its walls work |
| Torn piece of metal | It carries a machine on its body |

- While the Alpha has not been located, there are three new clues every day, and one of them is always in a sector near the south gate (south, south-east or south-west). Players may miss them, but no day is empty because of bad luck.
- Whatever its kind, every clue also points towards the sector where the Alpha sleeps.
- Clues are taken or sketched, and shown in the Map Room. They are never lost, even when the maze changes: if the Runner who has one dies or leaves before showing it, it is back where it was. Clues nobody found stay in the maze.
- The one near the gate is 4 to 13 cells from it on foot, and the others up to 32. The drawing of the earlier Glader is found only once; it also marks the arena on the map.

**3. Investigation.** Each clue draws a line of direction on the map in the Map Room. Three lines (initial value) cross in the sector of the Alpha, and it is the players who read it: the game does not announce it. They learn the sector, not the exact position. If the Alpha moves after a failed confrontation, one new clue is enough to find it again.

`Server/Clues.luau` places the clues and `Server/GladeWork.server.luau` draws their lines. In a test of 60 sessions, the three lines of the first day crossed inside the right sector in 59. Still missing: the Alpha itself, and the new clue after it moves.

**4. The Alpha Griever.** The community prepares and confronts it (section 7).

**5. The Key.** The Alpha leaves a strange device behind.
- Players are not told what it is. It has an unusual shape and a number engraved on it: 7, the sector of the exit.
- The same numbers are painted on the walls of each sector and written on the map in the Map Room (section 19.5), so players work out by themselves where to look. The lock of the exit has a socket of the same shape.
- There is one Alpha, one key and one exit, not one for each sector.
- It is carried strapped to the back, where everyone can see who has it. The hands stay free and the carrier sprints as usual.
- If the carrier dies, the device stays with the body. If it is still in the maze when the maze changes, a new clue leads to it.

**6. The decision.** Once the device is in the Map Room, the Leader chooses to use it that day or the next one, so the community can prepare. If the Leader does not decide, Runners can use it without an order from the following morning on.

**7. The exit.** Runners take the key to the exit. It does not open at once: it starts an old mechanism that needs the whole night to open the door, so nobody can leave before dawn. The same mechanism unlocks the gates of the Glade and wakes the Grievers. That day ends with The Nightfall.

### The Nightfall

The siren sounds, but this time the south gate does not close.

- Runners return to the Glade.
- Reinforce barricades and block entrances.
- Treat the injured and decide about the infected.
- Distribute food, firewood and tools.
- The Leader assigns positions for the night.

### The Invasion

The other three gates open, so all four are open and Grievers enter the Glade. Once the key has been used, this cannot be prevented.

#### Profession Responsibilities During the Invasion

| Profession | Responsibility |
|---|---|
| Runners | Distract Grievers and rescue trapped players. |
| Builders | Reinforce barricades and block entrances. |
| Farmers | Transport food and supplies. |
| Medics | Treat injured players and assist infected players. |
| Cooks | Prepare food and emergency rations. |
| Maintainers | Repair defenses and transport resources. |
| Leader | Coordinate the defense and make important decisions. |

The objective is to survive until dawn, when the Grievers retreat into the maze. The defenses decide how many people and supplies are lost, not whether the night ends.

### The Escape

**Objective:** cross the maze together and leave through the exit that the Runners activated.

This must be a playable cooperative sequence, not simply a cutscene. The group starts with the injuries, losses and supplies that the night left them.

Possible responsibilities:
- Runners lead the group.
- Builders help overcome obstacles.
- Medics accompany injured players.
- Other professions transport supplies.
- The Leader coordinates the group.

The escape should include:
- Environmental obstacles.
- Griever encounters.
- Teamwork challenges.
- Possible alternative routes.
- Decisions that affect survival.

### The End

Players who successfully escape receive their rewards.

Players who died after the key was used remain spectators until the session ends.

The server then resets and prepares for a new session.

---

## 11. Monetization Philosophy

The game may use Robux purchases to support development and provide optional benefits.

The Runner priority system is the main monetization concept currently discussed.

However, purchases should not undermine the survival and cooperative nature of the game.

Potential cosmetic purchases:
- Profession uniforms.
- Medical kit appearances.
- Character cosmetics.
- Animations.
- Other visual customization.

Directly selling revives is not currently the preferred direction.

Reputation must remain earnable through normal gameplay.

---

## 12. Important Design Rules

These rules should be respected when implementing systems.

1. Injured, Stung and Dead are three distinct states.
2. Being stung does not automatically mean death.
3. Only the Leader can make the designated final decision regarding infected players.
4. The Second-in-Command takes over when the Leader is unavailable.
5. Keepers supervise departments rather than replacing the Leader.
6. The south gate opens by day and closes at sunset, except on the evening after the key is used. That night the other three open as well, and the Invasion cannot be prevented.
7. No decision can block the story, and no failure erases the investigation. The Invasion and the escape never happen because of time.
8. Rescue missions require authorization and involve real risks.
9. Execution deaths cannot be reversed.
10. Professions must have meaningful tasks and responsibilities.
11. The game should encourage cooperation between departments.
12. A session has no fixed number of days. The Box stopping is what keeps it from going on forever.
13. A session must be completable with 6 to 20 players, and no objective may depend on an empty profession.
14. The antidote is rare, found only in the maze and never sold.

---

## 13. Unresolved Design Decisions

The following points still need to be discussed and finalized.

- [ ] Lobby countdown duration.
- [ ] Tested scaling values for smaller lobbies.
- [ ] Exact probability values for Runner reputation.
- [ ] Robux price and implementation of Runner priority.
- [ ] Tested number of maze sectors that change each night.
- [ ] Exact Griever attack probabilities.
- [ ] Tested number of antidotes and chance to recover without one.
- [ ] Whether slowing an infection consumes specific resources.
- [ ] Health and damage of a player who lost control.
- [ ] Tested length of a day and a night, and on which mornings the Box can stop coming.
- [ ] Tested values for food, firewood and hunger.
- [ ] Tested number of clues per day, and how many are needed to locate the Alpha.
- [ ] Whether a persistent world, kept between sessions, is worth adding later. The game is built around separate sessions for now.
- [ ] Tested values for the Alpha fight: how long snares hold, how long the cranks take, how dangerous its attacks are and whether one blow makes it too short.
- [ ] Tested values for sprint speed and stamina.
- [ ] Revival Kit mechanics and success probability.
- [ ] Whether the body can be recovered in every death scenario.
- [ ] Final escape mechanics and possible failure conditions.
- [ ] Rewards for successful escape.

---

## 14. Development Priorities

The game should be developed in stages.

Suggested initial implementation order:

1. Core multiplayer session: repeated days, the Box, the end of a session and player distribution.
2. Profession assignment system.
3. Glade environment and basic interactions.
4. Profession tasks and resource systems.
5. Leadership and permissions.
6. Maze generation or maze layout.
7. Runner exploration and mapping.
8. Griever AI and combat.
9. Injuries, infection and death.
10. Infirmary and medical systems.
11. Rescue missions.
12. Clues, Alpha Griever, Maze Key and the exit.
13. The Nightfall and The Invasion.
14. The Escape.
15. Rewards, progression and monetization.

The initial goal should be a functional playable session before implementing every advanced system.

**MAZEBOUND's central gameplay loop is built around a community that must cooperate to survive, explore the maze, confront its dangers and ultimately escape together.**

---

## 15. Glade Buildings and Construction System

The Glade should begin with a basic, functional infrastructure already built.

The preferred design is a **hybrid construction system**: essential buildings are pre-built, while players can construct additional structures and improve existing ones.

This approach reflects the story: the Glade has existed for a long time, and previous inhabitants have already established the essential facilities. It also allows players to start participating in the session immediately instead of spending the opening minutes building the entire settlement.

### 15.1 Pre-built Infrastructure

The following facilities should already exist when a session begins:

- Infirmary.
- Kitchen and dining area.
- Shared storage or warehouse.
- Runner barracks.
- Basic cabins or shared accommodation.
- Farming areas and animal facilities.
- Other essential community facilities.

The exact placement and size of these buildings should be adapted to the existing square Glade layout.

### 15.2 Player-built Structures

Players, especially Builders, can construct new structures and improve the settlement.

Possible constructions:

- Additional houses and shelters.
- Beds and resting areas.
- Campfires and heating facilities.
- Barricades and defensive structures.
- Extensions or upgrades to existing buildings.
- Other infrastructure improvements.

Some important construction projects may require authorization from the Leader.

### 15.3 Purpose of Building a House

Building a house must provide practical gameplay benefits. Players should not build houses simply for decoration.

A possible three-tier accommodation system:

| Tier | Building | Benefits |
|---|---|---|
| 1 | Shelter | Basic protection from cold, a place to sleep and basic energy recovery. |
| 2 | Cabin | Better insulation, faster energy recovery, limited personal storage and improved night protection. |
| 3 | Improved Cabin | Strong insulation, more storage, multiple beds and better recovery. |

Houses should be shareable. The goal is not to have every player build an individual house. Shared accommodation for groups better supports the community-focused atmosphere and avoids filling the Glade with too many buildings.

Builders should be responsible for constructing and upgrading accommodation.

### 15.4 Construction Resources

Construction may use resources such as:

- Wood, from the Timber Yard.
- Metal and fabric, which only come from the Box and the maze.

The exact resource costs, building limits and construction interface remain to be designed.

---

## 16. Temperature and Cold System

A temperature system is proposed to give shelters, campfires, clothing, food and maintenance a practical purpose.

Firewood, and how much the nights need, is in section 20.

The system should create survival pressure without becoming frustrating or dominating the entire session.

### 16.1 Player Temperature States

Each player has a body temperature state.

| State | Possible Effects |
|---|---|
| Normal | No negative effects. |
| Cold | Energy is consumed more quickly. |
| Very Cold | Reduced stamina and slower movement. |
| Critical | The player begins losing health. |

The exact thresholds, rates and effects require balancing and testing.

### 16.2 Ways to Stay Warm

Players can protect themselves from the cold through several systems:

| Solution | Benefit |
|---|---|
| Houses and shelters | Protection from low temperatures. |
| Campfires | Warmth for players nearby. |
| Clothing | Increased resistance to cold. |
| Hot food | Temporary temperature or recovery benefit. |
| Beds | Improved recovery while resting. |

### 16.3 Day and Night Temperature Cycle

Temperature should change during the session:

- **Day:** comfortable temperature; cold is not a major concern.
- **Sunset:** temperature begins to decrease.
- **Night:** players need shelters, campfires or other sources of warmth.
- **Dawn:** temperature begins to recover.

Cold should not be extreme throughout the entire session. It should be most relevant during the night rather than constantly penalizing players, and the nights get colder after the Box stops coming.

**The Nightfall** and **The Invasion** are the moments for cold to become an important survival challenge, just before the final escape.

### 16.4 Profession Responsibilities

The temperature system should create cooperation between professions:

- **Builders:** construct shelters, campfires and insulation upgrades.
- **Maintainers:** gather firewood and keep campfires working.
- **Farmers:** produce ingredients for meals.
- **Cooks:** prepare hot food.
- **Medics:** treat health problems caused by extreme cold.

This gives several professions a shared reason to contribute to the community's survival.

### 16.5 What the Game Does Today

All numbers are initial values. `Shared/Cold.luau` has the states and `Server/Warmth.luau` the rest.

- It is cold from sunset (19:12) to 6:30. The cold counts by the hour of the day, so a whole night chills the same whether it takes 2 minutes or the 5 of The Invasion.
- **In the open**, a player is Cold after about 25 seconds of a normal night, Very Cold after 50 and Critical after 75. Very Cold walks at 85%, Critical at 70%, and neither recovers health by itself.
- Who spends a whole normal night outside loses about a third of their health, so Runners who are shut out survive it.
- **Under a roof** the cold comes at half the speed, and until the Box stops it never goes past the first state.
- **The night fire** is the ring of stones in the council circle. Maintainers stack its wood, one load (2 firewood) for every 10 players, and anybody can light it at nightfall. It warms everyone within 22 studs. With less wood than the night needs, it goes out before morning.
- The Kitchen fire is banked at night and warms nobody, so the wood for cooking and the wood for warmth are separate.
- A hot meal at the table takes away one state. A ration does not.
- Each night after the Box stops, the cold grows by half of what a normal night has. From the second one on, nobody survives a whole night in the open.

Cold also tires Runners faster (section 4.1).

Still missing: shelters and clothing, and beds.

---

## 17. Additional Unresolved Design Decisions

The following construction and temperature decisions remain open:

- [ ] Which buildings and facilities are included in the pre-built Glade.
- [ ] Which structures players can construct from scratch.
- [ ] Which existing buildings can be upgraded.
- [ ] Exact construction resources and costs.
- [ ] Maximum number and size of player-built structures.
- [ ] Whether houses are assigned to groups or freely shared.
- [ ] Whether player-built structures disappear at the end of each session or persist between sessions.
- [ ] Whether the pre-built infrastructure remains permanent.
- [ ] Tested temperature thresholds and effects.
- [ ] Tested speed of the cold, and how much worse the nights get.
- [ ] Whether clothing is a separate equipment system.
- [ ] How cold affects players during The Invasion and The Escape.


---

## 18. Player Characters

All players use the **R15** rig with the **same body**: same height, same proportions and same collision box. R6 is not supported.

This is what makes predefined animations work. With equal bodies, hands always meet the tool, the stretcher or the other player, and everyone fits through the same doors and corridors.

- Players keep their own face, hair and skin color. Clothing can be replaced by the profession's uniform.
- Character animations are made for this body only. The game's own animations replace the default idle, walk, run, jump and fall.
- Player height is 5.5 studs. It must not change after animations that touch objects or other players are made, because they would no longer line up.
- Studio's Avatar Settings window fixes: R15, height 100% scaled to 5.5 studs, width 70%, head 95%, a single collider and the standard R15 animations. Scripts cannot read or change those settings, so check them in a playtest after any change.
- `Server/CharacterSpawner.luau` fixes the rest on every spawn: body type 0, proportions 0, depth 85%, Roblox's basic torso, arms and legs, and one body scale. Avatar Settings counts the head in the height, so without that scale a tall head would mean a smaller body. The total height therefore varies slightly with the head shape. If the height in Avatar Settings changes, measure `BODY_SCALE` again.
- That script also owns spawning and respawning. Automatic spawning is off, and other scripts must not load characters themselves.

---

## 19. Maze Layout: Daily Changes

The maze is not static. Its layout changes every night through a hidden mechanical system built into its walls.

It is divided into eight independent sectors around the Glade. Each has its own corridors, walls and intersections, and connections to the sectors beside it.

### 19.1 Daily Cycle

**Daytime: exploration**
- The gate opens and Runners can enter.
- Players discover corridors, intersections and new areas.
- The layout stays the same throughout the day.

**Sunset: warning**
- A siren signals that the maze is about to close.
- Runners must return to the Glade.
- The gate closes. Players still inside are trapped until morning.

**Night: maze shift**
- The selected sectors change, one after the other.
- Walls slide into the ground and others come up, so known routes disappear and new ones open.
- The shift is finished before the next morning.

Only the south gate follows this cycle. On the evening after the key is used, The Nightfall, it stays open, and the other three open for The Invasion.

### 19.2 Types of Changes

- Walls that block corridors.
- Corridors that change direction.
- Existing passages that become inaccessible, and closed ones that open.
- New connections between sectors.
- Dead ends in routes that were explored before.

The whole maze never changes at once: only the selected sectors do.

### 19.3 Progressive Difficulty

- The first nights change few sectors, and use their more direct layouts.
- Later nights change more sectors, and use their more roundabout layouts.
- Players gradually lose confidence in the paths they memorized.

Initial values: 2 sectors on the first night, 4 on the second, 6 from the third on. They are in `SHIFTS`, in `Server/Maze.luau`. This works for any number of nights.

### 19.4 Runner Mapping

Runners sketch what they cross and draw it on the shared map in the Map Room. The map shows four kinds of area:

| Kind | Meaning |
|---|---|
| Unknown | Not explored. It stays blank. |
| Current | Seen since the last shift: it is as drawn. |
| Discovered | Explored before the last shift and not checked since. It may be out of date. |
| Changed | Explored, but its sector moved afterwards. The old drawing stays, marked as wrong. |

A shift never erases the map. Players keep what they know, and have to go back to confirm it.

### 19.5 Technical Design

- The maze has 27 by 27 cells. The Glade takes the middle 9 by 9, and each sector is another 9 by 9.
- Each sector has 8 predefined configurations. Every one of them reaches all the cells of the sector and uses the same number of walls.
- Two neighboring sectors meet at 3 fixed connection points, of which 2 are always open.
- The sectors are numbered clockwise from the north-west: 1 north-west, 2 north, 3 north-east, 4 east, 5 south-east, 6 south, 7 south-west, 8 west. The arena is in sector 3 and the exit in sector 7.
- The gates, the exit and the Alpha's arena never move.
- Each session has one seed. The first layout and every shift follow from it. The server owns the layout, so all players have the same one.

During a shift the server selects the sectors, chooses configurations and connections, checks that every cell can still be reached, moves the walls and updates its plan. A sector stays as it is for the night if the creature is in it, or if one of its walls is still waiting for somebody to move.

`Art/Map/studio/blockout.luau` builds the map from the same plan, and `clues.luau`, beside it, paints the numbers of the sectors. After changing the size, the sectors or the configurations, run both again, in that order.

---

## 20. Food and Resources

All numbers are initial values. They start from the recipe the game already has: one stew takes 2 ingredients and 1 firewood, and gives 4 meals.

### 20.1 What a Day Costs

Every living player needs **one meal per day**. Needs follow the number of living players, not the bands of "Smaller Lobbies".

| Per day | Rule | 6 players | 10 players | 20 players |
|---|---|---:|---:|---:|
| Meals | 1 per player | 6 | 10 | 20 |
| Stews | 1 per 4 meals | 2 | 3 | 5 |
| Ingredients | 2 per stew | 4 | 6 | 10 |
| Firewood to cook | 1 per stew | 2 | 3 | 5 |
| Firewood for the night | 1 per 5 players | 2 | 2 | 4 |

- A player can take only one meal per day, so nobody can eat the others' share. It also restores some health.
- Runners can take theirs as a ration and eat it in the maze.
- If there is not enough firewood for the night, the fires go out and the cold takes effect (section 16).

### 20.2 Where Resources Come From

| Resource | Source | Used for |
|---|---|---|
| Ingredients | Gardens, bushes and the Box | Meals |
| Firewood | Fallen trees | Cooking and warmth |
| Wood | Timber Yard | Construction and repairs |
| Herbs | Edge of the wood | Medicine |
| Metal and fabric | The Box and the maze only | Snares against the Alpha, better housing |

While it comes, the Box brings about half of the ingredients of the day. Farmers and Cooks have to produce the rest, and anything above that can be stored.

Every morning the Box also brings 2 metal and 1 fabric, enough for one snare a day, so the two for the fight are possible on the second morning. Using them for housing delays the fight. There is always metal and fabric left in the maze for the snares still missing, so the story is never blocked when the Box stops.

### 20.3 Hunger

Hunger is counted at dawn. It is separate from the Injured, Infected and Dead states.

| Dawns in a row without a meal | State | Effect |
|---:|---|---|
| 1 | Hungry | Tires faster and no longer recovers health |
| 2 | Weak | Also moves and works more slowly |
| 3 | - | Dies of hunger |

- Each meal improves the state by one level, still with the limit of one meal per day.
- Players who arrive or return with the Box start fed.
- Each player sees their own state, and is warned before sunset if they have not eaten.

When there are fewer meals than players, the Leader chooses who eats first: everyone equally, the Runners, or the injured and infected. Without a decision, everyone is equal.

### 20.4 After the Box Stops

- The firewood needed for the night doubles.
- Each night is colder than the one before (section 16.5).
- Frost kills half of the Gardens on the first night and the rest on the second. Bushes stop giving berries on the second night as well.
- From then on the community only has what it stored.

A community that never finds the exit falls at around the 10th to 12th day, a little later if it stored a lot. This gives every session an end without ever forcing the Invasion.

### 20.5 What the Game Does Today

`Server/GladeWork.server.luau` has the whole chain, from the Gardens to the table. `Server/Meals.luau` keeps who ate and counts the dawns, and `Shared/Hunger.luau` has the numbers: a weak player walks at 80% and works at 70% of the normal speed.

- Each player can eat at a Kitchen table or, when they do the work of a Runner, take the meal as a ration. Either one is the meal of that day.
- A ration that was not eaten keeps for the next day, but nobody eats twice in one day. It is lost if the player dies.
- Who starves is dead like any other: while the Box still comes, they are back with the one of the following morning.

Hunger also tires Runners faster (section 4.1).

Still missing: the Leader's choice of who eats first.
