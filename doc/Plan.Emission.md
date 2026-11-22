---
id:            MISSION-DRAFT-emission
title:         Emission Plan
genre:         Plan
scope:         project
project:       Mission
language:      en
status:        Draft
provenance:
  assistant:   claude-opus-5-5 (OpenCode)
relates-to:
  - MISSION-0001
  - SPECOPS-0001
decisions:
  - MISSION-D3
  - MISSION-DRAFT-emission-D1
  - MISSION-DRAFT-emission-D2
  - MISSION-DRAFT-emission-D3
  - MISSION-DRAFT-emission-D4
  - MISSION-DRAFT-emission-D5
  - MISSION-DRAFT-emission-D6
  - MISSION-DRAFT-emission-D7
  - MISSION-DRAFT-emission-D8
  - MISSION-DRAFT-emission-D9
  - MISSION-DRAFT-emission-D10
  - MISSION-DRAFT-emission-D11
  - MISSION-DRAFT-emission-D12
open-questions:
  - MISSION-DRAFT-emission-O1
  - MISSION-DRAFT-emission-O2
  - MISSION-DRAFT-emission-O3
  - MISSION-DRAFT-emission-O4
  - MISSION-DRAFT-emission-O5
  - MISSION-DRAFT-emission-O6
cites:
  - title:    M68000 Family Programmer's Reference Manual
    locator:  Bcc, DBcc and the condition codes
    external: true
  - title:    Linear Scan Register Allocation
    locator:  Poletto and Sarkar, ACM TOPLAS 21(5), 1999
    external: true
  - title:    AsmJit
    locator:  the Compiler emitter and its register allocator
    external: true
  - title:    PeachPy
    locator:  virtual registers and calling-convention adaptation
    external: true
  - title:    Cranelift, Part 2 — Compiler Efficiency, CFGs, and a Branch Peephole Optimizer
    locator:  the MachBuffer and branch handling during emission
    external: true
---

# Emission: Development Plan

This plan makes Mission emit code. It takes steps 1 to 3 of the Roadmap of
[MISSION-0001](Arch.Mission.md) (inventory allocation, instruction emission,
construct emission) and settles that record's open questions MISSION-O3,
MISSION-O4, MISSION-O5 and MISSION-O6 far enough for a first version. Its
first target is the Motorola 68000, not x86-64: SpecOps's x86 module cannot
yet encode the instructions Mission needs, while its M68K module loads,
covers the whole 68000 base set, and needs only a few repairs. The plan ends with a Sega
Genesis demo built through Mission, in a sibling repository. It assumes the
SpecOps design in [SPECOPS-0001](../../specops/doc/Arch.SpecOps.md).

## Problem

At commit `8b91886` only labels and code sequences can be emitted
(`inventory.lisp#L62-L84@8b91886`). The inventory creates its tables
(`inventory.lisp:initialize-instance@8b91886`) but cannot allocate a
register, and no construct with control flow has an `emit` method. Nothing
Mission describes can yet become running code.

The encoder beneath Mission is not ready for a modern target either. Probed
in this plan's session against SpecOps at `d17a470`, and for M68K again at
`828d49a`:

- **x86.** The module loads, but `add`, `cmp` and `sub` fail because
  `*x86-layout*` is unbound (SPECOPS-O5), and `mov` and `jb` fail with wrong
  argument counts. Its program model lists eight general registers and no
  vector file. A complete x86-64 encoder is a project of its own.
- **6502.** The module loads, but packs output into 16-bit units
  (SPECOPS-O2), cannot assemble implied-mode instructions such as `INX` and
  `RTS`, and emits nothing for branches to labels. Its three registers are
  not interchangeable, so a 6502 target would force a model of zero-page
  memory as registers before the basics work.
- **M68K.** The module loads, and its registers are described by
  `*m68k-promodel*` (`SPECOPS:mod/arch/m68k/base.lisp#L5-L10@828d49a`). Every
  plain encoding tried was correct: `ADDI.B`, `MOVE.W`, `MOVEQ`, `CMPI.B`,
  `ADD.L`, `MULU`, `RTS` and `NOP`. Branches, `DBcc` and long immediates are
  wrong (see SpecOps prerequisites).
