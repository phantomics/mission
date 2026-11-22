;;;; operands.lisp
;;;; Operand descriptors and storage bindings for the Mission framework.
;;;; These describe what instruction operands refer to and where values live.

(in-package #:mission)

;;; ============================================================
;;; Storage Bindings
;;; ============================================================
;;; A storage-binding declares a value that needs a physical home
;;; (register, stack slot, etc.) during emission. Bindings are owned
;;; by constructs and referenced by operand-binding descriptors within
;;; instructions. Their properties drive allocation decisions.

(defclass storage-binding ()
  ((%role     :accessor sbnd-role
              :initform nil
              :initarg  :role
              :documentation "Keyword naming what this value represents.")
   (%width    :accessor sbnd-width
              :initform 64
              :initarg  :width
              :documentation "Bit width of the stored value.")
   (%domain   :accessor sbnd-domain
              :initform :gpr
              :initarg  :domain
              :documentation "Abstract register domain: :gpr, :simd, :predicate, :stack, :any.")
   (%liveness :accessor sbnd-liveness
              :initform :scoped
              :initarg  :liveness
              :documentation "Liveness class: :loop-carried, :intra-iteration, :constant, :scoped.")
   (%priority :accessor sbnd-priority
              :initform 5
              :initarg  :priority
              :documentation "Numeric priority for register allocation; higher = prefer register over spill."))
  (:documentation "A declaration of a value requiring a physical storage location during emission. Owned by assembly-construct instances, referenced by operand-binding descriptors."))

;;; ============================================================
;;; Operand Descriptors
;;; ============================================================
;;; These describe what an instruction's operands refer to. They
;;; mediate between the abstract world (storage bindings) and the
;;; concrete world (physical registers, immediates, memory addresses).

(defclass operand-descriptor ()
  ((%access :accessor oprd-access
            :initform :read
            :initarg  :access
            :documentation "Access mode: :read, :write, or :read-write."))
  (:documentation "Abstract root class for instruction operand descriptors."))

(defclass operand-register (operand-descriptor)
  ((%register :accessor oprr-register
              :initform nil
              :initarg  :register
              :documentation "A specific physical register: keyword or SpecOps register instance."))
  (:documentation "An operand referencing a specific physical register."))

(defclass operand-immediate (operand-descriptor)
  ((%value :accessor opri-value
           :initform nil
           :initarg  :value
           :documentation "The constant value of this immediate operand."))
  (:documentation "An operand carrying a constant immediate value."))

(defclass operand-memory (operand-descriptor)
  ((%mas :accessor oprm-mas
         :initform nil
         :initarg  :mas
         :documentation "A SpecOps memory-access-scheme instance describing the address computation."))
  (:documentation "An operand referencing a memory location via a SpecOps memory-access-scheme."))

(defclass operand-binding (operand-descriptor)
  ((%binding :accessor oprb-binding
             :initform nil
             :initarg  :binding
             :documentation "The storage-binding instance this operand references."))
  (:documentation "A virtual operand referencing a storage-binding. Resolved to a physical location during emission by the inventory."))
