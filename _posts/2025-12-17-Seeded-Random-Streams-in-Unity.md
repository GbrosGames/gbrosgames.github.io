---
title: "Seeded, Lockable Random Streams in Unity"
date: 2025-12-17
categories: [Unity]
tags: [Unity, Intermediate]
description: "Keep a dungeon layout stable while changing decoration, catch accidental random draws and replay a generation bug from a saved checkpoint."
---

<img src="/assets/img/posts/seeded-streams/map.webp" alt="Three maps with seed 12345. Adding two flowers moves the exit from cell 42 to 22 on a shared stream. Separate streams keep it at 42." />

## Introduction

We added two flowers to a dungeon and moved the exit.

The seed was still 12345. The entrance was still in cell 25. We could hit Generate all afternoon and get the same wrong exit, every single time.

That's the awkward part of debugging procedural generation. A result can be perfectly reproducible and still depend on something as silly as the number of flowers in a room. Let's walk through the three maps above, lock down the source of the problem and save enough state to replay a single roll.

## Why Split a Random Stream

Imagine an 8 × 8 grid. Number the cells from 0 to 63, starting at the top left and reading across each row. For now we'll accept any cell we roll, even if it's occupied. That keeps collision checks and retries out of the experiment.

With our seed and setup, the first four calls to `layout.NextInt(0, 64)` give us this sequence.

```text
25    42    48    22
```

We use the first number for the entrance and the next one for the exit. Now insert two flower placements between those calls. The first flower gets 42, the second gets 48 and the exit gets 22. You can actually see a flower sitting on the old exit in the middle map.

A seed gives us a starting point. **The order of the calls decides who gets each number.** We split streams when we want to change one part of a generator without disturbing another.

- Try a denser forest while keeping the route through it.
- Reroll the contents of a chest without changing the next room.
- Play a random footstep sound without spending the next gameplay roll.
- Reproduce a placement bug without having to recreate every cosmetic choice.

## Getting Started

We ran these examples in Unity 6 with Unity Mathematics 1.4.0 and `Gbros.Core.Rng` from the [Gbros Toolkit](/toolkit/). Our `RngStream` wraps `Unity.Mathematics.Random`. If you're using [UnityEngine.Random.InitState](https://docs.unity.com/en-us/engine/6000.0/script-reference/unityengine/random/initstate), you're seeding a different generator. You can try the same experiment there, but the cell numbers will differ.

The first sample uses the Toolkit's shared registry. Run it in an isolated test. Each call to `Initialize` replaces the registered streams, and the example leaves the master lock enabled.

```csharp
using Gbros.Core.Rng;

public static class MapRolls
{
    public static (int entrance, int exit) Generate(int flowerCount, bool separate)
    {
        RngManager.LockMasterStream = true;
        RngManager.Initialize(12345u);

        var layout = RngManager.GetOrCreateStream("layout");
        var flowers = separate
            ? RngManager.GetOrCreateStream("flowers")
            : layout;

        var entrance = layout.NextInt(0, 64);
        for (var index = 0; index < flowerCount; index++)
        {
            flowers.NextInt(0, 64);
        }

        return (entrance, layout.NextInt(0, 64));
    }
}
```

We deliberately throw away the flower positions here. Spending those rolls is enough to reproduce the bug. Try `MapRolls.Generate(2, false)` and then change the second argument to `true`.

| Flowers | One stream, entrance and exit | Separate streams, entrance and exit |
| --- | --- | --- |
| 0 | 25, 42 | 25, 42 |
| 1 | 25, 48 | 25, 42 |
| 2 | 25, 22 | 25, 42 |

With two streams, the flowers land in cells 41 and 28. We can keep drawing from `flowers` and the next number waiting for the exit on `layout` is still 42.

There's a limit to what this buys us. If we let flowers reserve cells and reject an exit that overlaps one, decoration can still affect the layout through the occupancy grid. For that rule we'd place the exit first, reserve it and let the flowers find somewhere else.

## Locking the Master Stream

So far we've been careful about which stream we use. How do we catch the next piece of code that grabs the master directly?

In our project we create an `RngController` asset from **Create → GGen → RngController**. To reproduce this run, turn off **Use Random Seed**, enter **12345** for **Default Master Seed**, enable **Lock Master Stream** and press **Reset System**.

<img src="/assets/img/posts/seeded-streams/controller.webp" alt="RngController Inspector with seed 12345, Use Random Seed off, Lock Master Stream on, three active streams and the Debug clipboard controls" />

Immediately after reset there's one stream. Once we've registered layout and flowers, the count is three, including Master.
{: .caption}

Changing the default seed field alone doesn't rewind a running generator. **Reset System** applies the configuration and initializes the registry. If you leave **Use Random Seed** on, the controller picks a fresh seed on reset. Record **Current Master Seed** when you find a map worth keeping.

The lock has a specific job. A direct call to `RngManager.MasterStream.NextUInt()` logs an error and throws `InvalidOperationException` before advancing the stream. The manager can still take a value from Master to derive a new child. Both children keep advancing normally.

One easy way to trip the lock in our Inspector is to select `RngStreamByIdProvider` and leave **Stream Id** empty. An empty ID resolves to Master. Give the provider the intended ID, such as `flowers`. **Stream Id** is itself a [value provider](/posts/Value-Providers-in-Unity/), so the ID can be a constant or come from a component. Each successful request for a random source consumes state from that stream, so an extra preview request can still change later flower placements.