- **Core.** `compose` returns an empty vector, without error, for a
  mnemonic missing from the lexicon (`SPECOPS:src/assembler.lisp:compose@d17a470`).
  The register pool is built empty, and the assembler's program model is
  empty, in each of the x86, 6502 and M68K modules (SPECOPS-D10).

Emission must therefore be built and tested on its own terms, at the level of
instruction forms, and reach encoded bytes on the 68000 once SpecOps's M68K
module is repaired.

## Goals

- Every element except `function-definition` can be emitted: instructions,
  labels, code sequences, guarded sections, conditional branches, counted
  loops and unrolled loops.
- Storage bindings are allocated from abstract domains, honour reserved
  registers, and are released at the end of their lifetimes.
- Constructs are emitted through a small target protocol, so that adding a
  target means implementing a few hooks rather than every construct.
- An M68K target produces SpecOps M68K forms, and, once SpecOps's
  prerequisites land, encodings that match a reference assembler.
- A Square test suite checks emission without depending on SpecOps encoding.
- The worked scenario of MISSION-0001, restated for the 68000, emits the
  forms this plan lists.
- A Genesis demo, built through Mission in a sibling repository, runs in an
  emulator.

## Settled Decisions

Decisions MISSION-DRAFT-emission-D3, MISSION-DRAFT-emission-D4,
MISSION-DRAFT-emission-D5 and MISSION-DRAFT-emission-D6 were chosen by the
steward in this plan's session, as were the choice of target
(MISSION-DRAFT-emission-D1), the address domain (MISSION-DRAFT-emission-D2)
and the place of the Genesis work (MISSION-DRAFT-emission-D12). The others
are proposals made while planning, for the steward to confirm or correct. Alternatives are *Recorded* where they were discussed
in that session, and *Reconstructed* otherwise.

### MISSION-DRAFT-emission-D1 — The Motorola 68000 is the first target

**Status:** Proposed
**Context:** Mission needs a target whose encoder works, so that emission can
be proven end to end without building an assembler at the same time. The
target should also exercise Mission's model: real register allocation,
counted loops, condition codes.
**Decision:** The first target is the 68000, through SpecOps's M68K module.
It has eight general data registers and seven usable address registers,
condition codes that map directly onto MISSION-D8's keywords, and a native
decrement-and-branch (`DBcc`) for counted loops. Its code can be
position-independent through `BRA`, `BSR` and PC-relative addressing, which
avoids needing absolute label addresses from SpecOps. It also runs on
accessible hardware: the Sega Genesis, through emulators.
**Alternatives:** Recorded: x86-64, deferred because SpecOps's x86 module
cannot encode the instructions needed and completing it is a large project;
the 6502, deferred because its registers would force a memory-as-registers
model for the zero page at once, its NES programs need absolute addresses,
and its module has more basic defects; s390x, deferred because programs must
be run on a mainframe, which is far less accessible than an emulator. The
6502 remains a strong later test of portability, because it differs so much
from the 68000.

### MISSION-DRAFT-emission-D2 — Address registers are a domain

**Status:** Proposed
**Context:** The 68000 divides its registers into data registers and address
registers, which instructions do not treat alike. MISSION-D3's domains
(`:gpr`, `:simd`, `:predicate`, `:stack`, `:any`) cannot say that a binding
holds an address.
**Decision:** `:address` joins the shared domain vocabulary. This amends
MISSION-D3; once this record is accepted, MISSION-0001 is updated to list
it. A target without separate address registers resolves `:address` to the
same registers as `:gpr`. On the 68000, `:gpr` resolves to `D0`–`D7` and
`:address` to `A0`–`A6`; `A7` is the stack pointer and is always reserved.
**Alternatives:** Recorded: letting each target define domains of its own,
set aside by the steward in favour of adding `:address` to the shared
vocabulary, which keeps bindings portable.

### MISSION-DRAFT-emission-D3 — A narrow target protocol carries architecture differences

