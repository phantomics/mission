---
id:            MISSION-DRAFT-mainframe-targets
title:         Mainframe Targets Survey
genre:         Survey
scope:         project
project:       Mission
language:      en
status:        Draft
provenance:
  assistant:   claude-opus-5-5 (OpenCode)
relates-to:
  - MISSION-0001
  - MISSION-DRAFT-emission
  - SPECOPS-0001
  - SPECOPS-0005
  - APRIL-DRAFT-architecture
  - APRIL-DRAFT-compiler-cores
open-questions:
  - MISSION-DRAFT-mainframe-targets-O1
  - MISSION-DRAFT-mainframe-targets-O2
  - MISSION-DRAFT-mainframe-targets-O3
  - MISSION-DRAFT-mainframe-targets-O4
  - MISSION-DRAFT-mainframe-targets-O5
  - MISSION-DRAFT-mainframe-targets-O6
  - MISSION-DRAFT-mainframe-targets-O7
  - MISSION-DRAFT-mainframe-targets-O8
cites:
  - title:    IBM System/370 Principles of Operation
    locator:  the instruction set and base-displacement addressing
    external: true
  - title:    IBM ESA/390 Principles of Operation
    locator:  relative branches and halfword-immediate instructions
    external: true
  - title:    z/Architecture Principles of Operation
    locator:  64-bit instructions and later immediate forms
    external: true
  - title:    Hercules System/370, ESA/390 and z/Architecture Emulator
    locator:  supported architectures and instruction counting
    external: true
  - title:    MVS 3.8j Tur(n)key 4- System (TK4-)
    locator:  a ready-to-run public-domain MVS distribution
    external: true
  - title:    APL2 Programming — Language Reference
    locator:  IBM's mainframe APL of the 1980s
    external: true
  - title:    The APL\360 Source Code, Computer History Museum release
    locator:  terms of the non-commercial release
    external: true
  - title:    An APL Machine
    locator:  Philip S. Abrams, SLAC Report, Vol. 114, Stanford University, 1970
    external: true
  - title:    The Dynamic Incremental Compiler of APL\3000
    locator:  Ronald L. Johnston, SIGAPL APL Quote Quad 9, 4-P1 (May 1979), 82–87
    external: true
  - title:    An APL Compiler
    locator:  Timothy Budd, Springer-Verlag, 1988
    external: true
  - title:    IBM Parallel Sysplex documentation
    locator:  members, the Coupling Facility and cross-system services
    external: true
  - title:    z/OS MVS Programming — Sysplex Services Guide
    locator:  XES services and Coupling Facility list and cache structures
    external: true
  - title:    IBM Db2 for z/OS documentation
    locator:  data sharing, distributed access through DRDA, and the UNLOAD utility
    external: true
  - title:    Embeddable Common Lisp (ECL)
    locator:  compilation through C, and the foreign function interface
    external: true
  - title:    Faster APL with Lazy Extensions
    locator:  the x86 effectors, and the benchmark against Dyalog APL 18.2
    external: true
---

# Mainframe Targets: Survey

This survey asks whether IBM mainframes should become targets of Mission, and
what that would take. It follows three threads. The first is a historical
target, the System/370 instruction set run under emulation, which would allow
a benchmark of April's generated kernels against an APL of the period. The
second is modern z/Architecture, under Linux on Z and under z/OS. The third is
analytics across the members of a sysplex: DB2 retrieves data well, but
processing and correlating what it retrieves across systems is today left to
chains of per-system jobs, and April's lazy arrays could treat the sysplex as
one space of arrays instead. It assumes the Mission design of
[MISSION-0001](Arch.Mission.md), the emission work of
[MISSION-DRAFT-emission](Plan.Emission.md), the SpecOps design of
[SPECOPS-0001](../../specops/doc/Arch.SpecOps.md), and April's design in
[APRIL-DRAFT-architecture](../../april/doc/Arch.April1e.md). It explores and
does not decide. Statements about IBM products and third-party software that
were not checked while writing are marked *(to verify)*.

