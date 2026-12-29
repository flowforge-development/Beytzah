# read — choosing between options when many things matter at once

The read framework is a way to pick between two (or more) options when several things
pull in different directions: speed against money, quality against effort, comfort
against risk. Most people do it by feel: hold all the variables in mind, give each a
weight, and see where things tip. This page writes that feeling down so it can be
checked, repeated, and handed to a program.

The name spells the steps: **R**ank, **E**xchange, **A**dd, **D**ecide.

## What it is called

The parts have standard names, which helps when looking things up:

| part | standard name |
|---|---|
| goals with weights of importance | **goal hierarchy** with **cardinal weights**; when one goal always wins outright, **preemptive** or **lexicographic** priorities |
| goals made of subgoals | a **goal tree**, **value tree**, or **objectives hierarchy** |
| how much a goal is on your mind, from what happened before | **salience** |
| weights learned from how things actually turned out | **learning from feedback**: online learning, multiplicative weights, a bandit / reinforcement-learning reward |
| a "fine" line and a "too much" line for each goal | **aspiration level** and **tolerance**; aiming for "good enough" is **satisficing** |
| turning every variable into one unit | a **common currency**; the unit chosen is the **numéraire** |
| how many units of one thing are worth one unit of another | an **exchange rate**, **marginal rate of substitution**, or **shadow price** |
| adding the converted costs, weighted by rank | **weighted goal programming**; more broadly **multi-criteria decision analysis** (MCDA) |
| the point where two options cost the same | the **break-even** or **indifference point** |
| deliberately favouring one side | a **bias**, an **asymmetric weight**, or a thumb on the scale |
| re-deciding as conditions change | **receding-horizon planning**; in control engineering, **model predictive control** (MPC) |

It is not a mean. A mean treats every variable alike. Here the goal hierarchy sets
how much each variable counts, and only the part of a variable past its "fine" line
counts at all.

## The steps

### R: Rank the goals, with weights

List what you want, most important first, and give each goal a **weight**: its share
of what matters, as a percentage. Example: *don't wait a lot* 70 %, *don't hurt the
game* 25 %, *don't spend money* 5 %.

**A rank is a weight, not just a position.** First, second and third say nothing about
the distances between them, and the distances decide things:

| goals in order | weights A | weights B |
|---|---|---|
| don't wait a lot | 50 % | 98 % |
| don't hurt the game | 30 % | 1.9 % |
| don't spend money | 20 % | 0.1 % |

Both columns have the same order, but they make different decisions. Under A, a
little money can outweigh a little waiting; under B it almost never can. Sometimes
the gap between neighbours on the hierarchy is vast: in the worked example below,
the wait mattered about 1000× more than the money. An order can't be compressed out
of the weights; it is only their shadow. Write the weights.

The weights set the exchange rates in the next step: a goal with a bigger weight
makes its units cost more.

### E: Exchange everything into one unit

Pick one unit to measure everything in, usually the top goal's (seconds of waiting,
say). Then convert every other variable into it with an exchange rate:

```text
cost in seconds = amount × rate
  money:  dollars × (seconds a dollar is worth)   e.g. 1 s of waiting = $0.005, so $1 = 200 s
  CPU:    core-seconds taken ÷ cores               the share of the machine a game loses
```

This step is the number line you see: once everything is in one unit, every variable
is a point on the same line, and the ratios between the points are the weights.

If a goal has a "fine" line, count only the part past it:

```text
cost = max(0, amount − fine) × rate
```

Waiting 0.3 s when anything under 1 s feels instant costs nothing.

### A: Add up each option

For each option, add its converted costs:

```text
total(option) = Σ  max(0, amountᵢ − fineᵢ) × rateᵢ
```

### D: Decide, and decide again

Take the option with the smaller total. When the options depend on a quantity (the
length of an ask, the size of a file, the distance to drive), find the **break-even**,
the value where the totals are equal. Then:

- **Bias.** To favour one side, move the switch point on purpose. "Take the break-even
  and double it" keeps the cheap option for anything up to twice the fair switch point.
- **Decide again.** The numbers move: load, prices, the network, how tired you are.
  Re-solve with the current numbers each time instead of following a plan made
  earlier. That is what doing it "while moving" is.

## The unclear variable is usually an exchange rate

If you feel the pull toward one side but can't say what you're biasing toward, the
missing piece is almost always an exchange rate: how much of one goal you would give
up for one unit of another. To find it, ask at the switch point:

> "Would I pay **x** to save **y**?"

Raise or lower x until the answer flips. That x / y is the rate.

## Check whether the rate even matters

Before arguing about a rate, multiply it by 10 and divide it by 10. If the decision
doesn't flip, the rate doesn't matter here and the choice is robust. A ×2 bias only
changes anything when the two sides are within a factor of 2 of each other.

## Goals are recursive

