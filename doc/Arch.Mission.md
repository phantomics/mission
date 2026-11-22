---
id:            MISSION-DRAFT-architecture
title:         The Mission Architecture
genre:         Architecture
scope:         project
project:       Mission
language:      en
status:        Draft
provenance:
  assistant:   claude-opus-5-5 (OpenCode)
  session:     ses_1c801b98cffegC65dlgIVdBMGq
relates-to:
  - SPECOPS-0001
  - APRIL-DRAFT-architecture
decisions:
  - MISSION-DRAFT-architecture-D1
  - MISSION-DRAFT-architecture-D2
  - MISSION-DRAFT-architecture-D3
  - MISSION-DRAFT-architecture-D4
  - MISSION-DRAFT-architecture-D5
  - MISSION-DRAFT-architecture-D6
  - MISSION-DRAFT-architecture-D7
  - MISSION-DRAFT-architecture-D8
  - MISSION-DRAFT-architecture-D9
  - MISSION-DRAFT-architecture-D10
  - MISSION-DRAFT-architecture-D11
  - MISSION-DRAFT-architecture-D12
  - MISSION-DRAFT-architecture-D13
open-questions:
  - MISSION-DRAFT-architecture-O1
  - MISSION-DRAFT-architecture-O2
  - MISSION-DRAFT-architecture-O3
  - MISSION-DRAFT-architecture-O4
  - MISSION-DRAFT-architecture-O5
  - MISSION-DRAFT-architecture-O6
  - MISSION-DRAFT-architecture-O7
cites:
  - title:    Faster APL with Lazy Extensions
    locator:  the x86 effectors and their register use
    external: true
  - title:    AsmJit
    locator:  the Compiler emitter and its register allocator
    external: true
  - title:    PeachPy
    locator:  virtual registers and calling-convention adaptation
    external: true
  - title:    Xbyak
    locator:  code generation by subclassing CodeGenerator
    external: true
  - title:    A primer on code generation in Cranelift
    locator:  CLIF and VCode
    external: true
---

# The Mission Architecture

Mission (Machine Instruction Synthesis by Symbolic Intermediate Object Nodes)
is a meta-assembler framework in Common Lisp. Assembly-level constructs (a
counted loop, a guarded correction, a function) are modelled as CLOS objects
composed into trees. Mission synthesizes instruction sequences from those
trees and hands them to SpecOps, which encodes them. This record states the
design the framework is built to: its four class families, the emission
protocol, and how values find registers. It is written against commit
`8b91886`, at which the classes exist and load against SpecOps at `d17a470`,
but emission is implemented only for labels and code sequences. Where the
design and the code differ, the design is the target, and the difference is
an open question or a Roadmap step. The design was worked out in a
conversation (session `ses_1c801b98cffegC65dlgIVdBMGq`) that began from
April's x86 effectors and SpecOps's assembler model.

## Canonical Terms

Table: The terms of this design.

| Term | Definition |
|---|---|
| element | An instance of `assembly-element`: anything that can emit instructions |
| construct | An element that groups other elements and may own storage bindings |
| storage binding | A declared value that needs a physical home during emission, described by role, width, domain, liveness and priority |
| domain | The abstract kind of storage a binding wants: `:gpr`, `:simd`, `:predicate`, `:stack` or `:any` |
| liveness | How long a binding's value must survive: `:loop-carried`, `:intra-iteration`, `:constant` or `:scoped` |
| operand descriptor | An object naming what one instruction operand refers to: a register, an immediate, a memory access scheme, or a storage binding |
| inventory | The compute resources attached to one assembler for one emission: the assembler itself, the binding assignments, the registers in use, spills and stack depth |
| emission | Walking an element tree with an inventory to produce instruction forms for SpecOps |
| recognition | The inverse of emission: recovering an element tree from instruction forms |
| bias | A construct's hint about which path usually runs, used for code layout |

## Thesis / Concerns

**Thesis.** The assembler macro is too weak a unit of abstraction for
generated low-level code. Register pressure, value lifetimes, branch bias and
instruction availability are properties of structures larger than an
instruction, such as a loop and the values it carries. If those structures are
CLOS classes, then multiple dispatch, method combination and mixins can make
code-generation decisions that a macro assembler leaves to the programmer, and
the same description can be emitted for several instruction sets.