## Motivation

- **Emission comes first, on the 68000.** MISSION-DRAFT-emission proves
  emission on a simple target and defers s390x. This survey looks past that
  plan to where a second family of targets could take Mission.
- **The access barrier is lower than assumed.** That plan deferred s390x
  because programs must run on a mainframe. The Hercules emulator runs
  System/370, ESA/390 and z/Architecture *(to verify)*, and MVS 3.8j is freely
  distributable *(to verify: the exact terms of each distribution)*. A
  mainframe target can be tested on a workstation.
- **April already runs on Z.** The steward has compiled ECL, and April
  through it, on Linux on Z logical partitions (LPARs). A modern Z target
  would serve an April that is already present on the machine.
- **Processing across a sysplex has no model of the sysplex.** DB2 gives
  views over data, including data shared by several members. Once data has
  been retrieved, processing it and correlating it across systems is
  typically a chain of JCL jobs run on each member, followed by more jobs that
  gather the results. Nothing describes the sysplex as a whole, so every
  analysis restates where its data lives and how the pieces are combined.

## Why the substrate fits

- **The encoder exists.** SpecOps's s390x module is its most complete. Probed
  in this survey's session at SpecOps commit `6c44560`, it loads and has 1,225
  instructions in its lexicon, and every encoding tried was correct: `LR 1,2`
  as `#x1812`, `AR 3,4` as `#x1A34`, `BCTR 5,6` as `#x0656`, and `AHI` and
  `CHI` as `#xA71A` and `#xA71E` with their immediates. Its assembler class is
  `SPECOPS:mod/arch/s390x/base.lisp:assembler-z@6c44560`.
- **An object format for z/OS exists.** The GOFF format module writes the
  80-byte records z/OS binds into programs, with ESD, TXT, RLD and END record
  types (`SPECOPS:mod/format/goff/goff.lisp@6c44560`). Object formats are
  modules apart from instruction sets (SPECOPS-D24), so other formats can sit
  beside it.
- **Older modes have a place.** SPECOPS-D23 puts variants and older modes of
  an instruction set in its module, through execution modes and `:for-types`.
  A System/370 subset belongs in the s390x module by that rule.
- **Mission's model is portable by design.** Constructs emit through a narrow
  target protocol (MISSION-DRAFT-emission-D3), and values name abstract
  domains rather than registers (MISSION-D3). An s390x target is an inventory
  subclass with hook methods, as the 68000 target is.
- **April's virtual arrays defer work.** April evaluates arrays lazily
  (APRIL-DRAFT-architecture-D3), which lets a computation be described before
  deciding where it runs. That is the property a sysplex-wide computation
  needs.

## Deployment modes

Table: Four ways Mission-generated code could run on IBM mainframes.

| Mode | Instruction set | Where code runs | Object form | How it is measured |
|---|---|---|---|---|
| Historical | System/370 | MVS 3.8j on Hercules | object deck, link-edited into a load module | instructions executed, as counted by Hercules *(to verify)*, and elapsed time |
| In process | z/Architecture | inside April's ECL process on Linux on Z | raw code in executable memory, called through the foreign function interface | elapsed time on real hardware |
| On z/OS | z/Architecture | each z/OS member, in batch or under UNIX System Services | GOFF objects bound into programs | elapsed time and SMF accounting *(to verify)* |
| Sysplex-wide | z/Architecture | work on each member, with results meeting on a member, in a Linux on Z LPAR, or in the Coupling Facility | as the in-process and z/OS modes | end-to-end time against the JCL chain it replaces |

- **Historical.** The most self-contained mode, and the only one that needs
  no access to real systems. It needs the System/370 work below.
