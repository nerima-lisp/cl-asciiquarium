(in-package #:cl-asciiquarium/test)

(describe "sakura raft motion"
  (it "finishes its last-scene journey by tick 495 at each supported size"
    (dolist (size '((60 18) (80 24) (200 50)))
      (destructuring-bind (width height) size
        (let ((world (make-world :scene :sakura :width width :height height)))
          (sakura-test-at world (+ 2750 494))
          (let ((before (creature-x (sakura-test-kind world :petal-raft))))
            (sakura-test-at world (+ 2750 495))
            (let ((end (creature-x (sakura-test-kind world :petal-raft))))
              (expect (< before end) :to-be-truthy)
              (expect end :to-be (- width 10))
              (sakura-test-at world (+ 2750 496))
              (expect (creature-x (sakura-test-kind world :petal-raft)) :to-be end))))))))

