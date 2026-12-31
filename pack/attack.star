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
    return base != 3 and base + guard > 0 and power > base + guard

# specscore:implements feature/conquestor-attack#req:field
def remaining(rank):
    return max(0, rank - 1)

def strength(army):
    power = 0
    for _, rank in army:
        power += rank
    return power

# specscore:implements feature/conquestor-attack#req:garrison
# A home holds one knight per level: settlement 1, city 2, metropolis 3.
# A corner outside holds any number.
def admits(home, inside, arriving):
    return not home or inside + arriving <= home

def transfers(s, a, b):
    player = s["p"]
    src, dst = s["sites"][a], s["sites"][b]
    if src[0] != player or dst[0] not in (0, player):
        return []
    army = src[2]
    home, inside = dst[1], len(dst[2])
    choices = [["move", a, b, kid] for kid, _ in army] if admits(home, inside, 1) else []
    if len(army) > 1 and admits(home, inside, len(army)):
        choices.append(["move", a, b, 0])
    return choices

def campaign(s, ask):
    player = s["p"]
    sites = s["sites"]
    out = []
    for a, b, owner in s["roads"]:
        if owner == player:
            out.append(["remove", a, b])
        out.extend(transfers(s, a, b))
        out.extend(transfers(s, b, a))
    for target, site in enumerate(sites):
        owner, base, defenders = site
        if owner in (0, player):
            continue
        force = []
        for a, b, _ in s["roads"]:
            if a != target and b != target:
                continue
            i = b if a == target else a
            if sites[i][0] == player and sites[i][2]:
                force.append(i)
        power = 0
        for i in force:
            power += strength(sites[i][2])
        guard = strength(defenders)
        if not siege(power, base, guard):
            continue
        if base:
            structure = "city" if base == 2 else "settlement"
            if ask("attack", str(min(3, power)), structure, "adjacent", "enemy") != True:
                continue
        survivors = [[kid, remaining(rank)] for kid, rank in defenders if remaining(rank)]
        kind = "attack" if base else ("capture" if survivors else "defeat")
        source = min(force)
        lead = 0 if survivors else min([k for k, _ in sites[source][2]])
        out.append([kind, source, target, power, base + guard, sorted(force), lead, survivors])
    return out

def transfer(sites, a, b, who):
    src, dst = sites[a], sites[b]
    dst[0] = src[0]
    dst[2].extend([knight for knight in src[2] if not who or knight[0] == who])
    src[2] = [knight for knight in src[2] if who and knight[0] != who]
    if not src[1] and not src[2]:
        src[0] = 0

# Only consume a fresh entry from campaign. The caller commits atomically.
def resolve(s, move):
    kind, a, b = move[:3]
    player = s["p"]
    sites = s["sites"]
    if kind == "remove":
        s["roads"].remove([a, b, player])
        s["lost"][player] += 1
    elif kind == "move":
        transfer(sites, a, b, move[3])
    elif kind in ("attack", "defeat", "capture"):
        sites[b] = [player, 0, [list(k) for k in move[7]]]
        if move[6]:
            transfer(sites, a, b, move[6])
    else:
        fail("unknown combat action")