- **In process.** The simplest modern mode. April on ECL generates a kernel,
  places it in executable memory, and calls it through ECL's foreign function
  interface, much as April's x86 effectors run inside SBCL. It needs no
  operating-system packaging, and Linux's calling convention is the only
  linkage to follow *(to verify: the convention ECL's foreign calls use on
  s390x Linux)*.
- **On z/OS.** Kernels run where the data is, on each member. They are
  written as GOFF objects, bound by the z/OS binder into programs, and run in
  batch or from UNIX System Services. They must follow z/OS linkage
  conventions (see The System/370 subset).
- **Sysplex-wide.** A composition of the in-process and z/OS modes, discussed
  under A model of the sysplex.

## The System/370 subset

MVS 3.8j runs System/370 code. System/370 has 24-bit addressing and lacks
instructions that later levels added: the relative branches (`BRC`, `BRCT`,
`BRAS`) and the halfword-immediate forms (`AHI`, `CHI`), which arrived with
ESA/390, and the 64-bit `G` instructions and later immediate forms such as
`MVHI`, which arrived with z/Architecture and its extensions *(to verify:
exact lists per architecture level)*. The work it implies:

- **Marking instructions by generation.** At `6c44560` the s390x module
  declares no ISA variants, and all 1,225 instructions are always available.
  A System/370 assembler must refuse what System/370 lacks, either by tagging
  instructions with `:for-types` as SPECOPS-D23 intends, or by a list of the
  System/370 subset (MISSION-DRAFT-mainframe-targets-O2). Because instructions
  arrived over several levels, tagging could serve ESA/390 and each
  z/Architecture generation as well. Mission's feature check
  (MISSION-DRAFT-emission-D10) would then catch an unsupported instruction
  before encoding.
- **Labels as base plus displacement.** System/370 branches name their
  targets as a base register plus a 12-bit displacement, and a program
  establishes its base register at entry (`BALR` and the assembler's
  `USING`). SpecOps's labels are relative offsets, so it needs labels resolved
  against a base, and code longer than 4,096 bytes needs more than one base
  register. On Mission's side, the base register is a natural storage binding:
  loop-carried for the whole routine, never spilled, and reserved from the
  allocator (MISSION-DRAFT-mainframe-targets-O3).
- **Object decks.** MVS loads programs from object decks of 80-column records
  (ESD, TXT, RLD and END), processed by the linkage editor. The record types
  resemble GOFF's but the format is older and different *(to verify: field
  layouts)*. It would be a format module beside GOFF, and a natural use of
  SpecOps's manifests.
- **Operating-system linkage.** A program called by MVS or z/OS receives a
  save area in register 13, a return address in 14 and an entry address in
  15, and must save and restore registers by convention. Emitting that needs
  function definitions and calling conventions, which Mission leaves to
  MISSION-O7.

## A benchmark against a period APL

The 2023 April paper (see `cites:`) compares April with one other
implementation, Dyalog APL 18.2, on modern hardware. Its tests cover only
functions targeted for optimization in April, and the paper notes that they
do not reflect April's overall speed: Dyalog APL remains faster in most
cases. A mainframe benchmark would compare April's kernels with an APL of the
machine's own era, on the same emulated machine, and would carry the same
caveat.

- **Lineage.** Deferred evaluation in APL goes back to Abrams's APL machine
  of 1970, which named "drag-along" and "beating", and Johnston's dynamic
  incremental compiler for APL\3000 of 1979; Budd's APL compiler of 1988
  compiled APL with the help of declarations (see `cites:` and
  [APRIL-DRAFT-compiler-cores](../../april/doc/Eval.CompilerCores.md)). A
  benchmark on a mainframe of that era would set April's techniques beside
  the systems they descend from.
- **Which APL.** IBM's APL2 was the mainframe APL of the 1980s, and VS APL
  preceded it; both are licensed IBM programs *(to verify)*, and no freely
  distributable copy is known to this survey. The Computer History Museum
  released the source of APL\360 for non-commercial use, and it is reported
  to run under Hercules *(to verify)*. Availability decides the comparison
  (MISSION-DRAFT-mainframe-targets-O1).