**Status:** Proposed
**Context:** A guarded section, a branch or a counted loop has the same
structure on every target; only a few primitives differ, such as the
conditional jump mnemonic or the loop tail. MISSION-O6 asks where such
differences live.
**Decision:** `emit` methods for constructs are portable. They call a small
set of generic functions, the target protocol, specialized on subclasses of
`inventory`: `emit-jump`, `emit-branch-if`, `emit-move`, `emit-loop-head`,
`emit-loop-tail` and `condition-mnemonic`. A target is an inventory subclass
with methods for these, plus `resolve-domain`. A target may still specialize
a construct's `emit` where its structure differs.
**Alternatives:** Recorded: per-target `emit` methods for every construct,
simpler at first but repeating each construct's structure per target;
dispatching the hooks on the SpecOps assembler class instead of the
inventory.

### MISSION-DRAFT-emission-D4 — Domains resolve through a Mission generic with target methods

**Status:** Proposed
**Context:** A binding names a domain; emission needs registers. SpecOps's
register pool is built empty at `d17a470`, `locate` reads the program model
as a property list while the pool builder expects register-file objects
(SPECOPS-D10, SPECOPS-O6), and the x86 module's program model lacks its
vector registers. In the 6502 and M68K modules the assembler's program model
is empty altogether (`asm-pmodel` returns nil, at `828d49a` for M68K), so
there is nothing in SpecOps from which a domain's registers could be read.
MISSION-O3 asks how domains reach register files.
**Decision:** Mission defines `resolve-domain`, of an inventory and a domain,
returning the target's registers for that domain in allocation order.
Reserved registers are removed by the inventory, which takes them from an
initarg and from the target's fixed reservations (the 68000's `A7`). Mission
moves onto SpecOps's register pool when the pool works.
**Alternatives:** Recorded: repairing SpecOps's pool first and resolving
domains through it from the start, set aside so that emission does not wait
on that work.

### MISSION-DRAFT-emission-D5 — Bindings are allocated by their owner, otherwise on first use

**Status:** Proposed
**Context:** The worked scenario of MISSION-0001 allocates the working
coordinates when an instruction first uses them, though no construct declares
them. MISSION-O4 asks when bindings are released.
**Decision:** A construct allocates the bindings it owns on entry to its
`emit` and releases them on exit: those in `acon-bindings`, a counted loop's
counter and carried bindings. A binding first met in an instruction operand
is allocated then and released when the innermost enclosing construct
finishes. Within that rule a released register is free for the next
allocation; sharing between live bindings and coalescing are left to
MISSION-DRAFT-emission-O3.
**Alternatives:** Recorded: strict ownership, where referring to a binding no
enclosing construct declares is an error, set aside by the steward because
the worked scenario would need rewriting.

### MISSION-DRAFT-emission-D6 — Running out of registers signals an error

**Status:** Proposed
**Context:** A domain can run out of free registers. Spilling to the stack
needs stack addressing per target and a choice of victim.
**Decision:** In this plan, allocation from an exhausted domain signals a
condition, `domain-exhausted`, naming the binding, the domain and the
registers in use. Spilling by priority comes later (MISSION-DRAFT-emission-O3).
**Alternatives:** Recorded: spilling the lowest-priority live binding now,
set aside by the steward as more work than a first version needs.

### MISSION-DRAFT-emission-D7 — The inventory is changed in place

**Status:** Proposed
**Context:** MISSION-D5 has `emit` return the inventory as its second value,
which allows either changing it or returning a changed copy (MISSION-O5).
Its tables are hash tables.
**Decision:** Emission changes the inventory in place and returns it. A
`copy-inventory` function is added when speculative emission (trying two
layouts and keeping the better) needs one. No two emissions share an
inventory.
**Alternatives:** Reconstructed: copying the inventory at every construct,
which makes backtracking free but costs a copy per construct.

### MISSION-DRAFT-emission-D8 — Emission still ends in list forms

