;;;; elements.lisp
;;;; Assembly element class hierarchy for the Mission framework.
;;;; These compose recursively into trees describing what code to generate.

(in-package #:mission)

;;; ============================================================
;;; Assembly Element (abstract root)
;;; ============================================================

(defclass assembly-element ()
  ()
  (:documentation "Abstract root class for all assembly elements. Defines the emit protocol: every element knows how to emit itself given an inventory of compute resources."))

;;; ============================================================
;;; Assembly Instruction
;;; ============================================================
;;; A single machine instruction with mnemonic, operands, optional
;;; width qualifier, and required ISA feature set.

(defclass assembly-instruction (assembly-element)
  ((%mnemonic :accessor ains-mnemonic
              :initform nil
              :initarg  :mnemonic
              :documentation "Keyword naming the instruction mnemonic.")
   (%operands :accessor ains-operands
              :initform nil
              :initarg  :operands
              :documentation "List of operand-descriptor instances.")
   (%width    :accessor ains-width
              :initform nil
              :initarg  :width
              :documentation "Access width qualifier: :b (byte), :w (word), :d (dword), :q (qword), or nil.")
   (%features :accessor ains-features
              :initform nil
              :initarg  :features
              :documentation "List of required ISA extensions (keywords). Checked against assembler capabilities at emission time."))
  (:documentation "A single machine instruction. Operands may reference physical registers, immediates, memory locations, or storage bindings (resolved during emission)."))

;;; ============================================================
;;; Assembly Label
;;; ============================================================
;;; A named point in the instruction stream. Produces no machine
;;; code but serves as a branch target or reference point.

(defclass assembly-label (assembly-element)
  ((%name  :accessor alab-name
           :initform nil
           :initarg  :name
           :documentation "Symbol naming this label.")
   (%scope :accessor alab-scope
           :initform :local
           :initarg  :scope
           :documentation "Label scope: :local or :global."))
  (:documentation "A named point in the instruction stream. Produces no machine code; serves as a branch target or reference point for position-relative addressing."))

;;; ============================================================
;;; Assembly Construct (abstract base for structured groupings)
;;; ============================================================

(defclass assembly-construct (assembly-element)
  ((%bindings :accessor acon-bindings
              :initform nil
              :initarg  :bindings
              :documentation "List of storage-binding instances owned by this construct."))
  (:documentation "Abstract base class for structured assembly groupings. Constructs own storage bindings and compose recursively to form code generation trees."))

;;; ============================================================
;;; Code Sequence
;;; ============================================================
;;; An ordered list of assembly elements (instructions, labels,
;;; nested constructs, or raw SpecOps instruction lists).

(defclass code-sequence (assembly-construct)
  ((%items :accessor cseq-items
           :initform nil
           :initarg  :items
           :documentation "Ordered list of assembly-element instances or raw instruction lists (the escape hatch to SpecOps forms)."))
  (:documentation "An ordered sequence of assembly elements. Items may be assembly-element instances or raw lists representing SpecOps instruction forms (for prototyping or when full liveness tracking is not needed)."))

;;; ============================================================
;;; Counted Loop
;;; ============================================================
;;; A fixed-iteration loop that emits a branch-back and iterates
;;; at runtime. Carries bindings across iterations.

(defclass counted-loop (assembly-construct)
  ((%body            :accessor cloo-body
                     :initform nil
                     :initarg  :body
                     :documentation "Code-sequence forming the loop body.")
   (%trip-count      :accessor cloo-trip-count
                     :initform nil
                     :initarg  :trip-count
                     :documentation "Number of iterations: an integer or a storage-binding whose value is determined at runtime.")
   (%counter-binding :accessor cloo-counter-binding
                     :initform nil
                     :initarg  :counter-binding
                     :documentation "Storage-binding for the loop counter register.")
   (%carried-bindings :accessor cloo-carried-bindings
                     :initform nil
                     :initarg  :carried-bindings
                     :documentation "List of storage-binding instances that persist across iterations (loop-carried values)."))
  (:documentation "A counted loop with a known trip count. Emits initialization, a loop-top label, the body, a decrement-and-branch-back sequence, and manages carried bindings across iterations."))

;;; ============================================================
;;; Unrolled Loop
;;; ============================================================
;;; A loop expanded at emission time into N copies of its body,
;;; each potentially modified by a processor function.

(defclass unrolled-loop (assembly-construct)
  ((%templates :accessor uloo-templates
               :initform nil
               :initarg  :templates
               :documentation "List of code-sequence instances serving as behavioral variants (templates).")
   (%count     :accessor uloo-count
               :initform 1
               :initarg  :count
               :documentation "Number of unrolled iterations to emit.")
   (%processor :accessor uloo-processor
               :initform nil
               :initarg  :processor
               :documentation "Function: (iteration-index templates) -> code-sequence. Selects and/or transforms a template for each unrolled iteration. Called functionally; returns a new code-sequence, does not mutate."))
  (:documentation "A loop expanded at emission time into N code-sequence copies. The processor function selects from templates and/or transforms them per iteration, enabling patterns like tail handling, rotating schedules, or progressive offset adjustment."))

;;; ============================================================
;;; Conditional Branch
;;; ============================================================
;;; An if/else fork at the instruction level.

(defclass conditional-branch (assembly-construct)
  ((%condition   :accessor cbrn-condition
                 :initform nil
                 :initarg  :condition
                 :documentation "Keyword naming the flag state that selects the taken path: :zero, :not-zero, :below, :above-equal, :equal, :not-equal, :overflow, etc.")
   (%taken       :accessor cbrn-taken
                 :initform nil
                 :initarg  :taken
                 :documentation "Code-sequence emitted when condition is true.")
   (%fallthrough :accessor cbrn-fallthrough
                 :initform nil
                 :initarg  :fallthrough
                 :documentation "Code-sequence emitted when condition is false, or nil for fall-through only.")
   (%bias        :accessor cbrn-bias
                 :initform :unknown
                 :initarg  :bias
                 :documentation "Branch prediction hint: :likely-taken, :likely-not-taken, or :unknown."))
  (:documentation "A conditional branch forking execution between two paths. The condition keyword is portable across architectures; each backend maps it to native condition codes during emission."))

;;; ============================================================
;;; Guarded Section
;;; ============================================================
;;; A conditional skip over a short body. Semantically: \"enter the
;;; body if condition holds, otherwise skip it.\" Emits as a forward
;;; conditional jump over the body.

(defclass guarded-section (assembly-construct)
  ((%condition :accessor gsec-condition
               :initform nil
               :initarg  :condition
               :documentation "Keyword naming the flag state under which the body executes: :above-equal, :zero, :overflow, etc.")
   (%body      :accessor gsec-body
               :initform nil
               :initarg  :body
               :documentation "Code-sequence executed when the condition holds.")
   (%bias      :accessor gsec-bias
               :initform :unknown
               :initarg  :bias
               :documentation "Execution likelihood hint: :likely-entered, :likely-skipped, or :unknown."))
  (:documentation "A guarded section: a short body executed only when a condition holds. Emitted as a forward conditional jump (on the inverse condition) that skips the body. Distinct from conditional-branch in that it models a single rarely-entered path rather than a symmetric fork."))

;;; ============================================================
;;; Function Definition
;;; ============================================================
;;; A callable unit with prolog/epilog generation, calling
;;; convention awareness, and parameter/return bindings.

(defclass function-definition (assembly-construct)
  ((%name       :accessor fdef-name
                :initform nil
                :initarg  :name
                :documentation "Symbol naming this function.")
   (%call-con   :accessor fdef-call-con
                :initform :system-v
                :initarg  :calling-convention
                :documentation "Calling convention: :system-v, :win64, :custom, etc.")
   (%body       :accessor fdef-body
                :initform nil
                :initarg  :body
                :documentation "Code-sequence forming the function body.")
   (%parameters :accessor fdef-parameters
                :initform nil
                :initarg  :parameters
                :documentation "List of storage-binding instances for function parameters.")
   (%returns    :accessor fdef-returns
                :initform nil
                :initarg  :returns
                :documentation "List of storage-binding instances for return values."))
  (:documentation "A callable function unit. Emission generates prolog (frame setup, callee-save register preservation), the body, and epilog (frame teardown, return). Parameter and return bindings are mapped to locations dictated by the calling convention."))
