(in-package #:cl-asciiquarium/test)

(describe "christmas window transitions"
  (it "changes one window at each lighting and extinguishing boundary"
    (let ((world (christmas-test-world :daycycle-p nil :theme :coral)))
      (dolist (case '((1264 (0 0 1)) (1265 (0 1 1))
                      (1429 (0 1 1)) (1430 (1 1 1))
                      (2914 (1 1 1)) (2915 (0 1 1))
                      (3079 (0 1 1)) (3080 (0 0 1))
                      (3244 (0 0 1)) (3245 (0 0 0))))
        (christmas-test-at world (first case))
        (expect (christmas-test-house-frames world) :to-equal (second case)))))
  (it "preserves a summoned sleigh and its remaining lifetime across resize"
    (let ((world (christmas-test-world)))
      (world-apply-key-events world (decode-input "g"))
      (christmas-test-advance world 100)
      (let* ((sleigh (christmas-test-kind world :sleigh))
             (ttl (cl-asciiquarium::creature-ttl sleigh)))
        (world-resize world 100 30)
        (expect (christmas-test-kind world :sleigh) :to-be sleigh)
        (expect (cl-asciiquarium::creature-ttl sleigh) :to-be ttl)
        (expect (cl-asciiquarium::creature-x sleigh) :to-be (- (floor (* 100 124) 495) 12))
        (expect (christmas-test-count world :sleigh) :to-be 1)
        (christmas-test-advance world (1- ttl))
        (expect (christmas-test-kind world :sleigh) :to-be sleigh)
        (world-advance world)
        (expect (christmas-test-kind world :sleigh) :to-be-falsy)))))