**Concerns**, by stakeholder:

- *Application authors* (April first, other code generators later) need a
  vocabulary for loops, branches and preserved values that does not commit
  them to particular registers or to one instruction set.
- *Architecture authors* need to add a target by specializing a bounded set of
  methods, building on the instruction encodings and register files SpecOps
  already has.
- *Users running generated code* need it to respect each platform's reserved
  registers and available extensions, and to fail clearly when it cannot.
- *Future analysis tools* need the structures to be recognizable in existing
  machine code, so that the model can serve disassembly as well as synthesis.

## Influences

- **April's x86 effectors** (see [APRIL-DRAFT-architecture](../../april/doc/Arch.April1e.md)
  and the April paper in `cites:`). Each virtual-array node contributes a
  closure that returns instructions, and the closures are concatenated into
  one kernel (`APRIL:varray/effectors/x86.lisp@83df098`). Contributes: the
  test case, mixing a packed coordinate vector with array elements of other
  widths, and the coordinate-preservation pattern that became the storage
  binding. Rejected: fragments with no representation of what flows between
  them, a fixed set of registers shared by convention, and dependence on
  SBCL's VOP machinery. The future of the effectors is
  APRIL-DRAFT-architecture-O5.
- **SpecOps** ([SPECOPS-0001](../../specops/doc/Arch.SpecOps.md)).
  Contributes: list forms as assembly input (SPECOPS-D2), width as an
  explicit operand (SPECOPS-D3), which Mission's `:b`/`:w`/`:d`/`:q`
  instruction widths follow, symbolic binding of registers drawn from a pool
  (SPECOPS-D10), memory access schemes as operand objects, and the aim of
  duplex specification (SPECOPS-D8), which motivates recognition.

**Comparable systems.** These embed assemblers or code generators in a host
language. They were surveyed in a discussion before the design session, and
some of their features influenced the design: virtual operands resolved to
physical registers by an allocator, as in AsmJit, became the operand binding
(MISSION-DRAFT-architecture-D3), and calling-convention adaptation, as in
PeachPy, shaped `function-definition`. They are not recorded as influences
in full; the steward should confirm what else, if anything, was taken from
them or deliberately not followed.

- **AsmJit** (see `cites:`), whose Compiler emitter takes virtual registers
  and maps them to physical ones after the code is serialized.
- **PeachPy** (see `cites:`), which mixes virtual and physical registers in
  one function and adapts functions to several calling conventions.
- **Xbyak** (see `cites:`), in which code is generated by subclassing a code
  generator and writing assembly in its methods, so that the class is the
  emitter rather than the structure being emitted.
- **Cranelift** (see `cites:`), which lowers its intermediate form into a
  virtual-register code form before allocation, the compiler-side precedent
  for the inventory's role.

## Settled Decisions

These record choices visible in the code at `8b91886`, or made in the design
session and not yet built. Each record's Alternatives names its source:
*Recorded*, for an alternative discussed in the design session
(`ses_1c801b98cffegC65dlgIVdBMGq`) or in the implementation session that
wrote the code at `8b91886`, which has no recorded identifier; or
*Reconstructed*, for one inferred while drafting this record, for the steward
to confirm or correct.

### MISSION-DRAFT-architecture-D1 — Mission synthesizes and SpecOps encodes

**Status:** Proposed
**Context:** Structured instruction sequences need an encoder beneath them.
April's effectors use SBCL's assembler through VOP definitions, which ties
them to SBCL on x86-64. SpecOps encodes instructions for many architectures
in portable Common Lisp, but has no constructs larger than an instruction.
**Decision:** Mission is a separate system, `mission.asd:mission@8b91886`,
that depends on `specops` and uses its package. It owns the structural model
and the emission protocol; SpecOps owns instruction encoding, register files
and architecture facts. Applications such as April build Mission element
trees and do not call SpecOps encoders directly.
**Alternatives:** Recorded: rebuilding April's effectors on a better
assembler inside April, rejected because the framework is to be generally
useful and not designed only for April's kernels. Reconstructed: adding the
constructs to SpecOps itself, which would enlarge a core that SPECOPS-D1
keeps small and freestanding.

### MISSION-DRAFT-architecture-D2 — Constructs are CLOS objects composed into trees

