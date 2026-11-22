;;;; package.lisp
;;;; Package definition for the Mission meta-assembler framework.

(defpackage #:mission
  (:use #:cl #:specops)
  (:export
   ;; --- Assembly elements ---
   #:assembly-element
   #:assembly-instruction #:ains-mnemonic #:ains-operands #:ains-width #:ains-features
   #:assembly-label #:alab-name #:alab-scope
   #:assembly-construct #:acon-bindings
   #:code-sequence #:cseq-items
   #:counted-loop #:cloo-body #:cloo-trip-count #:cloo-counter-binding #:cloo-carried-bindings
   #:unrolled-loop #:uloo-templates #:uloo-count #:uloo-processor
   #:conditional-branch #:cbrn-condition #:cbrn-taken #:cbrn-fallthrough #:cbrn-bias
   #:guarded-section #:gsec-condition #:gsec-body #:gsec-bias
   #:function-definition #:fdef-name #:fdef-calling-convention #:fdef-body
   #:fdef-parameters #:fdef-returns
   ;; --- Operand descriptors ---
   #:operand-descriptor #:oprd-access
   #:operand-register #:oprr-register
   #:operand-immediate #:opri-value
   #:operand-memory #:oprm-mas
   #:operand-binding #:oprb-binding
   ;; --- Storage bindings ---
   #:storage-binding #:sbnd-role #:sbnd-width #:sbnd-domain #:sbnd-liveness #:sbnd-priority
   ;; --- Inventory ---
   #:inventory #:inv-assembler #:inv-assignments #:inv-committed #:inv-spills #:inv-stack-depth
   ;; --- Generic functions ---
   #:emit #:invert-condition #:recognize))
