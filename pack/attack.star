# specscore:implements feature/conquestor-attack#req:declare
# The host supplies validated strings and owns the slot and event log.
def propose(level, target, distance, owner):
    if owner == "own":
        return "own"
    if distance == "distant":
        return "distant"
    if target == "metropolis":
        return "protected"
    required = 3 if target == "city" else 2
    if int(level) < required:
        return "level"
    return "declared"

# specscore:implements feature/conquestor-attack#req:siege
# The board host supplies unique, undirected road edges between neighbours.
def siege(power, base, guard):
    return base != 3 and power > base + guard

def campaign(s, ask):
    player = s["p"]
    sites = s["sites"]
    out = []
    for a, b, owner in s["roads"]:
        if owner == player:
            out.append(["remove", a, b])
    for target, site in enumerate(sites):
        owner, base, _, guard = site
        if not base or owner == player:
            continue
        force = []
        for a, b, _ in s["roads"]:
            if a != target and b != target:
                continue
            i = b if a == target else a
            if sites[i][0] == player and sites[i][3]:
                force.append(i)
        power = 0
        for i in force:
            power += sites[i][3]
        if siege(power, base, guard):
            kind = "city" if base == 2 else "settlement"
            if ask("attack", str(min(3, power)), kind, "adjacent", "enemy"):
                out.append(["attack", min(force), target, power, base + guard, sorted(force)])
    return out

# Only consume a fresh entry from campaign. The caller commits the new board atomically.
def resolve(s, move):
    kind, a, b = move[:3]
    player = s["p"]
    if kind == "remove":
        s["roads"].remove([a, b, player])
        s["lost"][player] += 1
    elif kind == "attack":
        sites = s["sites"]
        owner, home, knight, level = sites[a]
        sites[b] = [owner, 0, knight, level]
        sites[a] = [owner if home else 0, home, 0, 0]
    else:
        fail("unknown combat action")
