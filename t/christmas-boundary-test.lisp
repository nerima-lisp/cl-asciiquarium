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
        (expect (christmas-test-house-frames world) :to-equal (second case))))))