**Status:** Proposed
**Context:** The steward intends SpecOps to accept instruction objects as
well as lists (MISSION-O2), but `compose` accepts only symbols and lists at
`d17a470`.
**Decision:** An `assembly-instruction` is lowered to a SpecOps list form,
and `emit` returns a flat list of forms and label symbols. Passing objects to
SpecOps is revisited when SpecOps accepts them.
**Alternatives:** Reconstructed: defining an object protocol in SpecOps
first, which would put SpecOps work ahead of this plan.

### MISSION-DRAFT-emission-D9 — The inventory makes fresh labels

**Status:** Proposed
**Context:** Every guarded section, branch and loop needs labels, and nested
or repeated constructs must not collide, either with each other or with
labels the user writes.
**Decision:** The inventory keeps a counter, and `fresh-label` returns a new
keyword built from the reserved prefix `∘○`, a stem and the counter, such as
`:∘○guard-3`. The prefix, two APL characters a user is unlikely to type, is
documented as reserved: user labels must not begin with it. Generated labels
are therefore unique within one emission and cannot collide with user labels.
An `assembly-label` written by the user keeps its name.
**Alternatives:** Reconstructed: uninterned symbols, unique without a
counter but unreadable in test expectations and listings; plain stems such as
`:guard-3`, which can collide with a user's label of the same name; recording
user labels in the inventory and skipping colliding counter values, which
needs every user label seen before any is generated.

### MISSION-DRAFT-emission-D10 — Required features are checked when an instruction is lowered

**Status:** Proposed
**Context:** An `assembly-instruction` lists the ISA features it needs
(`ains-features`). Encoding an instruction the target lacks would produce
wrong bytes or, given `compose`'s behaviour, none.
**Decision:** Lowering checks each required feature with SpecOps's `extn-p`
on the inventory's assembler and signals an error naming the instruction and
the missing feature.
**Alternatives:** Reconstructed: leaving the check to SpecOps, which checks
only instructions whose specifications declare `:for-types`, as few do
(SPECOPS-0001, "Specification design").

### MISSION-DRAFT-emission-D11 — Tests run against a test target

**Status:** Proposed
**Context:** Emission must be testable before SpecOps's M68K module is
repaired, and tests should not fail because of encoder defects outside
Mission.
**Decision:** The test system `mission/test`, under the Square standard,
defines a minimal subclass of SpecOps's `assembler` and a matching inventory
subclass with known register lists and hook methods. Construct tests compare
emitted forms with expected forms. M68K tests compare forms first, and
encodings once SpecOps assembles them, checked against a reference
assembler such as vasm or GNU binutils for m68k.
**Alternatives:** Reconstructed: testing only through SpecOps encodings,
which would block on SpecOps and blur which repository a failure belongs to.

### MISSION-DRAFT-emission-D12 — The Genesis kit and demos live in a sibling repository

**Status:** Proposed
**Context:** A Genesis program needs much that is not Mission: the ROM header
and vector table, video set-up, tile and palette data and tools to make it.
**Decision:** A sibling repository holds a Genesis development kit: SpecOps
manifests for the ROM header and vector table, tools for tile and palette
data, and demos built with Mission. It has a Compass namespace of its own,
federated with MISSION and SPECOPS. Mission carries only demos that are not
tied to a console (MISSION-DRAFT-emission-O5). Repairs to SpecOps are made
in the SpecOps repository.
**Alternatives:** Recorded: a demo directory inside Mission, rejected by the
steward as too complex and specific to the Genesis to belong to Mission.

## SpecOps prerequisites

The work below is done in the SpecOps repository, under SPECOPS-O5, and is
listed here because the M68K steps of the Roadmap depend on it. Each item was
observed in this plan's session at `d17a470`, and the M68K items again at
`828d49a`.

- **Label displacements are two's complement, in bytes, from the target's PC
  base.** `SPECOPS:src/assembler.lisp:locate-relative@d17a470` encodes a
  negative offset as sign and magnitude (`2^(n-1)` plus the offset's
  magnitude), counts it in the assembler's units (16-bit words on the 68000)
  rather than bytes, and measures it from the start of the instruction. The
  68000 wants a two's complement byte displacement from PC+2, so the base is a
  fact of each assembler. A backward branch of one unit in a 16-bit field
  yields `#x8001`. This is a defect of the core, affecting backward branches
  in every module.
