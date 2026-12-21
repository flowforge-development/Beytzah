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
| goals in an order of importance | **goal hierarchy**; **preemptive** or **lexicographic** priorities when a higher goal always wins |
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

### R: Rank the goals

List what you want, most important first. Example: *don't wait a lot*, then *don't
hurt the game*, then *don't spend money*.

The order tells you which exchange rates have to be big. A higher goal's unit should
be worth more than a lower goal's unit near the decision, or the order means nothing.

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

## Worked example: query's transcriber

[query](../query.md) has to transcribe each spoken ask, either on this PC or in the
cloud. Measured on a Ryzen 5 2600:

| | local (faster-whisper small.en) | cloud (cohere/transcribe-2-nano) |
|---|---|---|
| wait, 3-word ask | 2.4 s | 0.45 s |
| wait, 18 s ask | 3.8 s | 0.85 s |
| wait, game running | 15–31 s | same as idle |
| CPU taken from a game | 50–100 core-seconds | none |
| money | $0 | $0.0000083 per second of audio |

**R.** Don't wait a lot, then don't hurt the game, then don't spend.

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
