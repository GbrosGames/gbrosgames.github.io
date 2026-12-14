---
title: "Composing Async Commands in Unity"
date: 2026-12-14
categories: [Unity]
tags: [Unity, Intermediate]
description: "Build a countdown with parallel commands, give an optional hint a timeout, and trigger the sequence from the Inspector or a UnityEvent."
---

<img src="/assets/img/posts/async-commands/repeat.webp" alt="Transform Command Component Inspector showing three repetitions of a Tick log and a half-second delay above the Execute button" />

## Introduction

Three ticks, half a second apart, then go. We can write that countdown in a few lines. Now we'd like to show a driving tip while the player waits. Sometimes the tip takes two seconds to load. Do we hold up the race for a tooltip?

In [our first post on commands](/posts/Leveraging-SerializeReference-for-Flexible-Commands-in-Unity-Game-Development/) we used `[SerializeReference]` to choose an action in the Inspector. This time we'll give the tip one second to arrive, keep the countdown running and see exactly what happens when we press **Execute**.

## Why Compose Commands

A UnityEvent already lets us put several calls on a button. The interesting question is when the next call can start. If the first listener starts an async countdown and returns, the second listener can start the race on the first tick.

We use a single listener to launch a command tree. Inside the tree we can express four decisions.

- Which actions have to finish in order?
- Which actions can overlap?
- Which parts can we skip?
- When we run out of time, which operation should stop?

The last one is easy to get wrong. Put the timeout around the whole countdown and the player can lose a tick. Put it around the hint and the clock keeps running.

## Getting Started

We're using Unity 6, [UniTask](https://github.com/Cysharp/UniTask) and the command, predicate and provider types from the Core of [Gbros Toolkit](/toolkit/). The Inspector screenshots use the Toolkit's Gbros Inspector and type picker. Some type names differ from the sketch in our first post, so follow the types shown here. If you're building your own version, the part to borrow first is the contract.

```csharp
using System.Threading;
using Cysharp.Threading.Tasks;

public interface ICommand<TContext>
{
    UniTask ExecuteAsync(TContext context, CancellationToken cancellationToken);
}
```

The context tells a command what it's working with. The token tells it when to stop. The returned task lets its caller wait. A group can implement that same interface, so a sequence can contain another sequence, a single action or a whole set of parallel actions.

If you're following along with the Toolkit, use the existing `Gbros.Core.Commands.ICommand<TContext>`. Defining a second interface with the same name would give you two incompatible types.

## Build the First Three Ticks

We'll use Console messages for the ticks and a delay to stand in for loading the tip. That gives us a slow operation we can reproduce every time. Turn off **Collapse** in the Console so you can count the ticks.

1. Add a `TransformCommandComponent` to an empty GameObject.
2. In **Command**, choose `RepeatCommand<Transform>` and set **Count** to 3.
3. For its child choose `CommandGroup<Transform>` and select **Sequential**.
4. Add a `DebugLogCommand<Transform>` with the message `Tick`, followed by a `DelayCommand<Transform>` with **Seconds** set to 0.5.
5. Press **Execute**. This is the setup in the opening screenshot.

The first tick happens immediately. The next two arrive roughly half a second apart. There's one more half-second wait after the third tick. We need that gap so the start signal doesn't land on top of the last tick.

## Put Go Outside the Loop

Make the root a **Sequential** group with two children. Put the repeat we just built first and a log with the message `Go` second. If your picker replaces the current instance when you change its type, build the outer group first and recreate the repeat inside it.

Here's the same setup in C#. This example uses the Toolkit types directly. Save it as `CountdownExample.cs` and call `CountdownExample.Create()` to get the root command.

```csharp
using Gbros.Core.Commands;
using Gbros.Core.Providers;
using UnityEngine;

public static class CountdownExample
{
    public static ICommand<Transform> Create()
    {
        var ticks = new RepeatCommand<Transform>
        {
            Count = FlatValueProvider<Transform, int>.Create(3),
            Command = new CommandGroup<Transform>
            {
                ExecutionMode = CommandExecutionMode.Sequential,
                Commands = { Log("Tick"), Wait(0.5f) }
            }
        };

        return new CommandGroup<Transform>
        {
            ExecutionMode = CommandExecutionMode.Sequential,
            Commands = { ticks, Log("Go") }
        };
    }

    private static DebugLogCommand<Transform> Log(string message)
    {
        return new DebugLogCommand<Transform>
        {
            Message = FlatValueProvider<Transform, string>.Create(message)
        };
    }

    private static DelayCommand<Transform> Wait(float seconds)
    {
        return new DelayCommand<Transform>
        {
            Seconds = FlatValueProvider<Transform, float>.Create(seconds)
        };
    }
}
```

Count and Seconds are [Value Providers](/posts/Value-Providers-in-Unity/). Repeat reads its count once when it starts. Delay reads its duration each time it runs. Supply a random duration and the rhythm can change on each beat, while the number of beats stays fixed for that run.

## Run the Hint in Parallel

Replace the first child of the outer sequence with a **Parallel** group. Move the repeat inside it. For the other child, add a timeout of one second around a sequence that waits two seconds and logs `Hint`.

<img src="/assets/img/posts/async-commands/parallel.webp" alt="Parallel command group with a repeat count of three on one branch and a one-second timeout on the other" />

The parallel group on its own. Go belongs one level higher, after both branches have finished.
{: .caption}

A parallel group starts its children without waiting for each one to finish first. They can overlap at an await point. A long synchronous calculation in the first child can still hold up the second. There's no automatic move to a worker thread.