- **Bcc is encoded correctly.** The `b` family
  (`SPECOPS:mod/arch/m68k/ops.lisp#L655-L662@828d49a`) uses the mask
  `0101CCCC`, the `Scc` and `DBcc` group; `Bcc` is `0110CCCC`. `BNE` to a
  label currently yields `#x5600 #x8001`, wrong in both words.
- **DBcc takes a label.** The `db` family
  (`SPECOPS:mod/arch/m68k/ops.lisp#L614-L620@828d49a`) accepts only an
  immediate displacement. DBRA is spelled `:dbf` in the module
  (`SPECOPS:mod/arch/m68k/ops.lisp#L622-L627@828d49a`); `:dbra` is not an
  accepted spelling.
- **Long immediates are two words.** `(:subi :l 40 :d2)` yields `#(1154 40)`,
  with a one-word immediate.
- **Flat binary output.** A program can be written as a flat image at an
  origin, so that the Genesis kit can place its header and vectors with
  manifests.
- **Unknown mnemonics are errors.** `compose` should signal an error for a
  mnemonic missing from the lexicon, not return an empty vector
  (MISSION-DRAFT-emission-O1).

## Inventory protocol

Added to `inventory.lisp`:

- `allocate` *binding inventory* — give the binding a free register of its
  resolved domain, recording the assignment and committing the register.
  Signals `domain-exhausted` when none is free (MISSION-DRAFT-emission-D6).
- `resolve` *binding inventory* — the register assigned to the binding,
  allocating it first if it is unowned and not yet assigned
  (MISSION-DRAFT-emission-D5).
- `release` *binding inventory* — free the binding's register and remove its
  assignment.
- `resolve-domain` *inventory domain* — the registers of a domain, in
  allocation order, before reservations are removed (MISSION-DRAFT-emission-D4).
- `fresh-label` *inventory stem* — a new label keyword with the reserved
  prefix `∘○` (MISSION-DRAFT-emission-D9).

The inventory gains a reservations list (an initarg, merged with the target's
fixed reservations), a label counter, and a stack of scopes recording which
bindings each construct allocated on first use, so that they can be released
when it finishes. Allocation takes the first free register in domain order;
the role of priority in choosing among free registers is
MISSION-DRAFT-emission-O4.

## Operand lowering

An `assembly-instruction` lowers to a form headed by its mnemonic, followed by
its width keyword if it has one, then its operands in order:

Table: How each operand descriptor lowers into a SpecOps form.

| Descriptor | Lowers to |
|---|---|
| `operand-register` | its register keyword |
| `operand-immediate` | its value |
| `operand-memory` | its memory access scheme object, as SpecOps modules expect |
| `operand-binding` | the register `resolve` returns for its binding |

Operands are written in the target's order: source then destination for the
68000, destination then source for x86. Mission does not reorder them;
portability lives at the level of constructs and the target protocol, not of
single instructions. An instruction's width is its access width and is
independent of its bindings' storage widths (MISSION-D3).

## Construct emission

Each construct is emitted in terms of the target protocol. Labels come from
`fresh-label`.

- **Guarded section:** `emit-branch-if` on the inverse of its condition
  (`invert-condition`) to an end label, the body, the end label.
- **Conditional branch:** with bias `:likely-taken` or `:unknown`,
  `emit-branch-if` on the inverted condition to the fallthrough label, the
  taken path, `emit-jump` to the end label, the fallthrough label and path,
  the end label. With bias `:likely-not-taken`, the taken path is placed out
  of line: `emit-branch-if` on the condition to the taken label, the
  fallthrough path, `emit-jump` to the end label, the taken label and path,
  the end label. A missing fallthrough omits its path and the jump around it.
- **Counted loop:** allocate the counter and carried bindings,
  `emit-loop-head` (counter set-up), the top label, the body, `emit-loop-tail`
  (step the counter and branch back to the top), release. The hooks own the
  counter's convention, so that a target can count down to zero or to −1.
