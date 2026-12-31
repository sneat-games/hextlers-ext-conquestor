# specscore:verifies feature/conquestor-attack#ac:field
def yes(*args):
    return True

def no(*args):
    return False

def check(ok):
    if not ok:
        fail("unexpected board")

def run():
    for base in [0, 1, 2, 3]:
        for army in [[[5, 1]], [[6, 2]], [[7, 3]], [[5, 1], [6, 2], [7, 3]]]:
            s = {"p": 1, "roads": [[0, 2, 2], [1, 2, 1]], "lost": [0,0,0],
                 "sites": [[1,1,[[4,3],[2,3]]], [1,0,[[9,3]]], [2,base,army]]}
            hits = [m for m in campaign(s, yes) if m[0] in ("attack", "defeat", "capture")]
            check([m for m in campaign(s, no) if m[0] in ("attack", "defeat", "capture")] == ([] if base else hits))
            if base == 3:
                check(not hits)
                continue
            check(len(hits) == 1 and hits[0][3] == 9)
            def record(*args):
                calls.append(args)
                return True
            calls = []
            campaign(s, record)
            check(calls == ([("attack", "3", "city" if base == 2 else "settlement", "adjacent", "enemy")] if base else []))
            event = str(hits[0])
            resolve(s, hits[0])
            check(str(hits[0]) == event)
            survivors = [[k,r - 1] for k,r in army if r > 1]
            check(s["sites"][2] == [1,0,survivors or [[2,3]]])
            check(s["sites"][0] == [1,1,[[4,3],[2,3]] if survivors else [[4,3]]])
            check(s["sites"][1] == [1,0,[[9,3]]])
    s = {"p": 1,"sites": [[1,0,[[3,2],[5,1]]],[1,3,[[6,2]]],[2,2,[]]],
         "roads": [[0,1,2],[1,2,1]], "lost":[0,0,0]}
    moves = campaign(s,yes)
    check(["move",1,2,6] not in moves)
    check(["remove",0,1] not in moves and ["remove",1,2] in moves)
    check(not [m for m in moves if m[0] == "attack"])
    check(["move",0,1,3] in moves and ["move",0,1,0] in moves)
    resolve(s,["move",0,1,3])
    check(s["sites"][:2] == [[1,0,[[5,1]]],[1,3,[[6,2],[3,2]]]])
    check([m for m in campaign(s,yes) if m[0] == "attack"])
    resolve(s,["move",1,0,0])
    check(s["sites"][:2] == [[1,0,[[5,1],[6,2],[3,2]]],[1,3,[]]])
    resolve(s,["remove",1,2])
    check(s["lost"] == [0,1,0] and s["roads"] == [[0,1,2]])

    s = {"p":1, "sites":[[1,0,[[9,3]]],[0,0,[]]], "roads":[[0,1,1]]}
    check(["move",0,1,9] in campaign(s,yes))
    resolve(s,["move",0,1,9])
    check(s["sites"] == [[0,0,[]],[1,0,[[9,3]]]])

# specscore:verifies feature/conquestor-attack#ac:garrison
def garrisons():
    entries = lambda s: [m for m in campaign(s,yes) if m[0] == "move" and m[2] == 1]
    everyone = [["move",0,1,3],["move",0,1,5],["move",0,1,0]]
    for home, inside, want in [
        (1,[],everyone[:2]), (1,[[6,3]],[]),
        (2,[],everyone), (2,[[6,1]],everyone[:2]), (2,[[6,1],[7,1]],[]),
        (3,[[6,1]],everyone), (3,[[6,1],[7,1]],everyone[:2]), (3,[[6,1],[7,1],[8,1]],[]),
        # A settlement that was a city keeps both knights and admits no more.
        (1,[[6,1],[7,1]],[]),
        # A corner outside takes everyone.
        (0,[[6,1],[7,1],[8,1]],everyone),
    ]:
        s = {"p":1, "sites":[[1,0,[[3,2],[5,1]]],[1,home,inside]], "roads":[[0,1,2]], "lost":[0,0]}
        check(entries(s) == want)
        # Leaving is always possible.
        out = [m for m in campaign(s,yes) if m[0] == "move" and m[1] == 1]
        check(len(out) == len(inside) + int(len(inside) > 1))

run()
garrisons()