**Status:** Proposed
**Context:** April's effectors compose by concatenating instruction lists
returned by closures. Nothing records how one fragment's output feeds the
next, so composition is all or nothing, and no fragment can be inspected
after it is made.
**Decision:** Every unit of generated code is an instance of a subclass of
`elements.lisp:assembly-element@8b91886`: an instruction, a label, or a
construct that contains further elements. Element trees are ordinary data;
they can be built, inspected and transformed before emission.
**Alternatives:** Recorded: April's closure protocol, rejected for the
reasons above; conventional assembler macros, the baseline the framework is
meant to improve on. Reconstructed: a flat instruction-level intermediate
form with optimization passes, as in compiler back ends, which would lose the
structure recognition depends on.

### MISSION-DRAFT-architecture-D3 — Values are storage bindings with abstract domains

**Status:** Proposed
**Context:** April's kernels keep a copy of the coordinate vector in `XMM0`
and move it in and out of a working register on every iteration, a manual
answer to register pressure. Where such a value should live depends on the
architecture and on what else is live. Values must be named without naming
registers.
**Decision:** A value is an `operands.lisp:storage-binding@8b91886` with a
role, a width, a domain, a liveness class and a priority. Instructions refer
to it through an `operand-binding`, and the inventory gives it a physical
location during emission. Domains are abstract (`:gpr`, `:simd`,
`:predicate`, `:stack`, `:any`), and each assembler maps them to its own
register files, so a binding written once is portable across instruction
sets. A binding's width is its storage width; an instruction's width is its
access width and may be narrower.
**Alternatives:** Recorded: bindings naming concrete register files,
rejected by the steward in favour of the indirection, for cross-ISA
portability; fixed register conventions as in April; full compiler-style
register allocation over data flow, set aside as heavier than the problem
needs, since the constructs already state lifetimes.

### MISSION-DRAFT-architecture-D4 — The inventory carries the assembler and the allocation state of one emission

**Status:** Proposed
**Context:** Emission needs both what the target offers (register files,
extensions, reserved registers) and what is in use at this point. The first
is fixed for an assembler; the second changes as emission proceeds and must
not be shared by emissions running at once.
**Decision:** `inventory.lisp:inventory@8b91886` holds a back-reference to
the SpecOps assembler together with the mutable state: assignments of
bindings to registers, the registers committed, spills, and stack depth. It
is the "inventory of system capabilities" for one emission, and code reaches
the assembler only through it. Architectures may subclass it.
**Alternatives:** Recorded: a separate architecture-context object and
allocation-state object, both passed to `emit`; keeping the allocation state
on the assembler, rejected because concurrent emissions would interfere; an
inventory that is pure data with the assembler passed separately, rejected
by the steward as less convenient, since an inventory always belongs to one
assembler.

### MISSION-DRAFT-architecture-D5 — Emission is one generic function of element and inventory

**Status:** Proposed
**Context:** Each construct emits different instructions, and the same
construct emits different instructions on different architectures (a loop
tail is `DEC`/`JNZ` on x86 and `SUBS`/`B.NE` on AArch64).
**Decision:** `inventory.lisp:emit@8b91886` takes an element and an
inventory and returns two values: a list of instruction forms and the
inventory after emission. Methods specialize on the element class, and on
the inventory class where a target differs. Constructs emit their children
by calling `emit` recursively. The default method
(`inventory.lisp#L58-L60@8b91886`) signals an error naming the classes, so an
unimplemented combination fails loudly.
**Alternatives:** Recorded: `(emit element context state)`, made redundant by
MISSION-DRAFT-architecture-D4; `(emit element assembler inventory)`, rejected
for the same reason.

### MISSION-DRAFT-architecture-D6 — Code sequences accept raw SpecOps forms

**Status:** Proposed
**Context:** Writing every instruction as an object is verbose, and much code
needs no binding resolution at all.
**Decision:** The items of a `elements.lisp:code-sequence@8b91886` may be
elements, raw SpecOps instruction lists such as `(:add :d :c 12)`, or bare
symbols taken as labels. Emission passes lists and symbols through unchanged
(`inventory.lisp#L66-L84@8b91886`). Raw forms can be replaced by instruction
objects gradually, and the framework never requires it.
**Alternatives:** Recorded: requiring element objects everywhere, rejected as
an obstacle to prototyping. Concise construction is instead to come from
macros that expand into element trees (Roadmap).