- **Which primitives.** The structural primitives April's effectors compile:
  rotate, take and drop, transpose, and expand and compress, alone and in
  fused chains, over arrays of several ranks and element types.
- **What to measure.** Hercules interprets instructions, so its elapsed times
  do not reflect real hardware: there are no cache effects, and complex
  instructions such as `MVCL` cost differently *(to verify)*. Instructions
  executed, which Hercules can count *(to verify)*, is the sturdier measure,
  with elapsed time beside it.
- **What it shows.** The comparison is between kernels compiled ahead of time
  for one shape of array and an interpreter, not between processors. Its
  interest is historical and illustrative: how far the techniques of the
  paper reach on a machine of APL's first commercial home.

## A model of the sysplex

This thread builds on an earlier exploration of April on z/OS, in session
`ses_24a645cedffeHOeQ92BvHn1SNN`, which asked where DB2 stops and where a
tool like April could begin.

- **Where DB2 stops.** DB2 retrieves data well. With data sharing, the
  members of a group read and write the same data, kept coherent through the
  Coupling Facility; without it, each member's subsystem holds its own data
  and must be queried separately. Either way, what happens after retrieval is
  outside DB2: computation that SQL expresses poorly, such as array
  operations, scans along axes and arbitrary reductions, and the correlation
  of results from several systems. The earlier session found this work done
  today by COBOL programs, by Java through JDBC, or by extracting data to
  external tools, and, across members, by chains of jobs.
- **Parallel queries.** The earlier session held that a single DB2 query runs
  on one member. DB2 once offered sysplex query parallelism, which divided a
  query across the members of a data-sharing group, and it is believed to be
  deprecated in later versions *(to verify)*. Whatever its status, it
  parallelizes SQL, not the computation that follows.
- **Entities.** Members (the z/OS systems), the DB2 subsystems on them and
  whether they share data, the tables or datasets an analysis reads, the
  Coupling Facility and its structures, and the paths between them, such as a
  network or HiperSockets route to a Linux on Z LPAR *(to verify: the access
  paths available in practice)*. Where the model's description comes from is
  open (MISSION-DRAFT-mainframe-targets-O5).
- **Composite arrays.** The idea explored here is to describe the sysplex
  once, as a model, and to let April express analyses over it as if over one
  array space. An April virtual array can stand for data whose parts live on
  different members, with each part a virtual array bound to one subsystem or
  one partition. Structural operations and reductions over the composite then
  decompose into per-member work and a combining step, much as April's
  effectors fuse chains of operations today.
- **Reaching the data.** Three routes: distributed queries over DRDA from a
  process on Linux on Z, which brings the data to April; DB2 UNLOAD on each
  member to datasets that kernels or April then read; or kernels running on
  each member beside its subsystem, returning only their results. They trade
  data movement against the work of running generated code on z/OS. The first
  route copies the data out of DB2, even when the copy stays on the same
  machine over HiperSockets, so it is extraction in a milder form, not
  computation in place.
- **Where results meet.** The combining step could run in a Linux on Z LPAR,
  on a designated member, wherever the intermediate results are smallest, or
  in the Coupling Facility, whose list and cache structures the earlier
  session proposed as the place where partial results are gathered and where
  derived arrays could be cached for every member
  (MISSION-DRAFT-mainframe-targets-O6). The Coupling Facility constrains the
  design: a Linux on Z LPAR is not a member of the sysplex and cannot reach
  it, so combining there needs code on z/OS, and its structures are reached
  through XES services that require authorized programs and structures
  defined by system programmers in the sysplex's policy *(to verify)*
  (MISSION-DRAFT-mainframe-targets-O8).
