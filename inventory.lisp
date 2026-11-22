;;;; inventory.lisp
;;;; The inventory class and emission protocol for the Mission framework.
;;;; The inventory is the runtime context carrying the assembler reference,
;;;; register assignments, and resource budget through emission.

(in-package #:mission)

;;; ============================================================
;;; Inventory
;;; ============================================================
;;; The single context object threaded through emission. Carries
;;; everything needed to emit code: what assembler we're targeting,
;;; what registers are available, what's currently assigned, and
;;; what features exist. Methods needing architecture dispatch
;;; call through the inventory's assembler reference.

(defclass inventory ()
  ((%assembler  :accessor inv-assembler
                :initform nil
                :initarg  :assembler
                :documentation "Back-reference to the SpecOps assembler instance. Provides access to register files, ISA features, and encoding capabilities.")
   (%assignments :accessor inv-assignments
                 :initform nil
                 :initarg  :assignments
                 :documentation "Hash table mapping storage-binding instances to physical register keywords.")
   (%committed  :accessor inv-committed
                :initform nil
                :initarg  :committed
                :documentation "Set (hash table) of register keywords currently in use.")
   (%spills     :accessor inv-spills
                :initform nil
                :initarg  :spills
                :documentation "List of (storage-binding . stack-offset) pairs for spilled values.")
   (%stack-depth :accessor inv-stack-depth
                :initform 0
                :initarg  :stack-depth
                :documentation "Current stack consumption in bytes."))
  (:documentation "The inventory of compute resources attached to a given assembler. Threaded through emission as the single context argument alongside the element being emitted. Tracks register assignments, spills, and available resources. Architecture subclasses may be defined for target-specific tracking."))

(defmethod initialize-instance :after ((inv inventory) &key)
  "Initialize the assignment and committed tables if not provided."
  (unless (inv-assignments inv)
    (setf (inv-assignments inv) (make-hash-table :test #'eq)))
  (unless (inv-committed inv)
    (setf (inv-committed inv) (make-hash-table :test #'eq))))

;;; ============================================================
;;; Emission Protocol
;;; ============================================================

(defgeneric emit (element inventory)
  (:documentation "Emit instruction forms for ELEMENT using resources from INVENTORY.
Returns (values instruction-forms updated-inventory) where instruction-forms
is a list of SpecOps-compatible instruction forms (lists and/or label symbols)
ready for passage to SpecOps compose, and updated-inventory reflects any
allocation changes made during emission."))

(defmethod emit ((element assembly-element) (inv inventory))
  "Default emission method. Signals that a subclass has not implemented emission."
  (error "No emit method defined for ~a with inventory ~a." (type-of element) (type-of inv)))

(defmethod emit ((label assembly-label) (inv inventory))
  "Emit a label as a bare symbol for SpecOps."
  (values (list (alab-name label)) inv))

(defmethod emit ((seq code-sequence) (inv inventory))
  "Emit a code-sequence by emitting each item in order, accumulating forms."
  (let ((forms nil)
        (current-inv inv))
    (dolist (item (cseq-items seq))
      (cond
        ;; Raw list forms pass through directly to SpecOps
        ((and (listp item) (not (typep item 'assembly-element)))
         (push item forms))
        ;; Assembly elements are emitted recursively
        ((typep item 'assembly-element)
         (multiple-value-bind (item-forms new-inv) (emit item current-inv)
           (setf forms (append (reverse item-forms) forms)
                 current-inv new-inv)))
        ;; Bare symbols treated as labels
        ((symbolp item)
         (push item forms))
        (t (error "Unrecognized item in code-sequence: ~a" item))))
    (values (nreverse forms) current-inv)))

;;; ============================================================
;;; Condition Inversion
;;; ============================================================

(defgeneric invert-condition (condition inventory)
  (:documentation "Return the inverse condition keyword for branch emission.
Used by guarded-section to emit a forward jump that skips the body when
the guard condition is NOT met. Each architecture maps its own condition
code set; the inventory's assembler determines which mapping to use."))

(defmethod invert-condition (condition (inv inventory))
  "Default condition inversion using a portable mapping of common conditions."
  (case condition
    (:zero        :not-zero)
    (:not-zero    :zero)
    (:equal       :not-equal)
    (:not-equal   :equal)
    (:below       :above-equal)
    (:above-equal :below)
    (:above       :below-equal)
    (:below-equal :above)
    (:less        :greater-equal)
    (:greater-equal :less)
    (:greater     :less-equal)
    (:less-equal  :greater)
    (:overflow    :not-overflow)
    (:not-overflow :overflow)
    (:sign        :not-sign)
    (:not-sign    :sign)
    (:carry       :not-carry)
    (:not-carry   :carry)
    (t (error "Unknown condition to invert: ~a" condition))))

;;; ============================================================
;;; Recognition Protocol (stub)
;;; ============================================================

(defgeneric recognize (construct-type assembler instruction-stream)
  (:documentation "Attempt to recognize a structural pattern in INSTRUCTION-STREAM matching
CONSTRUCT-TYPE. Returns (values construct remaining-stream) on success, or NIL
if no match is found. This is the inverse of emit: where emit produces instruction
forms from construct trees, recognize recovers construct trees from instruction forms."))

(defmethod recognize (construct-type assembler instruction-stream)
  "Default recognition stub. Recognition is not yet implemented."
  (declare (ignore construct-type assembler instruction-stream))
  nil)
