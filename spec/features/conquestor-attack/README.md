---
format: https://specscore.org/feature-specification
status: Implementing
---

# Feature: Conquestor structure attack

> [SpecsCore.**Studio**](https://specscore.studio): | [Explore](https://specscore.studio/app/github.com/sneat-games/hextlers-ext-conquestor/spec/features/conquestor-attack?op=explore) | [Edit](https://specscore.studio/app/github.com/sneat-games/hextlers-ext-conquestor/spec/features/conquestor-attack?op=edit) | [Ask question](https://specscore.studio/app/github.com/sneat-games/hextlers-ext-conquestor/spec/features/conquestor-attack?op=ask) | [Request change](https://specscore.studio/app/github.com/sneat-games/hextlers-ext-conquestor/spec/features/conquestor-attack?op=request-change) |
**Status:** Implementing
**Source Ideas:** —

## Summary

Check a knight’s proposed attack against a single structure.

## Problem

A player needs to know whether a declaration is legal and why. A creator needs a reproducible counterexample when a change disagrees with that rule. This is a draft Conquestor experiment from [§16](https://github.com/sneat-games/hextlers/blob/892badbc95e16f8582d4790f5406fe2fc4f7c954/docs/master-brief.md#16-mandatory-mvp-extension-hextlers-conquestor). The duel declares intent. The match layer resolves a successful siege.

## Behavior

#### REQ: declare

Stable identifier `conquestor-attack#req:declare`. Consider one knight, one target and one action slot. The scenario fixes the knight as active and controlled by the acting player on their turn. It supplies level 1, 2 or 3, target settlement, city or metropolis, adjacent or distant, enemy or own, and ready or spent. In a real match only the authority may derive these facts. They are fixture inputs here.

A knight must be at least one level higher than the habitation. Settlements are level one, cities level two and metropolises level three. No level-one knight can declare an attack. A metropolis is always protected. Prove the level floor and level-one exclusion in Lean for this rule and the [host test override](https://github.com/sneat-games/hextlers/blob/892badbc95e16f8582d4790f5406fe2fc4f7c954/spec/features/override-example/README.md).

Evaluate in this order, stopping at the first rejection. Go rejects spent slots before invoking Starlark. The pack chooses the remaining reasons for ready slots. Compare 72 host results, including 36 evaluations of the pack.

| Condition | Decision |
| --- | --- |
| Slot spent | spent |
| Own structure | own |
| Distant | distant |
| Metropolis | protected |
| Level below 2 for a settlement, or below 3 for a city | level |
| Otherwise | declared |

A declaration consumes the slot and emits exactly one `attack.declared` event tied to this rule and the original facts. The count of such events is the draft `conquestor.declarations` metric. It does not measure wins or destruction. Rejections preserve state and produce no events. Repeating an accepted command on the resulting state returns spent. Invalid inputs are errors outside the gameplay domain.

#### REQ: check

Execute the embedded pack headlessly with read-only facts. Reject invalid proposals and interpreter errors without partial effects. The CLI must report a machine-readable decision, next slot and ordered events for a valid scenario, even when denied. Invalid input or validation failure must return non-zero. Validation compares every decision, slot and event outcome to an executable Lean model and fails on missing, duplicate, malformed or extra rows.

#### REQ: siege

On a player's turn either move one knight by ID or move an entire army one road to a friendly or empty neighbouring site. Join any friendly knights already there. Entering a friendly habitation reinforces its defence, within the limits of a [garrison](#req-garrison). Use a flag showing the sum of all defending ranks. Movement spends a turn and never includes an attack.

Sum all friendly ranks directly connected to the enemy target by one road each. Any player’s road qualifies. A chain never qualifies. Require strictly greater strength than the habitation level plus every defending rank. Metropolises are immune. For a structure also require the selected duel to approve the combined power capped at three against the base target. An override replaces that primitive. Two level-one knights beat a bare settlement. A lone one cannot. Always raze a conquered habitation. Resolve the whole garrison under the field rule.

On their turn any player can instead delete one own road. Lose the piece permanently. Never return it to supply, shift it or refund it. Building a new road later requires a fresh piece. Derive a new menu on every turn.

#### REQ: garrison

Knights start outside, at a corner. A knight can then move into a friendly habitation, which holds one knight per level: a settlement one, a city two and a metropolis three. Count knights, not ranks. A full habitation admits nobody. Offer the move of a whole army only when all of its knights fit. A corner outside holds any number, and leaving a habitation is always possible.

A habitation can become smaller after its knights moved in. For example, the barbarians turn a city with two knights into a settlement. Both knights stay and defend it. No other knight enters until there is room.

The garrison defends its own habitation with every rank, ready or not. Its knights also count as attackers on a target one road away, as before.

#### REQ: displace-outside

In classic Cities games with progress decks, Standard's rule for [displacing a knight](https://github.com/sneat-games/hextlers-ext-standard/blob/main/spec/features/local-match/README.md#req-displace) also applies with this pack. A ready knight outside walks any distance along its owner's roads to a corner with one weaker rival knight. The rival moves away, or returns to the supply if no free corner can be reached. This uses the one maneuver of the turn, exactly like a move, an attack or chasing the robber, and recruiting closes it.

A move never displaces a knight inside a habitation, or one of several knights on a corner. They leave only by an attack, a card or their owner's choice. The attack rules in this document stay as they are.

For example, Ann's knight of rank two can displace Ben's lone knight of rank one three roads away. She can also defeat it when it stands one road away, and then it dies. She cannot do both in one turn. A second knight beside Ben's makes displacing impossible.

#### REQ: field

An army outside a habitation has defence equal to its combined ranks. Apply the same road, strength and one-action rules, independently of structure overrides. A tie fails. Empty sites are never targets. Apply losses individually to every defeated knight, including garrisons. Rank one dies. Ranks two and three change colour and lose exactly one rank, staying on site with the same ID. Conversion always succeeds. There is no separate knight stock limit.

If any defenders survive, attackers stay put. Otherwise advance the knight with lowest ID on the lowest contributing site. A captured site belongs to the winner in either case. Other participants do not move. Use unique positive knight IDs. Zero selects the whole army for movement and indicates no advance for battle. The Standard match supplies a fresh board, unique direct edges, the selected duel callback returning Boolean and one action per turn. Both profiles include the Cities & Knights development provider. Across 48 turns total ranks cannot exceed 48, starting from no knights and adding at most one per turn.

## Acceptance Criteria

### AC: field

**Given** a stronger adjacent army, **when** resolving battle, **then** remove every rank one and convert each rank two or three to one or two. Check mixed and total losses, movement of an individual or group, both ownerships, identity and garrison destruction.

### AC: siege

**Given** power and defence ranks zero through 48 and bases zero through three, **when** checking all 9,604 combinations, **then** Lean agrees with Starlark. Reject tie, empty-target and demotion mutations. Verify combined adjacent attacks, chain exclusion and permanent road loss.

### AC: garrison

**Given** homes at levels zero through three, zero through four knights inside and one through five arriving, **when** checking all 100 combinations, **then** Lean agrees with Starlark. Reject a mutation that admits any army while one place is free. **When** a level-three knight stands in a settlement, **then** a level-one knight cannot join it. **When** two knights stand beside a city with one knight, **then** either can enter and the pair cannot. Two knights in a settlement can both leave.

### AC: boundaries

**Given** an adjacent enemy target and a ready slot, **when** levels one through three are tried, **then** only levels two and three can attack a settlement, only three can attack a city and none can attack a metropolis. Own, distant and spent cases follow the stated precedence. A level-one attack on an adjacent enemy metropolis returns protected. Totals across the domain must be 36 spent, 18 own, 9 distant, 3 protected, 3 level and 3 declared.

### AC: transaction

**Given** successful and rejected declarations, **when** applied, **then** only success consumes the slot and emits one event, the declaration metric counts one under the selected rule, unrelated rules contribute zero, and another attempt after success emits nothing. Invalid proposals, a load() attempt or exhausted execution limits fail without changing state.

### AC: differential

**Given** the 72 distinct valid tuples, **when** the executable Lean model and embedded Starlark rule run, **then** every keyed result agrees, exactly three cases declare and a perturbed result fails. Lowering the Starlark city threshold must independently fail the comparison. The citation gate must fail for dangling Lean and Starlark targets. The Lean model proves the success condition, rejection safety and no second declaration.

### AC: journey

**Given** a built hextler binary, **when** a creator validates the pack then tries adjacent enemy cities at levels two and three, **then** validation succeeds, the first is refused for level, the second yields one declaration and spent state, and invalid input exits non-zero. No account or service is required once dependencies are installed.

- `hextler attack 2 city adjacent enemy ready` uses positional level, target, distance, ownership and slot in that order. Exit 0 for any well-formed game decision. JSON has `decision`, `slot` and an `events` array. Each event supplies `rule`, `kind` and `facts` in original argument order.
- `hextler validate` from the trusted repository root requires the pinned Lean 4.36.0 on PATH and the model source. Exit 0 with JSON counts `cases`, `evaluations` and `declared` on agreement. Missing tools, errors and invalid invocations exit non-zero with a diagnostic on stderr.
- Reject a binary whose embedded attack.star differs from the checkout, a different Lean version, incomplete proofs or new theorem axioms. Run GitHub CI read-only without secrets. Its always-evaluated ci-ok job fails unless every required job succeeds.

Example for `hextler attack 3 city adjacent enemy ready` (all facts are strings)

```json
{"decision":"declared","slot":"spent","events":[{"rule":"conquestor-attack#req:declare","kind":"attack.declared","facts":["3","city","adjacent","enemy"]}]}
```

The event records the four immutable facts. The fifth argument is the slot's prior state, always ready on declaration.

## Open Questions

What rebuilding costs best balance the local rules?

---
*This document follows the https://specscore.org/feature-specification*