- **Against the job chain.** A JCL chain states, for each member, which steps
  run, which datasets they write and which later steps read them; the
  structure of the analysis is spread across the jobs. With a model, an
  analysis is one expression, and the per-member steps are generated from it
  and from the model.

## What would be new work

Table: Work each repository would take on, by thread.

| Repository | Historical | Modern Z | Sysplex |
|---|---|---|---|
| SpecOps | System/370 variant of the s390x module; base-displacement labels; an object-deck format module | none beyond MISSION-DRAFT-emission's prerequisites, unless GOFF needs refinement | none expected |
| Mission | `inventory-s370` target; a base-register binding or reservation; OS linkage (MISSION-O7) | `inventory-z` target; Linux and z/OS linkage | none beyond modern Z |
| April | effectors emitting through Mission; a benchmark harness | effectors emitting through Mission on ECL; executable memory and foreign calls on ECL | composite virtual arrays over a sysplex model; per-member work and a combining step |
| New | MVS and Hercules set-up and scripts | none expected | the sysplex model's description; tooling to run generated work on members; authorized access to Coupling Facility structures, if used |

## The deeper claim

If Mission's structural descriptions can be emitted for System/370, a
1970s instruction set with base-displacement addressing and no relative
branches, and for modern z/Architecture from the same trees, that is strong
evidence that its model is genuinely portable: a test far harder than two
targets of similar design. And if April's lazy arrays can span the members of
a sysplex, generated code changes from a way to make one kernel faster into a
way to program a cluster of mainframes as one machine, replacing jobs that
describe steps with an expression that describes the result.

## Honest Limits

- **Emulated timing is not real timing.** Hercules results support claims
  about instruction counts, not about speed on real System/370 hardware.
- **The APL to compare against may not be obtainable.** Without a lawful copy
  of APL2 or VS APL, the benchmark falls back to APL\360, which is older and
  less capable.
- **Modern z/OS under Hercules may not be licensed.** As far as this survey
  knows, IBM licenses z/OS for emulation only through its own development and
  test product, not Hercules *(to verify)*. The historical thread avoids this;
  the modern threads need real systems, such as the steward's demonstration
  accounts.
- **Production is a different world.** Security (RACF), operations, change
  control and the acceptance of generated code on production systems are
  outside Mission's and April's models, and would decide whether the sysplex
  thread is used in practice.
- **The Coupling Facility is guarded.** Using it for partial results would
  mean generated code running as an authorized program and structures set up
  by system programmers *(to verify)*, a far higher bar than ordinary batch
  work.
- **Linkage does not exist yet.** Every z/OS and MVS mode needs
  operating-system linkage, which waits on function definitions and calling
  conventions in Mission (MISSION-O7).
- **Separate subsystems are not one snapshot.** Data read from separate DB2
  subsystems is not captured at one moment, so an analysis across them may
  combine inconsistent states (MISSION-DRAFT-mainframe-targets-O7).
- **The niche may be narrow.** The earlier session judged the gap real but
  narrow: simple queries and transaction processing are well served by DB2
  with COBOL or Java, and the need is sharpest in complex batch analytics,
  such as risk and regulatory reporting in financial services.
- **The sysplex thread is the least grounded.** It rests on the steward's
  experience of the problem and on the earlier session's analysis; this
  survey has not examined real JCL chains or measured their cost.

## Relationship to Other Work

- [MISSION-0001](Arch.Mission.md): the Arch's Roadmap names a second
  architecture to prove portability; this survey weighs System/370 and
  z/Architecture for that role.
- [MISSION-DRAFT-emission](Plan.Emission.md): its MISSION-DRAFT-emission-D1
  defers s390x because programs must run on a mainframe. Emulation weakens
  that reason; the stronger ones are the System/370 work, base-displacement
  labels, object decks and linkage, described here.
- [SPECOPS-0005](../../specops/doc/Log.Restructure.md): SPECOPS-D23 places
  older modes in the s390x module, and SPECOPS-D24 separates object formats
  such as GOFF from instruction sets.
