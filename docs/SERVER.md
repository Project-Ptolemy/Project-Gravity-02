# Server-wide shapes

These fourteen shapes reach every player at once. Find them under **Server-wide** in the
shape selector.

![Six server-wide shapes moving](media/server/motion-01.gif)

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

## Who they reach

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

Set `M.ServerWide = true` and read `x6.crowd`. See the
[plugin reference](PLUGINS.md#server-wide-shapes). The [web builder](../builder/) makes them
without code: open the **Players** tab.

More previews: [part 2](media/server/motion-02.gif), [part 3](media/server/motion-03.gif),
[contact sheet](media/server/contact.png). Rebuild them with `python tools/preview_server.py`.
