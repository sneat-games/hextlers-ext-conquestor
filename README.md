# Hextlers · Conquestor

The source repository for the `conquestor` extension to [Hextlers](https://github.com/sneat-games/hextlers). The working title may change before release. This is a trusted, early rule experiment. No marketplace listing or playability claim.

In a duel a knight needs at least one level more than the habitation. A settlement requires level two or three, a city requires three, and a metropolis stays protected. The knight must be adjacent and the target must belong to another player. This action declares an attack. It never destroys a building. The pinned host provides the [Cities & Knights](https://github.com/sneat-games/hextlers-ext-cities-and-knights) capabilities.

| Contract | Source |
| --- | --- |
| Human examples | [conquestor-attack#req:declare](spec/features/conquestor-attack/README.md) |
| Interface | [Manifest](pack/manifest.json) |
| Formal model | [Lean 4](pack/Attack.lean) |
| Policy | [Starlark](pack/attack.star) |
| Conformance | [Tests](scripts/check.py) and [host revision](host.txt) |

In a [combined siege](spec/features/conquestor-attack/README.md#req-siege) add directly connected attackers, regardless of road owner. Beat the habitation plus its guard. Resolve every defender, including guards. Rank one dies, stronger knights lose one rank and change colour. Only advance the lead knight if none survive. Move a knight or the whole army across a direct road on its own turn. A settlement [holds](spec/features/conquestor-attack/README.md#req-garrison) one knight, a city two and a metropolis three. A player may sacrifice an owned road on their own turn. The separate siege comparator checks all 9,604 strength cases and 100 garrisons, including a tie mutant. The original CLI exercises the duel alone.

## Verify a trusted checkout

Use Go 1.27.3, Lean 4.36.0, Specs Core CLI 0.68.1 and Python 3.10 or later. Give the check a clean Hextlers checkout at [the exact host commit](https://github.com/sneat-games/hextlers-go/tree/df98adfd390d9d9b231ffdfb16336c6422f20439). The first run may download Go dependencies.

```sh
python3 scripts/check.py /path/to/hextlers
```

The check exports the exact host commit into a temporary directory, substitutes this pack, builds the real hextler CLI and verifies the selected fingerprint against the files here. The host and Starlark together must agree with Lean on all 72 attack fixtures with three declarations. Only 36 ready slots invoke Starlark. The bundled CLI runs from a temporary host root. Use the Python command above in this repository. A second build deliberately changes the policy and must fail at the expected input. The model's proofs do not cover the runtime. Never run untrusted models on a machine with credentials.

## Contributing

Update the requirement, manifest revision, proofs, policy and counterexamples together. Use a reviewed pull request with green CI. Coordinate changes to the game lock separately after merge. Keep the host pinned to a reviewed main revision. See [the associated rules and engine repository](https://github.com/sneat-games/hextlers-go) for the public host. Source is licensed under [AGPL-3.0-only](LICENSE). No third-party art or branding rights are granted.

## Review evidence

[First review](https://github.com/sneat-games/hextlers-ext-conquestor/commit/fa271e572ce8ec6f4191ace3628d7ea7943aa8b4#commitcomment-217291715) and [verification](https://github.com/sneat-games/hextlers-ext-conquestor/commit/2ce27c8ca21c0a462cd94da9a8ddd91ec7b87f67#commitcomment-217291801) by Claude Opus 5.6 on 2026-12-26. Fixed the host pin mismatch, enforced ancestry and checked literal moves and refusal counts. Follow-up checks verify every decision, invalid input and the metric name against an exported host commit. Full host safety, metrics and citation probes live in [the pinned host suite](https://github.com/sneat-games/hextlers-go/blob/df98adfd390d9d9b231ffdfb16336c6422f20439/scripts/check.sh). The CI workflow retains the host’s exact action SHAs. Version labels are omitted to avoid unverified mappings.
