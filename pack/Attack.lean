-- specscore:formalizes feature/conquestor-attack#req:declare
-- Finite model. The action is a declaration, not a damage calculation.
inductive Rank where | one | two | three
inductive Target where | settlement | city | metropolis
inductive Slot where | ready | spent
  deriving DecidableEq
inductive Decision where | spent | own | distant | immune | level | declared
  deriving DecidableEq

structure Facts where
  rank : Rank
  target : Target
  adjacent : Bool
  enemy : Bool

structure Outcome where
  decision : Decision
  slot : Slot
  events : List Facts

def eligible : Rank → Target → Bool
  | .two, .settlement | .three, .settlement | .three, .city => true
  | _, _ => false

def step (f : Facts) (s : Slot) : Outcome :=
  if s == .spent then ⟨.spent, s, []⟩
  else if !f.enemy then ⟨.own, s, []⟩
  else if !f.adjacent then ⟨.distant, s, []⟩
  else match f.target with
    | .metropolis => ⟨.immune, s, []⟩
    | t => if eligible f.rank t then ⟨.declared, .spent, [f]⟩ else ⟨.level, s, []⟩

def knightLevel : Rank → Nat
  | .one => 1 | .two => 2 | .three => 3

def habitationLevel : Target → Nat
  | .settlement => 1 | .city => 2 | .metropolis => 3

theorem levelFloor (r : Rank) (t : Target) (a e : Bool) (s : Slot) :
    (step ⟨r,t,a,e⟩ s).decision = .declared →
      knightLevel r ≥ habitationLevel t + 1 := by
  cases s <;> cases a <;> cases e <;> cases t <;> cases r <;> decide

theorem noLevelOne (t : Target) (a e : Bool) (s : Slot) :
    (step ⟨.one,t,a,e⟩ s).decision ≠ .declared := by
  cases s <;> cases a <;> cases e <;> cases t <;> decide

theorem success (r : Rank) (t : Target) (a e : Bool) (s : Slot) :
    (step ⟨r,t,a,e⟩ s).decision = .declared ↔
      s = .ready ∧ e ∧ a ∧ eligible r t := by
  cases s <;> cases a <;> cases e <;> cases t <;> cases r <;> decide

theorem rejection (r : Rank) (t : Target) (a e : Bool) (s : Slot) :
    let out := step ⟨r,t,a,e⟩ s
    out.decision ≠ .declared → out.slot = s ∧ out.events.length = 0 := by
  cases s <;> cases a <;> cases e <;> cases t <;> cases r <;> decide

theorem once (r : Rank) (t : Target) (a e : Bool) (s : Slot) :
    let f : Facts := ⟨r,t,a,e⟩
    let out := step f s
    out.decision = .declared →
      out.events.length = 1 ∧ out.slot = .spent ∧ (step f out.slot).decision = .spent := by
  cases s <;> cases a <;> cases e <;> cases t <;> cases r <;> decide

#print axioms success
#print axioms rejection
#print axioms once
#print axioms levelFloor
#print axioms noLevelOne

def Facts.key (f : Facts) : String :=
  let r := match f.rank with | .one => "1" | .two => "2" | .three => "3"
  let t := match f.target with
    | .settlement => "settlement" | .city => "city" | .metropolis => "metropolis"
  String.intercalate " " [r, t, if f.adjacent then "adjacent" else "distant",
    if f.enemy then "enemy" else "own"]

def slotName : Slot → String
  | .ready => "ready" | .spent => "spent"

def reason : Decision → String
  | .spent => "spent" | .own => "own" | .distant => "distant"
  | .immune => "protected" | .level => "level" | .declared => "declared"

-- specscore:formalizes feature/conquestor-attack#req:siege
def siege (power base guard : Nat) : Bool :=
  base != 3 && decide (0 < base + guard) && decide (power > base + guard)

theorem siegeLaw (p b g : Nat) :
    siege p b g = true ↔ (b ≠ 3 ∧ 0 < b + g) ∧ p > b + g := by
  simp [siege]

theorem cutSupply (used lost : Nat) :
    (used + 1) + lost = used + (lost + 1) := by omega

-- specscore:formalizes feature/conquestor-attack#req:field
def remaining (rank : Nat) := rank - 1
theorem fieldLoss (rank : Nat) (h : 0 < rank) :
    (remaining rank = 0 ↔ rank = 1) ∧ remaining rank + 1 = rank := by
  unfold remaining
  omega

def advance (guards : List Nat) (leader : Nat) : Option Nat :=
  if guards.any (fun g => remaining g > 0) then none else some leader

theorem hold (guards : List Nat) (leader : Nat) :
    advance guards leader = none ↔ ∃ g ∈ guards, remaining g > 0 := by
  simp [advance, Nat.pos_iff_ne_zero]

-- specscore:formalizes feature/conquestor-attack#req:garrison
def admits (home inside arriving : Nat) : Bool := home == 0 || inside + arriving ≤ home

theorem garrisonFits (home inside arriving : Nat) (isHome : 0 < home)
    (h : admits home inside arriving = true) : inside + arriving ≤ home := by
  simp [admits] at h
  omega

theorem fullHome (home inside arriving : Nat) (isHome : 0 < home) (full : home ≤ inside)
    (someone : 0 < arriving) : admits home inside arriving = false := by
  simp [admits]
  omega

def main (args : List String) : IO Unit := do
  if args == ["garrison"] then
    for home in [:4] do
      for inside in [:5] do
        for arriving in [1:6] do
          IO.println s!"{home} {inside} {arriving} {admits home inside arriving}"
    return
  if args == ["siege"] then
    for p in [:49] do
      for b in [:4] do
        for g in [:49] do
          IO.println s!"{p} {b} {g} {siege p b g} {remaining (g % 4)}"
    return
  for r in [Rank.one, .two, .three] do
    for t in [Target.city, .settlement, .metropolis] do
      for a in [true, false] do
        for e in [true, false] do
          for s in [Slot.ready, .spent] do
            let f : Facts := ⟨r,t,a,e⟩
            let o := step f s
            let ev := o.events.map fun x => "conquestor-attack#req:declare attack.declared " ++ x.key
            IO.println (String.intercalate "|" ([f.key ++ " " ++ slotName s,
              reason o.decision, slotName o.slot] ++ ev))