### MISSION-DRAFT-architecture-D7 — Labels are elements

**Status:** Proposed
**Context:** SpecOps takes labels as bare symbols in an instruction list. A
bare symbol cannot carry a scope or be reasoned about by the structural layer.
**Decision:** `elements.lisp:assembly-label@8b91886` is a direct subclass of
`assembly-element` with a name and a scope (`:local` or `:global`). It
contains nothing and owns no bindings, so it is not a construct, and it emits
no machine code, so it is not an instruction. It emits its name as a bare
symbol.
**Alternatives:** Recorded: passing bare symbols only, rejected by the
steward because a label class helps with processing larger code segments,
such as checking branch targets and counting references.

### MISSION-DRAFT-architecture-D8 — Branch conditions are portable flag-state keywords

**Status:** Proposed
**Context:** Branches test the outcome of an earlier comparison. Some
architectures branch on flags set by a separate instruction; others combine
compare and branch.
**Decision:** A condition is a keyword naming a flag state (`:zero`,
`:below`, `:above-equal`, `:not-equal` and so on). The instruction that sets
the flags is a separate element before the branch. Each architecture maps the
keywords to its condition codes, and `inventory.lisp:invert-condition@8b91886`
gives the inverse used to skip a body. Its default method covers a portable
set of conditions; architecture-only conditions, such as x86 parity, are
inherently specific to their target.
**Alternatives:** Recorded: a condition as a comparison together with its
operands, so that the branch emits both compare and jump; a condition as an
object of its own class hierarchy that the branch delegates to. Both were
rejected for one reason: they couple the test to the branch, which not every
architecture does.

### MISSION-DRAFT-architecture-D9 — Guarded sections are distinct from conditional branches

**Status:** Proposed
**Context:** A short, rarely executed correction (a wraparound, a bounds or
overflow fix) is a common pattern in generated code. It can be written as a
conditional branch with no fallthrough, but only by inverting the condition
in the reader's head.
**Decision:** `elements.lisp:guarded-section@8b91886` states the condition
under which its body runs, with a bias of `:likely-entered`,
`:likely-skipped` or `:unknown`. It emits a forward jump on the inverted
condition over the body. `elements.lisp:conditional-branch@8b91886` remains
for a fork between two substantial paths.
**Alternatives:** Recorded: a constructor function returning a
`conditional-branch` with nil fallthrough, rejected because the two read
differently where they are built and will have different recognition
signatures.

### MISSION-DRAFT-architecture-D10 — Unrolled loops expand through a functional processor over templates

**Status:** Proposed
**Context:** Unrolling repeats a body with variations: a tail iteration that
handles a partial vector, staggered loads and computes, shifting offsets. A
counted loop iterates at run time with a branch back; an unrolled loop has no
branch and produces different code.
**Decision:** `elements.lisp:unrolled-loop@8b91886` is its own construct with
a list of template code sequences, a count, and a processor function called
with the iteration index and the templates. For each iteration the processor
returns a code sequence, choosing among the templates and returning a changed
copy where needed; it never mutates a template. Unrolled and counted loops
compose, as in a counted loop whose body is an unrolled loop.
**Alternatives:** Recorded: a code sequence whose items are generated
programmatically, with no unrolled-loop construct, rejected by the steward in
favour of a loop instance with a base code sequence and a processor; a
processor that changes the template in place, rejected by the steward in
favour of copies, whose cost is small at practical unroll counts; a single
template, widened by the steward to a list the processor chooses from.
Reconstructed: a flag on `counted-loop`, which would mix two constructs that
emit fundamentally different instruction streams.

### MISSION-DRAFT-architecture-D11 — Data declarations are outside Mission

**Status:** Proposed
**Context:** Generated code references constants, such as precomputed delta
vectors and wraparound masks, that must be placed relative to the code.
**Decision:** Mission synthesizes instruction sequences only. Data layout
belongs to SpecOps's program model, which may gain data-declaration classes
that generalize across instruction sets.
**Alternatives:** Recorded: a `data-constant` element type in Mission,
rejected by the steward as a separate concern served by a separate class
hierarchy.

### MISSION-DRAFT-architecture-D12 — Recognition is the inverse protocol of emission

