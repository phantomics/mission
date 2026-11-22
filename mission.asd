;;;; mission.asd
;;;; Machine Instruction Synthesis by Symbolic Intermediate Object Nodes

(asdf:defsystem #:mission
  :description "A meta-assembler framework for synthesizing structured instruction sequences from CLOS object compositions."
  :author "Andrew Sengul"
  :license "BSD"
  :version "0.0.1"
  :serial t
  :depends-on (#:specops)
  :components ((:file "package")
               (:file "operands")
               (:file "elements")
               (:file "inventory")))
