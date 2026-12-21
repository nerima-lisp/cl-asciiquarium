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
              (expect (creature-x (sakura-test-kind world :petal-raft)) :to-be end)))))))
  (it "draws the waterline at the scaled row on a small screen"
    (let* ((world (make-world :scene :sakura :width 60 :height 18))
           (screen (make-screen 60 18)))
      (draw-world screen world)
      (expect (> (loop for x below 60
                       count (find (cell-char (screen-cell screen x 8)) "≈~"))
                 40)
              :to-be-truthy)))
  (it "moves swallows during the day and hides them in a storm"
    (let* ((world (make-world :scene :sakura :width 80 :height 24))
           (swallows (sakura-test-kind world :sakura-swallows)))
      (sakura-test-at world 100)
      (expect (creature-x swallows) :to-be 19)
      (setf (cl-asciiquarium::world-weather world) :storm)
      (sakura-test-at world 100)
      (expect (creature-x swallows) :to-be -10)))
  (it "places the story koi at the tree during its leap"
    (let ((world (make-world :scene :sakura :width 80 :height 24)))
      (sakura-test-at world 1650)
      (let ((koi (sakura-test-kind world :koi)))
        (expect (< (creature-x koi) 0) :to-be-truthy)
        (sakura-test-at world 1925)
        (expect (creature-x koi) :to-be 43)
        (expect (cl-asciiquarium::creature-y koi) :to-be 10)
        (sakura-test-at world 2145)
        (expect (>= (cl-asciiquarium::creature-y koi) 24) :to-be-truthy))))
  (it "adds reflections as the lanterns light"
    (let* ((world (make-world :scene :sakura :width 80 :height 24))
           (lantern (sakura-test-kind world :lantern)))
      (sakura-test-at world 2200)
      (let ((unlit (nth 13 (cl-asciiquarium::split-sprite-lines
                            (cl-asciiquarium::creature-art lantern)))))
        (expect (char unlit 28) :to-be #\Space))
      (sakura-test-at world 2695)
      (let ((lit (nth 13 (cl-asciiquarium::split-sprite-lines
                          (cl-asciiquarium::creature-art lantern)))))
        (expect (char lit 28) :to-be #\|)))))