**Status:** Proposed
**Context:** SpecOps aims for duplex specifications that both assemble and
disassemble (SPECOPS-D8). The properties that drive synthesis (carried
bindings, trip counts, bias) are the ones an analysis of existing code would
want to recover, for example the structure of game logic in an old ROM.
**Decision:** `inventory.lisp:recognize@8b91886` takes a construct class, an
assembler and an instruction stream, and is to return a construct and the
remaining stream, or nil. Recognizers are added as methods, not slots, so the
class hierarchy serves both directions unchanged. At `8b91886` the only method
is a stub that returns nil.
**Alternatives:** Reconstructed: a separate recognition model with classes of
its own, which would let the two directions drift apart as separate encoders
and decoders do.

### MISSION-DRAFT-architecture-D13 — Slots are %-prefixed with short class-prefix accessors

**Status:** Proposed
**Context:** Mission's classes sit beside SpecOps's in one package namespace,
and many share slot names (`body`, `condition`, `bias`, `name`).
**Decision:** Slots are named `%name`, and accessors take a short prefix per
class, following SpecOps (`reg-name`, `mas-base`): `ains-` for instructions,
`alab-`, `acon-`, `cseq-`, `cloo-`, `uloo-`, `cbrn-`, `gsec-`, `fdef-`,
`oprd-`, `oprr-`, `opri-`, `oprm-`, `oprb-`, `sbnd-` and `inv-`.
**Alternatives:** Recorded, in the implementation session: longer
descriptive names (`loop-body`, `binding-role`), and short names for leaf
classes with longer ones for roots; the steward chose short prefixes
throughout.

## Element design

The structural hierarchy, defined in `elements.lisp` at `8b91886`:

```text
assembly-element                abstract root; the emit protocol
  assembly-instruction          mnemonic, operands, width, features
  assembly-label                name, scope
  assembly-construct            abstract; bindings
    code-sequence               items
    counted-loop                body, trip-count, counter-binding, carried-bindings
    unrolled-loop               templates, count, processor
    conditional-branch          condition, taken, fallthrough, bias
    guarded-section             condition, body, bias
    function-definition         name, calling-convention, body, parameters, returns
```

Description: A tree of the element classes. `assembly-element` is the root,
with three direct subclasses: `assembly-instruction`, `assembly-label` and
the abstract `assembly-construct`. The six construct classes are subclasses
of `assembly-construct`. Each line lists the class's own slots.

- **Instructions** carry a mnemonic keyword, a list of operand descriptors,
  an optional width keyword (`:b`, `:w`, `:d`, `:q`) and the ISA features they
  require. Features are to be checked against the assembler with SpecOps's
  `extn-p` when the instruction is emitted.
- **Constructs** own the bindings declared at their level. A counted loop
  names its counter binding and the bindings that survive across iterations.
  Bodies are code sequences.
- **Bias** on branches and guarded sections drives layout: the path that
  usually runs is laid out straight, and the other out of line.
- **Function definitions** are to emit a prolog and epilog for their calling
  convention and map parameter and return bindings to the locations it
  dictates (MISSION-DRAFT-architecture-O7).

## Operand and storage design

Defined in `operands.lisp` at `8b91886`:

- `operand-descriptor` carries an access mode (`:read`, `:write`,
  `:read-write`), which will let the inventory see where a binding is defined
  and used. Its subclasses are `operand-register` (a physical register,
  keyword or SpecOps `register`), `operand-immediate`, `operand-memory`
  (wrapping a SpecOps memory access scheme) and `operand-binding` (a
  reference to a storage binding).
- `storage-binding` defaults to a 64-bit `:gpr` value of `:scoped` liveness
  and priority 5. Higher priority asks to stay in a register rather than be
  spilled.

Where these classes ultimately live is open
(MISSION-DRAFT-architecture-O1).

## Emission design

`emit` walks the tree depth first, threading the inventory. The intended
behaviour of each method is:

Table: What each element is to emit, and the state at commit 8b91886.

