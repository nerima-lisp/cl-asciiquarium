(in-package #:cl-asciiquarium/test)

(progn
  (defparameter *density-motion-enabled* '((:christmas . nil) (:winter . nil) (:sakura . nil)))
  (defun density-positions (world)
    (let ((positions (make-hash-table :test #'eq)))
      (dolist (creature (cl-asciiquarium::world-%creatures world) positions)
        (unless (or (cl-asciiquarium::creature-removep creature)
                    (member (cl-asciiquarium::creature-kind creature)
                            '(:rain-sheet :storm-sheet :snow-sheet :flash :petal-curtain)))
          (setf (gethash creature positions)
                (list (floor (cl-asciiquarium::creature-x creature))
                      (floor (cl-asciiquarium::creature-y creature))
                      (signature-visible-p creature (world-width world) (1- (world-height world)))))))))
  (defun density-moving (before after)
    (let ((moving nil))
      (maphash (lambda (creature position)
                 (let ((old (gethash creature before)))
                   (when (and old (third position)
                              (or (/= (first old) (first position)) (/= (second old) (second position))))
                     (push creature moving)))) after)
      moving))
  (describe "seasonal scene density"
    (it "meets fill and moving-creature limits at every story midpoint"
      (dolist (scene '(:christmas :winter :sakura))
        (dolist (size '((60 18) (80 24) (200 50)))
          (destructuring-bind (width height) size
            (loop for seed from 1 to 3 do
              (dolist (weather (cl-asciiquarium::scene-definition-weather
                                (cl-asciiquarium::scene-definition-for scene)))
                (with-seeded-random-state (seed)
                  (let ((world (make-world :scene scene :width width :height height))
                        (screen (make-screen width height)))
                    (cl-asciiquarium::world-change-weather world weather)
                    (setf (cl-asciiquarium::world-weather-at world) 10000)
                    (dotimes (scene-index 6)
                      (dotimes (tick (1- (if (zerop scene-index) 275 550)))
                        (world-advance world))
                      (let ((before (density-positions world)))
                      (world-advance world)
                      (draw-world screen world)
                      (let* ((painted (loop for y below (1- height)
                                            sum (loop for x below width
                                                      count (char/= #\Space
                                                                    (cell-char (screen-cell screen x y))))))
                             (total (* width (1- height)))
                             (maximum (if (member weather '(:storm :blizzard)) 55 45))
                             (moving (length (density-moving before (density-positions world)))))
                        (unless (and (<= (* 100 painted) (* maximum total))
                                     (or (= width 200) (>= (* 100 painted) (* 30 total)))
                                     (<= moving 20))
                          (error "Density failure: ~S ~S seed ~D ~S scene ~D fill ~,2F%% moving ~D"
                                 scene size seed weather (1+ scene-index)
                                 (* 100.0 (/ painted total)) moving)))))))))))))))

(defun density-check-motion-window (world)
  (let ((previous (density-positions world)) (seen (make-hash-table :test #'eq)) (total 0))
    (dotimes (tick 540)
      (world-advance world)
      (let* ((now (density-positions world)) (moving (density-moving previous now)))
        (when (> (length moving) 20) (error "Too many moving creatures"))
        (dolist (creature moving) (setf (gethash creature seen) t))
        (setf previous now))
      (when (= (mod tick 20) 19)
        (let ((count (hash-table-count seen)))
          (when (< count 3) (error "Fewer than three movers in one second"))
          (incf total count) (clrhash seen))))
    (when (< total (* 27 6)) (error "Average motion below six per second"))))

(describe "seasonal motion thresholds"
  (it "checks full-scene motion where enabled"
    (dolist (entry *density-motion-enabled*)
      (when (cdr entry)
        (dolist (size '((60 18) (80 24) (200 50)))
          (loop for seed from 1 to 3 do
            (dolist (weather (cl-asciiquarium::scene-definition-weather
                              (cl-asciiquarium::scene-definition-for (car entry))))
              (with-seeded-random-state (seed)
                (let ((world (make-world :scene (car entry) :width (first size) :height (second size))))
                  (cl-asciiquarium::world-change-weather world weather)
                  (setf (cl-asciiquarium::world-weather-at world) 10000)
                  (dotimes (scene 6)
                    (density-check-motion-window world)
                    (dotimes (tick 10) (world-advance world))))))))))))