- **Unrolled loop:** for each index below the count, call the processor with
  the index and the templates and emit the code sequence it returns
  (MISSION-D10).

## The M68K target

`inventory-m68k` implements the protocol for SpecOps's M68K module:

Table: Condition keywords and the 68000 branch mnemonics they select.

| Condition | Mnemonic | Condition | Mnemonic |
|---|---|---|---|
| `:zero`, `:equal` | `:beq` | `:not-zero`, `:not-equal` | `:bne` |
| `:below`, `:carry` | `:bcs` | `:above-equal`, `:not-carry` | `:bcc` |
| `:above` | `:bhi` | `:below-equal` | `:bls` |
| `:less` | `:blt` | `:greater-equal` | `:bge` |
| `:greater` | `:bgt` | `:less-equal` | `:ble` |
| `:overflow` | `:bvs` | `:not-overflow` | `:bvc` |
| `:sign` | `:bmi` | `:not-sign` | `:bpl` |

- `emit-jump` is `(:bra label)`.
- `emit-move` is `(:move :l source destination)`, or `:movea` when the
  destination is an address register.
- A counted loop with a known trip count *n* uses `DBRA`, which decrements a
  data register's low word and branches until it reaches −1: `emit-loop-head`
  loads *n*−1 and `emit-loop-tail` is `(:dbf counter top)`. Trip counts above
  65536, and trip counts held in bindings that may be zero, are
  MISSION-DRAFT-emission-O2.
- `resolve-domain` gives `D0`–`D7` for `:gpr` and `A0`–`A7` for `:address`;
  `A7` is a fixed reservation. `:simd` and `:predicate` have no registers.

### Worked scenario on the 68000

The rotation wraparound of MISSION-0001, restated for the 68000. Both copies
of the coordinates are 32-bit `:gpr` bindings, the preserved copy
loop-carried and the working copy allocated on first use; the counter is a
`:gpr` binding. With the counter allocated first, the preserved copy second
and the working copy at first use, emission is to produce:

```lisp
((:move :w 23999 :d0)
 :∘○loop-1
 (:move :l :d1 :d2)
 (:addi :l 12 :d2)
 (:cmpi :b 40 :d2)
 (:bcs :∘○guard-2)
 (:subi :l 40 :d2)
 :∘○guard-2
 (:move :l :d2 :d1)
 (:dbf :d0 :∘○loop-1))
```

The guard's condition `:above-equal` is inverted to `:below`, which selects
`:bcs`. The trip count of 24000 loads as 23999 for `DBRA`. The labels carry
the reserved prefix of MISSION-DRAFT-emission-D9; their stems are
illustrative. The form of the immediate move follows the M68K module once it
is repaired.

## Tensions and Risks

- **Forms can pass while encodings fail.** Until `compose` rejects unknown
  mnemonics, a misspelt mnemonic, such as `:dbra` for `:dbf`, encodes to
  nothing and goes unnoticed. Encoding tests against a reference assembler
  are the guard (MISSION-DRAFT-emission-D11).
- **The domain table duplicates SpecOps.** Mission's `resolve-domain` methods
  repeat register lists that belong in SpecOps's program model, where
  MISSION-O1 would also place bindings. They are to move when SpecOps's pool
  works (MISSION-DRAFT-emission-D4).
- **The prerequisites gate the demo.** Steps 7 and 8 of the Roadmap cannot
  finish before SpecOps's repairs land: the core's label displacements and
  the M68K encodings.
- **Out of scope:** function definitions and calling conventions (MISSION-O7),
  spilling, construction macros, recognizers, x86-64 and 6502 targets, and
  the shmup and April-to-Mission pipeline that follow the demo.

## Open Questions

### MISSION-DRAFT-emission-O1 — Should lowering check mnemonics against the lexicon?

Checking each mnemonic with SpecOps's `of-lexicon` during lowering would
catch misspellings that `compose` passes over silently. But a lexicon may be
incomplete while the target still names the right instruction, as with the
missing x86 `dec` and `jne`. Should the check be on by default, an option, or
left to SpecOps once `compose` signals errors itself?