Try changing the delay inside the hint branch. Keep the one-second timeout in place.

| Hint delay | Console output | What happened |
| --- | --- | --- |
| 0.25 seconds | Tick, Hint, Tick, Tick, Go | The hint arrived between the first two ticks. |
| 2 seconds | Tick, Tick, Tick, Go | The timeout cancelled the wait before it reached the log. |

In our Unity run the slow case printed ticks at 4, 525 and 1035 milliseconds, then Go at 1548 milliseconds. The three delays add up to 1.5 seconds. Scheduling and resuming work can add a little time. Use these timings to check the order of events, not to synchronize music.

Remove the timeout and leave the two-second delay in place. Now the countdown finishes first. The parallel group still owes us a hint, so Go has to wait for it: the Console reads Tick, Tick, Tick, Hint, Go.

## Add a Condition

If the player has hidden the hint panel, we can skip the request altogether. A predicate answers a question about the current state. Here's a small one you can add in `IsObjectActive.cs`.

```csharp
using System;
using Gbros.Core.Predicates;
using UnityEngine;

[Serializable]
public sealed class IsObjectActive : IPredicate<Transform>
{
    public GameObject Target;

    public bool Result(Transform context)
    {
        return Target != null && Target.activeInHierarchy;
    }
}
```

Put a `ConditionalCommand<Transform>` around the timeout, select `IsObjectActive` as its predicate and assign the panel to **Target**. Put the timeout in **When True**. Leave **When False** empty. An empty selected branch completes immediately.

Here's the finished tree. Each indentation level tells you which command owns the wait.

```text
Sequential
    Parallel
        Repeat 3
            Sequential
                Log "Tick"
                Delay 0.5 s
        Conditional "Hint panel active"
            When True
                Timeout 1 s
                    Sequential
                        Delay 2 s
                        Log "Hint"
    Log "Go"
```

The condition runs once when we enter that branch. Closing the panel halfway through the delay won't cancel a request already in flight. If a late update matters, check the panel again immediately before displaying the result. If you also need to stop the work, give the request a cancellation token tied to the panel's lifetime.

## What a Timeout Promises

Our `TimeoutCommand` links a new cancellation token to the caller's token and schedules cancellation with `CancelAfter`. It then awaits the child. Two details follow from that implementation.

**The child needs to cooperate.** Our Delay uses `Task.Delay` with the supplied token. It stops on cancellation. A custom command that ignores the token can keep the group waiting past the deadline. The timers here use elapsed time, so setting `Time.timeScale` to zero won't pause them.

**Finishing the wrapper tells you very little about the result.** When its own deadline cancels the child, Timeout handles that cancellation and returns normally. That's useful for an optional hint. For a required scene load, we'd check that the scene is ready before letting the player start. A log after Timeout only proves that control returned.

A few boundaries are worth testing when you wire up a new command.

| Input or event | Behaviour in Gbros Toolkit |
| --- | --- |
| Repeat count of zero or less | The child never runs. |
| Delay of zero or less | The sequence continues immediately. |
| Timeout of zero | The child receives an already cancelled token. |
| Negative timeout | The wrapper throws an argument error. |
| Caller cancels during the wait | Cancellation propagates to the caller. |
| A parallel child throws | The group requests cancellation of its siblings, waits for them to exit and propagates the failure. |

Cancellation doesn't undo an action that already happened. If a command turns on a light before it waits, decide who turns it off when the wait is interrupted.

## Triggering the Sequence

The Inspector button and a UnityEvent can both call the same public `Execute()` method on `TransformCommandComponent`.

1. In Play Mode, press **Execute** to test the component in isolation.
2. On a UI Button, add a listener to **On Click ()** and drag the GameObject holding the command component into the target slot.
3. Select **TransformCommandComponent → Execute ()**. Keep the start signal inside the command tree.

Our component passes its own Transform as context. The parameterless `ExecuteAsync()` uses `destroyCancellationToken`. The overload taking a cancellable token links it to the component lifetime. Disabling the component and destroying it are different events. If closing a screen should stop the sequence, have the screen owner cancel its own token.

The button method starts the task and logs exceptions. It returns control to Unity while the work continues. We checked this by adding `Execute` as a UnityEvent listener and recording when `Invoke()` returned.

```text
Tick
Invoke returned
Tick
Tick
Go
```

A second click can start a second countdown. For a race we'd disable the start button while the countdown runs and restore it in a `finally` block. Code that needs to know when to restore the button can hold a reference to the component and await its `ExecuteAsync(cancellationToken)` directly.

## Summary

The useful part of this countdown is where we put Go. Outside Repeat it runs once. After Parallel it waits for both branches. Outside the hint's timeout it survives a missing tip. When a sequence behaves oddly, start by looking at which command owns the next step.

## Where To Go From Here

- [Leveraging SerializeReference for Flexible Commands in Unity Game Development](/posts/Leveraging-SerializeReference-for-Flexible-Commands-in-Unity-Game-Development/)
- [Value Providers in Unity](/posts/Value-Providers-in-Unity/)
- [Watchers](/posts/Watchers/)
- [Gbros Toolkit](/toolkit/)

## Resources

- [UniTask on GitHub](https://github.com/Cysharp/UniTask)
- [MonoBehaviour.destroyCancellationToken](https://docs.unity.com/en-us/engine/6000.0/script-reference/unityengine/monobehaviour/destroycancellationtoken)
- [UnityEvent](https://docs.unity.com/en-us/engine/6000.0/script-reference/unityengine/events/unityevent)