| Element | Emits | At `8b91886` |
|---|---|---|
| `assembly-label` | its name as a bare symbol | implemented |
| `code-sequence` | each item in order; lists and symbols pass through | implemented |
| `assembly-instruction` | one SpecOps form, with operand bindings resolved to the registers the inventory assigned, after checking required features | not implemented |
| `guarded-section` | a jump on the inverted condition to a fresh label, the body, the label | not implemented |
| `conditional-branch` | a jump on the inverted condition to the fallthrough path, then the taken path, a jump past the fallthrough path, and the fallthrough path; with bias `:likely-not-taken` the taken path is placed out of line instead | not implemented |
| `counted-loop` | allocation of counter and carried bindings, counter set-up, a top label, the body, the decrement and branch back, release of bindings | not implemented |
| `unrolled-loop` | the processor's code sequence for each index in turn | not implemented |
| `function-definition` | prolog, body, epilog for its calling convention | not implemented |

An element without a method signals an error through the default method.
The output is a flat list of forms for SpecOps's `compose`. Whether objects
may also reach SpecOps directly is MISSION-DRAFT-architecture-O2.

The inventory is to allocate a binding by resolving its domain to one of the
assembler's register files and taking a free register that the platform does
not reserve, to release it when its liveness ends, and to spill by priority
when a file runs out. None of this is implemented at `8b91886`; the inventory
only creates its tables (`inventory.lisp:initialize-instance@8b91886`).

## Recognition design

Recognition is to run in layers: SpecOps disassembles bytes into instruction
forms, Mission recognizers find structural patterns in those forms (a counted
loop is a label, a body, and a decrement with a backward branch, with a
register read at the top and written at the bottom), and application
recognizers find domain patterns in Mission's constructs. Recognizers fill in
the same slots synthesis reads: a recognized counted loop takes its trip count
from the initializing instruction and its carried bindings from liveness.
Nothing beyond the stub of MISSION-DRAFT-architecture-D12 exists at
`8b91886`.

## Open Questions

### MISSION-DRAFT-architecture-O1 — Do storage bindings and operand descriptors belong in SpecOps?

In the design session the steward placed storage-binding classes in SpecOps's
program model, and noted that SpecOps already has operand classes:
`SPECOPS:src/assembler.lisp:immediate@d17a470`, `register` and
`memory-access-scheme`. At `8b91886` Mission defines both families in
`operands.lisp`, and `operand-immediate` duplicates SpecOps's `immediate`.
Should Mission's operand descriptors extend SpecOps's classes, or be replaced
by them? Should `storage-binding` move to SpecOps, so that its program model
can use bindings without Mission?

### MISSION-DRAFT-architecture-O2 — Does emission end in list forms?

`emit` is documented at `8b91886` as producing SpecOps list forms. The
steward's stated goal is for SpecOps to accept instruction objects as well as
lists. If it does, should an `assembly-instruction` reach SpecOps's
`compose` as an object, and what protocol must it then satisfy? Does
emission still flatten constructs into a list?

### MISSION-DRAFT-architecture-O3 — How do abstract domains reach SpecOps register files?

The design maps each domain to a register file through a generic function
such as `resolve-domain`, with methods per assembler class. SpecOps at
`d17a470` has register-file classes and a register pool
(`SPECOPS:src/assembler.lisp:register-file@d17a470`), but no such function,
and its pool is built but not yet used by `locate` (SPECOPS-D10,
SPECOPS-O6). Is `resolve-domain` defined by Mission or by SpecOps? Does the
inventory draw from SpecOps's pool, so that reserved registers are honoured
in one place?

### MISSION-DRAFT-architecture-O4 — When are bindings released, and how far are registers shared?

An `:intra-iteration` binding could be released at the end of its enclosing
construct's emission, or explicitly. The choice decides whether two such
bindings in one code sequence can share a register. A guarded section's
bindings could borrow registers that its enclosing body uses elsewhere, since
the section rarely runs. Two bindings whose live ranges do not overlap, such
as the preserved and working coordinates of the worked scenario, could be
coalesced into one register to remove a move pair. How much of this belongs
in the inventory, and in what order?

### MISSION-DRAFT-architecture-O5 — Is the inventory mutated or replaced?

`emit` returns the inventory as its second value, which allows either
mutating it in place or returning an updated copy. At `8b91886` its tables
are mutable hash tables. Copying makes speculative emission (try one layout,
keep the cheaper) simple; mutation is cheaper. April's concern about
concurrent renders (APRIL-DRAFT-architecture-O5) requires at least that no
two emissions share an inventory.

