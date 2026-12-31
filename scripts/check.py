"""Run this extension against an isolated copy of the exact reviewed host."""
import hashlib
import itertools
import re
from collections import Counter
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PACK = ROOT / "pack"
ID = "conquestor"
RULE = "conquestor-attack#req:declare"
ACTION = "attack"
FILES = ["manifest.json", ACTION + ".star", ACTION.capitalize() + ".lean"]


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def run(*cmd, cwd=ROOT, failure=None):
    child = subprocess.run(cmd, cwd=cwd, timeout=120, text=True, capture_output=True,
                           env=dict(os.environ, GOWORK="off", GOTOOLCHAIN="local"))
    if failure:
        require(child.returncode and failure in child.stderr and not child.stdout,
                f"Expected failure {failure}: {child}")
    else:
        require(child.returncode == 0, f"{cmd}: {child.stderr} {child.stdout}")
    return child.stdout.strip()


def fingerprint():
    digest = hashlib.sha256()
    for name in FILES:
        data = (PACK / name).read_bytes()
        digest.update(str(len(data)).encode() + b":" + data)
    return digest.hexdigest()


def verify(work, host):
    require(run("git", "rev-parse", "HEAD", cwd=host) == (ROOT / "host.txt").read_text().strip(),
            "Use the exact commit from host.txt")
    require(not run("git", "status", "--porcelain", cwd=host), "Use a clean host")
    sha = (ROOT / "host.txt").read_text().strip()
    run("git", "merge-base", "--is-ancestor", sha, "origin/main", cwd=host)
    links = re.findall(r"github\.com/sneat-games/hextlers-go/(?:tree|blob)/([0-9a-f]{40})",
                       (ROOT / "README.md").read_text())
    require(links and set(links) == {sha}, "Incorrect host reference in README.md")
    require(sorted(p.name for p in PACK.iterdir()) == sorted(FILES), "Unexpected pack contents")
    manifest = json.loads((PACK / FILES[0]).read_text())
    require(manifest["id"] == ID and manifest["rule"] == RULE, "Wrong pack identity")
    require(manifest["proofs"] == ["success", "rejection", "once", "levelFloor", "noLevelOne"], "Proof requirements changed")
    for filename, tag in zip(FILES[1:], ("# specscore:implements", "-- specscore:formalizes")):
        path = "pack/" + filename
        require(f"{tag} feature/{RULE}" in (ROOT / path).read_text().splitlines(), path)
        require("spec/features/" + RULE in run("specscore", "code", "deps", "--check", "--path", path).split(), path)
    require(manifest["action"]["metric"] == "conquestor.declarations", "Wrong metric")
    require("-- specscore:formalizes feature/conquestor-attack#req:field" in (PACK / "Attack.lean").read_text(), "Missing field model")
    archive = work / "host.tar"
    run("git", "archive", "--output", archive, sha, "go.mod", "go.sum", "lean-toolchain",
        "cmd", "engine", "match", "packs", cwd=host)
    run("tar", "-xf", archive, cwd=work)
    destination = work / "packs" / ID
    # Delete only the bundled snapshot in the disposable archive.
    shutil.rmtree(destination)
    shutil.copytree(PACK, destination)
    # specscore:verifies feature/conquestor-attack#ac:siege
    shutil.copy(ROOT / "scripts/siege.go", work)
    model = run("lean", "-DwarningAsError=true", "--run", "pack/Attack.lean", "siege")
    rows = run("go", "run", "siege.go", cwd=work)
    changed = run("go", "run", "siege.go", "mutant", cwd=work)
    require(len(rows.splitlines()) == 9604 and model.endswith("\n"+rows), "Siege mismatch")
    require("3 2 1 false 0" in rows.splitlines() and "3 2 1 true 0" in changed.splitlines()
            and rows != changed, "Missing tie mutant")
    for mutant in ("demote", "empty"):
        require(run("go", "run", "siege.go", mutant, cwd=work) != rows, mutant)
    # specscore:verifies feature/conquestor-attack#ac:garrison
    model = run("lean", "-DwarningAsError=true", "--run", "pack/Attack.lean", "garrison")
    rows = run("go", "run", "siege.go", "garrison", cwd=work)
    require(len(rows.splitlines()) == 100 and model.endswith("\n"+rows), "Garrison mismatch")
    require("2 1 2 true" in run("go", "run", "siege.go", "crowd", cwd=work).splitlines()
            and "2 1 2 false" in rows.splitlines(), "Missing crowd mutant")
    shutil.copy(ROOT / "scripts/board.star", work)
    run("go", "run", "siege.go", "boards", cwd=work)
    proof = work / "Check.lean"
    proof.write_text((PACK/"Attack.lean").read_text() + "\n" + "\n".join(
        "#print axioms " + n for n in ("hold", "fieldLoss", "siegeLaw", "cutSupply", "garrisonFits", "fullHome")))
    verified = run("lean", "-DwarningAsError=true", proof, cwd=work)
    for name in ("hold", "fieldLoss", "siegeLaw", "cutSupply", "garrisonFits", "fullHome"):
        ax = "propext, Quot.sound" if name == "cutSupply" else "propext, Classical.choice, Quot.sound"
        require(f"'{name}' depends on axioms: [{ax}]" in verified.splitlines(), name)
    print("9604 strength and loss cells, 100 garrisons, army examples and four negative controls passed")
    cli = work / "hextler"

    def compile_cli():
        run("go", "build", "-o", cli, "./cmd/hextler", cwd=work)

    compile_cli()
    selected = json.loads(run(cli, "compose", cwd=work))
    pins = {item["id"]: item["sha256"] for item in selected["packs"]}
    require(selected["actions"][ACTION] == RULE and pins[ID] == fingerprint(), "Wrong compiled pack")
    run(cli, ACTION, "invalid", cwd=work, failure="expected")
    report = json.loads(run(cli, "validate", ACTION, cwd=work))
    require(report == {"cases":72, "evaluations":36, "declared":3}, report)
    # Independent examples catch matching model and policy mistakes.
    domains = selected["inputs"][ACTION]
    counts = Counter()
    accepted = set()
    for args in itertools.product(*domains, ("ready", "spent")):
        result = json.loads(run(cli, ACTION, *args, cwd=work))
        counts[result["decision"]] += 1
        rank, target, distance, owner, slot = args
        expected = ("spent" if slot == "spent" else "own" if owner == "own" else
                    "distant" if distance == "distant" else "protected" if target == "metropolis" else
                    "level" if int(rank) < {"settlement":2, "city":3}[target] else "declared")
        require(result["decision"] == expected, (args, expected, result))
        if result["events"]:
            accepted.add(args)
            require(result["events"] == [{"rule": RULE, "kind": "attack.declared",
                                           "facts": list(args[:-1])}] and result["slot"] == "spent", args)
        else:
            require(result["slot"] == args[-1], args)
    require(counts == {"spent":36,"own":18,"distant":9,"protected":3,"level":3,"declared":3}, counts)
    require(accepted == {(r, t, "adjacent", "enemy", "ready") for r, t in
                         [("2","settlement"), ("3","settlement"), ("3","city")]}, accepted)
    # Mutate only the scratch copy and rebuild. A stale-source error is insufficient.
    policy = destination / FILES[1]
    policy.write_text(policy.read_text().replace("3 if target", "2 if target", 1))
    compile_cli()
    run(cli, "validate", ACTION, cwd=work, failure="2 city adjacent enemy ready: model")
    print(ID, pins[ID], report, "semantic mutation rejected")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python3 scripts/check.py PATH_TO_CLEAN_HOST")
    require(run("specscore", "--version") == "0.68.1", "Expected Specs Core CLI 0.68.1")
    require(run("go", "env", "GOVERSION") == "go1.27.3", "Expected Go 1.27.3")
    run("specscore", "spec", "lint", "--severity", "warning")
    run("specscore", "code", "deps", "--check")
    with tempfile.TemporaryDirectory() as work:
        verify(Path(work), Path(sys.argv[1]).resolve())
