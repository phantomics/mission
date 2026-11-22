;;; compass.sexp — Compass project manifest
;;;
;;; Written by compass init. Read with a restricted reader: strings, integers,
;;; keywords, and lists only. Other keys, such as :commands, may be added by
;;; hand (Compass §5, §22).

(:namespaces ("MISSION")
 :doc-directory "doc/"
 :federation ((:namespace "SPECOPS" :path "../specops")
              (:namespace "APRIL" :path "../april")
              (:namespace "COMPASS" :path "../compass"))
 :stewards ((:namespace "MISSION" :steward "Andrew Sengul" :approval :solo)))