- [APRIL-DRAFT-architecture](../../april/doc/Arch.April1e.md): lazy virtual
  arrays (APRIL-DRAFT-architecture-D3) are the basis of composite arrays, and
  the future of the effectors is APRIL-DRAFT-architecture-O5. Its notes on
  portability record that ECL needs replacements for `rationalize` and complex
  `acos`, relevant to April on Linux on Z.
- [APRIL-DRAFT-compiler-cores](../../april/doc/Eval.CompilerCores.md): its
  comparison of APL compilers, including Budd's, is the modern side of the
  lineage the benchmark would revisit.
- **Comparable systems** *(to verify)*: DB2 data sharing, which gives several
  members one view of the data but leaves computation after retrieval to
  applications; IBM's Open Data Analytics for z/OS, which brought Apache
  Spark to z/OS; the Db2 Analytics Accelerator, which offloads analytical
  queries; and federated queries that join data from several DB2 subsystems
  through one interface. Outside the mainframe, the earlier session compared
  Spark's resilient distributed datasets, which are lazy and distributed but
  network-based; partitioned global address space languages such as Chapel
  and X10, which partition arrays across nodes; and Linda's tuple spaces,
  which share associative memory in software. None, as far as this survey
  knows, generates machine code from an array expression for a sysplex.

## Open Questions

### MISSION-DRAFT-mainframe-targets-O1 — Which APL can be obtained and lawfully run?

APL2 and VS APL are licensed IBM programs, and APL\360's release is for
non-commercial use. Which can the benchmark use, under what terms, and does
the comparison remain meaningful if only APL\360 is available?

### MISSION-DRAFT-mainframe-targets-O2 — How is the System/370 subset marked in SpecOps?

The s390x module's 1,225 instructions could each be tagged with the
architecture levels that have them, through `:for-types`, or System/370 could
be a list of permitted mnemonics. Tagging serves every level (System/370,
ESA/390, each z/Architecture generation) but is a large task; a list is
quick but serves one level.

### MISSION-DRAFT-mainframe-targets-O3 — How are base registers split between SpecOps and Mission?

SpecOps must encode a label as a base register and displacement, and Mission
must keep a base register reserved and set up at entry. Which side chooses the
base register, which tracks the 4,096-byte reach of each base, and how are
extra base registers added when code outgrows one?

### MISSION-DRAFT-mainframe-targets-O4 — How do kernels reach z/OS?

Kernels could be written as GOFF objects and bound into load modules, or
built as programs under UNIX System Services, or loaded at run time by a small
resident program. Which suits analytic kernels that change with each query?

### MISSION-DRAFT-mainframe-targets-O5 — What does the sysplex model contain, and where does it come from?

Members, subsystems, tables, the Coupling Facility and access paths are a
minimum. Is the model written by hand, derived from system configuration and
DB2 catalogs, or discovered at run time?

### MISSION-DRAFT-mainframe-targets-O6 — Where does the combining step run?

Results must meet somewhere: a Linux on Z LPAR running April, a designated
member, wherever intermediate results are smallest, or the Coupling Facility.
Is the placement fixed, or chosen per analysis from the model?

### MISSION-DRAFT-mainframe-targets-O7 — How is consistency across subsystems handled?

Separate subsystems hold data captured at different moments. Does an analysis
accept that, require reads at agreed points such as after a batch cycle, or
record the moment each part was read so that results can say what they
reflect?

### MISSION-DRAFT-mainframe-targets-O8 — Can generated code use the Coupling Facility?

Gathering partial results or caching derived arrays in Coupling Facility
structures would need authorized access through XES and structures defined in
the sysplex's policy *(to verify)*. Could a small, reviewed, authorized
service hold that access on behalf of generated code, or is the Coupling
Facility out of reach for this work, leaving results to meet on a member or a
Linux LPAR?