A goal is made of subgoals, and the subgoals are real goals too, with their own
weights. *Don't wait a lot* splits into *transcription is fast* and *the answer is
fast*; *transcription is fast* splits again into *the request is quick* and *the
audio is short*. The same R E A D applies at every level. It's a tree, and context
decides which part of the tree you're standing in.

A subgoal's weight is a share of its parent's, so a leaf's real weight is the product
of the shares down its path:

```text
W(leaf) = share(root→a) × share(a→b) × … × share(→leaf)
```

If *don't wait* is 70 % of the top, and *transcription is fast* is 40 % of *don't
wait*, then transcription speed carries 0.70 × 0.40 = 28 % of the whole decision.
Every leaf's weight comes from the goals above it.

Constraints are recursive too. A hard limit at any level (a deadline, "never delete
the user's files") removes options before the weights are used, at that level and
every level below it.

## The flow formula: weights learned from what actually paid off

People tune these weights by feel, from memory: what mattered last time, what hurt,
what paid off. A program can do the same thing on purpose. Two signals set each
goal's weight:

1. **Salience.** How much the goal has been in play recently. Recent mentions,
   decisions and outcomes count more than old ones. This is the
   [decay](decay.md) accumulator: every event adds to the goals it touched, and old
   events fade by a factor λ each step.
2. **Return on investment (ROI).** What effort spent on a goal actually returned,
   measured after the fact. A goal whose effort keeps paying off gains weight; one
   that soaks up effort and returns little loses it.

```text
salience   s(g) = Σ over past events e touching g:  λ^(now − tₑ) · rₑ
                  rₑ = the measured return of e (ROI), or 1 if only the mention is known

share      share(g) = s(g) / Σ s(siblings of g)              a percentage among its siblings
weight     W(leaf)  = Π share along the path from the root    (goals are recursive)

choose     a* = argmax over allowed actions a of
                Σ over leaves:  W(leaf) · gain_leaf(a)  −  Σ costs(a) in the common unit
                allowed = every action that breaks no hard constraint at any level

repeat     after every step: record what happened (rₑ), update s, re-solve
```

- **Cold start.** With no history yet, start from weights stated by hand (the R step),
  and let history take over as evidence builds up. One way: count the hand weights as
  a few pretend past events.
- **Measuring the return is the hard part.** Salience alone only says what was on your
  mind. It's the ROI that says what was worth it. Without honest return measurements,
  this formula learns habits, not priorities.
- **The aim.** An agent that can map the goals, subgoals and constraints of a task in
  one pass, weighted from real outcomes, would spend its effort where it returns the
  most, and skip what doesn't. That is the case for the flow formula. It hasn't been
  built or tested yet: it's a design to try, and the first test is whether learned
  weights beat hand-set ones on real tasks.

## Worked example: query's transcriber

[query](../../query/query.md) has to transcribe each spoken ask, either on this PC or in the
cloud. Measured on a Ryzen 5 2600:

| | local (faster-whisper small.en) | cloud (cohere/transcribe-2-nano) |
|---|---|---|
| wait, 3-word ask | 2.4 s | 0.45 s |
| wait, 18 s ask | 3.8 s | 0.85 s |
| wait, game running | 15–31 s | same as idle |
| CPU taken from a game | 50–100 core-seconds | none |
| money | $0 | $0.0000083 per second of audio |

**R.** Don't wait a lot, then don't hurt the game, then don't spend, with the money
far below the other two. How far below turns out not to matter (see D).

**E.** Seconds of waiting is the unit. Pricing a second of waiting at half a cent, the
cloud's cost is 0.0000083 ÷ 0.005 = 0.0017 s per second of audio. A game loses
(core-seconds ÷ 12 cores) machine-seconds.

**A.** For a 3-word ask: local = 2.4 s; cloud = 0.45 s + 0.002 s.
For an 18 s ask: local = 3.8 s; cloud = 0.85 s + 0.03 s.
While gaming: local = 15–31 s + 4–8 s of the game's machine time; cloud is
unchanged.

**D.** There is no break-even: the cloud is cheaper at every length. Its money cost
is 100 to 1000× smaller than the wait it saves, so no ×2 bias (or ×10) could flip it.
Test the rate: a second worth a tenth of the price ($0.0005) still leaves the cloud
ahead at every length. Decision: cloud only. Total spend at normal use is about 10 to
40 cents a month.

The lesson: the money felt like it mattered until it was put on the same line as the
wait. Then it was a speck next to it. Converting first is what showed that.

## Pitfalls

- **Counting one thing twice.** If "slow" and "annoying" are the same cost, convert it
  once.
- **Mixed units.** Every term in a total must be in the chosen unit before adding.
- **Old numbers.** Rates and measurements drift. Measure again when the decision
  matters, or let the program update them from real results.
- **Hard limits are not costs.** If something must never happen (a deadline, a safety
  line), don't give it a rate. Remove the options that break it first, then run R E A D
  on what is left.
