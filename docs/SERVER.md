# Server-wide shapes

These 31 shapes fill the whole server. Fourteen reach every player at once, and seventeen
are laid over the map itself. Find them under **Server-wide** in the shape selector.

![Six server-wide shapes moving](media/server/motion-01.gif)

## Built around players

| Shape | What it does |
| --- | --- |
| [Coronation](../gallery/clips/coronation.gif) | A jewelled crown floats over every head. |
| [Crossfire](../gallery/clips/crossfire.gif) | Debris streams race between every pair of players. |
| [Grand Colosseum](../gallery/clips/grand-colosseum.gif) | A tiered arena rises around the crowd and slowly tightens. |
| [Hive Mind](../gallery/clips/hive-mind.gif) | A pulsing brain hangs over the crowd with a tendril on every player. |
| [Judgement Pillars](../gallery/clips/judgement-pillars.gif) | Columns hang over every player and slam down in turn. |
| [Living Planets](../gallery/clips/living-planets.gif) | Every player becomes the core of a ringed planet. |
| [Meteor Census](../gallery/clips/meteor-census.gif) | One meteor per player falls, bursts and climbs back. |
| [Roll Call](../gallery/clips/roll-call.gif) | The whole swarm visits one player after another. |
| [Serpent of Souls](../gallery/clips/serpent-of-souls.gif) | One serpent threads its body through every player. |
| [Server Eclipse](../gallery/clips/server-eclipse.gif) | A black disc with a burning corona covers the crowd, then sinks. |
| [Server Siege](../gallery/clips/server-siege.gif) | A domed cage closes in around every player. |
| [Soul Chain](../gallery/clips/soul-chain.gif) | One moving chain of heavy links runs through every player. |
| [Thousand Hands](../gallery/clips/thousand-hands.gif) | A giant hand rises under every player and closes. |
| [Twister Outbreak](../gallery/clips/twister-outbreak.gif) | A swaying tornado drops onto every player. |

## Built around the map

These read the map you are in: its middle, its size, its street level and its rooftops. They
span all of it, flow over buildings and keep their place when you walk around. A fresh scan
every five seconds notices buildings that fall.

| Shape | What it does |
| --- | --- |
| [Crane Flight](../gallery/clips/crane-flight.gif) | Three immense cranes glide round the map on rolling wingbeats. |
| [Dragon Dance](../gallery/clips/dragon-dance.gif) | Two long dragons coil around each other in a ring, guarding a burning pearl. |
| [Eternal Sakura](../gallery/clips/eternal-sakura.gif) | A cherry tree as big as the map sheds petals that settle on the roofs and flow back to its roots. |
| [Falling Galaxy](../gallery/clips/falling-galaxy.gif) | A spiral galaxy sinks until its arms drape across the rooftops. |
| [Heaven's Mandala](../gallery/clips/heavens-mandala.gif) | Three rings of woven petals bloom and close across the sky. |
| [Koi Heaven](../gallery/clips/koi-heaven.gif) | Two colossal koi chase each other above rings of ripples. |
| [Living Tide](../gallery/clips/living-tide.gif) | A sheet of debris flows over streets and roofs, with waves spreading from the middle and from players. |
| [Mirror City](../gallery/clips/mirror-city.gif) | An upside-down city copies the towers below it and sinks towards their roofs. |
| [Monarch Migration](../gallery/clips/monarch-migration.gif) | A giant butterfly glides overhead while its flock skims the rooftops. |
| [Moonfall](../gallery/clips/moonfall.gif) | A cratered moon cracks open around a spinning core and pulls the ground up to it. |
| [Nine-Tailed Fox](../gallery/clips/nine-tailed-fox.gif) | A giant fox bounds across the sky with nine streaming tails. |
| [Peacock Throne](../gallery/clips/peacock-throne.gif) | A peacock opens a fan of eyed feathers as wide as the map and turns to face everyone. |
| [Sky Whale](../gallery/clips/sky-whale.gif) | A whale and its calf swim overhead, beating their flukes and blowing a fountain. |
| [Skyfall Cascade](../gallery/clips/skyfall-cascade.gif) | Waterfalls pour from a ring in the sky, run through the streets and spiral back up. |
| [Skyline Weave](../gallery/clips/skyline-weave.gif) | Braided bridges leap between the highest points of the map and climb to a crown. |
| [Spirit Stag](../gallery/clips/spirit-stag.gif) | A stag taller than the skyline walks across the map, planting each hoof on whatever is below. |
| [World Turtle](../gallery/clips/world-turtle.gif) | A turtle rows through the sky with a miniature of the real map on its shell. |

**Map Coverage %** scales each one, from 30 to 200. The size comes from the scan, which looks
480 studs each way from the core and starts again when you move more than 320 studs from its
middle. Water, loose parts and invisible walls are ignored. Player targeting does not change
these shapes. The status HUD shows **Whole map** while one is active.

They look best with 300 parts or more. To see one before grabbing anything, turn on the
formation preview in the Advanced panel and raise **Ghost Count**, which goes up to 1,000.

## Who the player shapes reach

- Nobody selected: every other player within 6,000 studs of the core.
- Targets selected: only those players, even when they are friends.
- **Target Everyone** on: everyone, whatever is selected. **Spare Friends** still applies.
- **Spare Friends** on: your Roblox friends are left out, unless you selected them.

Players without a character, or below the void limit, are skipped until they return. On
an empty server the shape forms at your core. The status HUD shows how many players are
being reached.

## Getting enough parts

Parts are shared evenly between players, so a full server spreads them thin. When a
shape looks sparse, target fewer players, lower the size sliders, or use **Roll Call**, which sends everything to one player at a time.

Roblox often gives parts near a player to that player. Those join only once ownership
passes to you.

## Write your own

Set `M.ServerWide = true` and read `x6.crowd`, or `M.MapWide = true` and read `x6.world`. See
the [plugin reference](PLUGINS.md#server-wide-shapes). The [web builder](../builder/) makes them
without code: open the **Players** tab.

More previews: [part 2](media/server/motion-02.gif), [part 3](media/server/motion-03.gif),
[part 4](media/server/motion-04.gif), [part 5](media/server/motion-05.gif), [part 6](media/server/motion-06.gif),
[contact sheet](media/server/contact.png). Rebuild them with `python tools/preview_server.py`.