### MISSION-DRAFT-architecture-O6 — Where do architecture differences live?

Three mechanisms were discussed: subclasses of `inventory` per architecture,
dispatching `emit`; methods on the SpecOps assembler class reached through
the inventory; and tests of `extn-p` inside portable methods for extensions
within one architecture. Which is used for what? For example, is
`invert-condition` specialized on the inventory or on the assembler?

### MISSION-DRAFT-architecture-O7 — How are calling conventions modelled?

`function-definition` names its convention with a keyword, such as
`:system-v` or `:win64`. The session's sketch also gave it a callee-saved
register list, derived from the convention and from the registers the body
uses, which the class at `8b91886` does not have. Where are conventions
described (argument registers, callee-saved registers, stack alignment), and
do they belong to SpecOps's architecture modules or to Mission?

## Roadmap

1. **Inventory allocation.** Allocate, resolve and release bindings, with
   domain resolution (MISSION-DRAFT-architecture-O3,
   MISSION-DRAFT-architecture-O4).
2. **Instruction emission.** Resolve operand bindings and check required
   features (MISSION-DRAFT-architecture-O2).
3. **Construct emission** for guarded sections, conditional branches,
   counted loops and unrolled loops, starting with x86-64, the first target
   April needs (MISSION-DRAFT-architecture-O6).
4. **Test suite** under the Square standard, as the secondary system
   `mission/test`.
5. **The worked scenario end to end**, encoded by SpecOps's x86 module, as
   the first test of the class design against a real case.
6. **Construction macros** that expand into element trees, so that
   specifications are concise (MISSION-DRAFT-architecture-D6).
7. **Function definitions and calling conventions**
   (MISSION-DRAFT-architecture-O7).
8. **A second architecture**, to prove that element trees are portable.
9. **Recognizers**, beginning with counted loops and guarded sections
   (MISSION-DRAFT-architecture-D12).

## Appendices

### Worked scenario: April's rotation wraparound

From the design session: the inner loop of a rotation by 12 on a 20×30×40
array. On every iteration, the encoded coordinates are restored from a
preserved copy, rotated, corrected if they pass the bound of 40, and preserved
again. This is the intended path through the design; at `8b91886` the
constructs below cannot yet be emitted.

1. Two bindings are declared. The preserved coordinates are 32 bits wide,
   `:loop-carried`, in domain `:simd`, at priority 10. The working coordinates
   are 32 bits, `:intra-iteration`, in domain `:gpr`, since the byte compare
   needs a general register.
2. Instructions are built with `operand-binding` operands: a move from the
   preserved to the working binding, `:add` of 12 at width `:d`, `:cmp` with 40
   at width `:b`, and a move back.
3. The correction is a `guarded-section` with condition `:above-equal`, bias
   `:likely-skipped`, and a body of one `:sub` of 40 at width `:d`.
4. These form the body of a `counted-loop` with trip count 24000, a counter
   binding in `:gpr`, and the preserved coordinates as a carried binding.
5. Emitting the loop with an x86 inventory assigns the preserved binding to a
   vector register, the counter and working bindings to general registers, and
   produces, for registers `:m0`, `:c` and `:r10`:

```lisp
((:mov :d :c 24000)
 :loop-top
 (:movq :r10 :m0)
 (:add :d :r10 12)
 (:cmp :b :r10 40)
 (:jb :guard-end)
 (:sub :d :r10 40)
 :guard-end
 (:movq :m0 :r10)
 (:dec :d :c)
 (:jnz :loop-top))
```

The move pair follows from the bindings, not from the loop: if enough
general registers were free, the inventory could place the preserved binding
in one and, by coalescing (MISSION-DRAFT-architecture-O4), remove the moves.
The `:jb` is the inverse of the guard's `:above-equal`.

### Project structure

The layout at `8b91886`:

```text
mission.asd        system mission; depends on specops
package.lisp       the mission package, using cl and specops
operands.lisp      storage-binding and the operand descriptors
elements.lisp      the assembly-element hierarchy
inventory.lisp     inventory, emit, invert-condition, recognize
doc/               Compass documents (added after 8b91886)
```

Description: The files of the repository with a one-line purpose each. The
system loads them in the order shown after `mission.asd`, operands before
elements, since constructs refer to storage bindings.
