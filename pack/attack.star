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
