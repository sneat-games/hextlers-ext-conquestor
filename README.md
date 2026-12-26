# Hextlers · Conquestor

The source repository for the `conquestor` extension to [Hextlers](https://github.com/sneat-games/hextlers). The working title may change before release. This is a trusted, early rule experiment. No marketplace listing or playability claim.

A knight needs at least one level more than the habitation. A settlement requires level two or three, a city requires three, and a metropolis stays protected. The knight must be adjacent and the target must belong to another player. This action declares an attack. It never destroys a building. The pinned host provides the [Cities & Knights](https://github.com/sneat-games/hextlers-ext-cities-and-knights) capabilities.

| Contract | Source |
| --- | --- |
| Human examples | [conquestor-attack#req:declare](spec/features/conquestor-attack/README.md) |
| Interface | [Manifest](pack/manifest.json) |
| Formal model | [Lean 4](pack/Attack.lean) |
| Policy | [Starlark](pack/attack.star) |
| Conformance | [Tests](scripts/check.py) and [host revision](host.txt) |

## Verify a trusted checkout

Use Go 1.27.3, Lean 4.36.0, Specs Core CLI 0.68.1 and Python 3.10 or later. Give the check a clean Hextlers checkout at [the exact host commit](https://github.com/sneat-games/hextlers/tree/892badbc95e16f8582d4790f5406fe2fc4f7c954). The first run may download Go dependencies.

```sh
python3 scripts/check.py /path/to/hextlers
```

The check copies the host into a temporary directory, substitutes this pack, builds the real hextler CLI and verifies the selected fingerprint against the files here. Lean and Starlark must agree on all 72 attack fixtures with three declarations. A second build deliberately changes the policy and must fail at the expected input. The model's proofs do not cover the runtime. Never run untrusted models on a machine with credentials.

## Contributing

Update the requirement, manifest revision, proofs, policy and counterexamples together. Use a reviewed pull request with green CI. Coordinate changes to the game lock separately after merge. Keep the host pinned to a reviewed main revision. See [the product record](https://github.com/sneat-games/hextlers/blob/main/docs/progress.md) for milestones and reviews. Source is licensed under [AGPL-3.0-only](LICENSE). No third-party art or branding rights are granted.