### MISSION-DRAFT-emission-O2 — How do DBRA loops handle large and zero trip counts?

`DBRA` counts the low 16 bits of a data register down to −1, so it runs its
body at least once and at most 65536 times. A trip count held in a binding
may be zero, which needs a guard before the loop; a count above 65536 needs
nested loops or a `SUBQ`/`BNE` tail on the whole register. Which does the
M68K target choose, and does the counted loop carry a declared range of trip
counts to decide?

### MISSION-DRAFT-emission-O3 — In what order do sharing, coalescing and spilling arrive?

MISSION-DRAFT-emission-D5 frees registers at construct boundaries and
MISSION-DRAFT-emission-D6 stops at exhaustion. Next come letting a rarely
entered guarded section borrow registers live around it, coalescing bindings
whose live ranges do not overlap (the preserved and working coordinates of
the worked scenario), and spilling by priority, perhaps along the lines of
linear-scan allocation (see `cites:`). Which comes first, and which needs
liveness beyond construct scopes?

### MISSION-DRAFT-emission-O4 — What does priority decide when registers are free?

With registers to spare, allocation takes the first free one in domain order,
and priority matters only once spilling exists. Should priority also choose
among free registers, for example keeping high-priority bindings out of
registers that instructions such as `MULU`, `DIVU` or x86 `MUL` use
implicitly?

### MISSION-DRAFT-emission-O5 — What demos ship with Mission?

Console-specific demos belong to their own kits
(MISSION-DRAFT-emission-D12). Mission could still carry demos that need no
hardware: element trees emitted against the test target, as executable
documentation, and small 68000 routines (block fill, block copy, the worked
scenario) whose encodings are checked against a reference assembler. Which,
and do they live in a `demo/` directory or in the test suite?

### MISSION-DRAFT-emission-O6 — How are interrupt handlers written before function definitions exist?

The Genesis demo needs a vertical-blank handler that saves registers and
returns with `RTE`. Function definitions and calling conventions are out of
this plan's scope (MISSION-O7). Is the handler written as raw forms in a code
sequence, or does this plan add a minimal `function-definition` emission for
an interrupt convention?

## Prior Art

Table: Prior systems and what this plan draws from each.

| System | What to draw from |
|---|---|
| AsmJit (see `cites:`) | Virtual registers allocated after the instruction stream is built; the model for operand bindings resolved by the inventory |
| PeachPy (see `cites:`) | Virtual and physical registers mixed in one function; a precedent for calling conventions, deferred here |
| Cranelift's MachBuffer (see `cites:`) | Emitting branches and labels in one pass with targets fixed up afterwards, as SpecOps's `compose` does for labels |
| April's x86 effectors (`APRIL:varray/effectors/x86.lisp@83df098`) | The loop shapes and the coordinate-preservation pattern the worked scenario restates |
| Linear-scan allocation (see `cites:`) | A fast allocator over live intervals, the likely basis for spilling (MISSION-DRAFT-emission-O3) |

## Roadmap

1. **Test system.** Bootstrap `mission/test` under Square, with the test
   assembler and test inventory of MISSION-DRAFT-emission-D11.
2. **Inventory.** Allocation, resolution, release, reservations, domains,
   fresh labels and `domain-exhausted`, tested on the test target.
3. **Instructions.** Operand lowering and the feature check.
4. **Branches.** The target protocol, guarded sections and conditional
   branches, on the test target.
5. **Loops.** Counted and unrolled loops, on the test target.
6. **The M68K target.** `inventory-m68k`, the `:address` domain, and a test
   that the worked scenario emits the forms above.
7. **Encodings.** Once SpecOps's prerequisites land, M68K encoding tests,
   cross-checked with a reference assembler.
8. **The Genesis demo.** In the sibling repository's kit: initialization,
   a palette and tiles, and a vertical-blank loop that reads the joypad and
   moves a sprite, built through Mission and run in an emulator such as
   BlastEm or Genesis Plus GX.

After this plan: the shmup, a Survey of an April-to-Mission pipeline,
spilling, function definitions, and further targets.