## Why Registration Order Matters

Try one more change. Leave the master locked, keep seed 12345 and swap the two calls to `GetOrCreateStream`.

| Registration order | First two layout cells | First two flower cells |
| --- | --- | --- |
| layout, flowers | 25, 42 | 41, 28 |
| flowers, layout | 41, 28 | 25, 42 |

The names stayed the same. The sequences traded places.

In `RngManager.GetOrCreateStream`, the ID is a lookup key. When the ID is new, the manager takes the next unsigned integer from its parent as the child's seed. Looking up an existing ID returns that same stream without spending another parent roll. Even supplying a different parent on the second lookup won't move an existing stream.

For a fixed set of systems we register the streams in one place, in a known order, before any optional work begins. If we add weather later, we append it after layout and flowers. Letting whichever component wakes up first register its own stream makes that wake-up order part of our map generator.

### When Rooms Load in Any Order

A streaming world gives us a different problem. A player can visit the orchard before the quarry, or enter from the other side. We'd like the same flowers in the orchard either way.

Here we can derive a local seed from stable inputs. In our Toolkit, `RandomSource.Salt` combines the source seed with a supplied value without consuming a draw from the parent.

```csharp
using Gbros.Core.Rng;

public static class RoomRolls
{
    public static int PickCell(ulong worldSeed, string roomId)
    {
        var world = new RandomSource(worldSeed);
        var room = world.Salt(roomId);
        var random = room.Salt("flowers").CreateRandom();
        return random.NextInt(0, 64);
    }
}
```

We called this with world seed 12345 and the IDs `orchard`, `quarry`, `orchard`. We got **0, 21, 0**. The second visit to the orchard starts at the same cell.

That last detail matters if you're planting twenty flowers. Calling `PickCell` twenty times with identical arguments gives you twenty attempts at cell 0. Create the room's generator once outside the loop and call `NextInt` on that local variable for each placement.

Use an ID that survives a reload. If a level designer can rename the room in the Hierarchy, keep its generation ID in a separate field. And check the API you're calling. Our mutable `RngStream.Fork` consumes a parent draw, so fork order still matters there.

## Replaying a Bug Halfway Through Generation

Suppose QA tells us the exit sometimes lands behind a locked door. Rebuilding the whole dungeon from a seed is a good first test. Once we've narrowed it down to one placement, we'd like to try that roll again without repeating all the earlier work.

Here's a small check you can run in the same isolated test. It saves the registry just after we place the entrance.

```csharp
using Gbros.Core.Rng;

public static class ReplayCheck
{
    public static bool ReplaysNextDraw()
    {
        RngManager.Initialize(12345u);
        var layout = RngManager.GetOrCreateStream("layout");
        layout.NextInt(0, 64);

        var checkpoint = RngManager.SaveState();
        var expected = layout.NextInt(0, 64);

        RngManager.LoadState(checkpoint);
        var restored = RngManager.GetStream("layout");
        return restored.NextInt(0, 64) == expected;
    }
}
```

Both reads give us 42. The important line is the second lookup. `LoadState` rebuilds the registry with new stream objects. The old `layout` variable still points to the object we advanced after saving. Keep using it and you'll get the next number from the old run.

For a manual repro, open **Debug** on the controller. Use **Copy State to Clipboard** just before the suspect step. Run the step, restore the scene inputs, use **Paste State from Clipboard** and run the step again. **Log All Stream IDs** helps spot an unexpected registration.

The snapshot contains the master seed and the ID, parent ID and current state of each registered stream. It doesn't contain your grid, spawned objects, the lock setting or a separate local generator you created with `CreateRandom()`. If the first attempt marked a cell as occupied, restore that cell too.

## What We Put in a Bug Report

A useful report for our little map fits in a few lines.

```text
Seed 12345, master locked
Register layout first, then flowers
8 × 8 grid, row-major, cells 0 through 63
Entrance, two flower rolls, exit
Expected entrance 25 and exit 42
Observed exit 22 when flowers used layout
```

For a real map we'd also attach the generator revision, package versions, settings and the checkpoint if we have one. Changing the algorithm or adding a retry can change which draws we consume. A saved seed alone can't preserve a map across those changes.

## Summary

If flowers move the exit, check which stream supplied their positions. If two named streams swap their results, check registration order. If a replay skips a value, check whether you're holding a stream from before the restore.

<img src="/assets/img/posts/seeded-streams/stable-map.webp" alt="With separate streams, the entrance stays at 25 and the exit at 42 as flowers appear first in cell 41 and then in cell 28." />

With a separate stream for flowers, we can plant one right next to the exit and still walk out through cell 42.
{: .caption}

## Where To Go From Here

- [Value Providers in Unity](/posts/Value-Providers-in-Unity/)
- [Leveraging SerializeReference for Flexible Commands in Unity Game Development](/posts/Leveraging-SerializeReference-for-Flexible-Commands-in-Unity-Game-Development/)
- [Gbros Toolkit](/toolkit/)

## Resources

- [Unity Mathematics Random API](https://docs.unity3d.com/Packages/com.unity.mathematics@1.3/api/Unity.Mathematics.Random.html)
- [Unity Mathematics Random Source Code](https://github.com/Unity-Technologies/Unity.Mathematics/blob/master/src/Unity.Mathematics/random.cs)
- [UnityEngine.Random.InitState](https://docs.unity.com/en-us/engine/6000.0/script-reference/unityengine/random/initstate)

