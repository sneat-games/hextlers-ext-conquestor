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

A player needs to know whether a declaration is legal and why. A creator needs a reproducible counterexample when a change disagrees with that rule. This is a draft Conquestor experiment from [§16](https://github.com/sneat-games/hextlers/blob/892badbc95e16f8582d4790f5406fe2fc4f7c954/docs/master-brief.md#16-mandatory-mvp-extension-hextlers-conquestor). It resolves no damage.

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

## Acceptance Criteria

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

How should adjacency be derived across board edges, when is the slot renewed and what costs, defences, damage and reconstruction make play fair? Evaluate [the proposed destruction and knight relocation](https://github.com/sneat-games/hextlers/blob/892badbc95e16f8582d4790f5406fe2fc4f7c954/docs/decisions.md#d7-proposed-conquest-outcome--2026-12-26) after successful conquest in M3b. These are outside this declaration experiment.

---
*This document follows the https://specscore.org/feature-specification*
