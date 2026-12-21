(in-package #:cl-asciiquarium/test)

(progn
  (defun density-moving-count (world)
    (loop for creature in (cl-asciiquarium::world-%creatures world)
          for kind = (cl-asciiquarium::creature-kind creature)
          when (and (member kind '(:hat-child :christmas-child :sleigh :fisher :fox :hare
                                    :winter-guest :petal-raft :duck-family :koi))
                    (signature-visible-p creature (world-width world) (world-height world)))
            sum (if (eq kind :duck-family) 4 1)))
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
                      (dotimes (tick (if (zerop scene-index) 275 550))
                        (world-advance world))
                      (draw-world screen world)
                      (let* ((painted (loop for y below (1- height)
                                            sum (loop for x below width
                                                      count (char/= #\Space
                                                                    (cell-char (screen-cell screen x y))))))
                             (total (* width (1- height)))
                             (maximum (if (member weather '(:storm :blizzard)) 55 45))
                             (moving (density-moving-count world)))
                        (unless (and (<= (* 100 painted) (* maximum total))
                                     (or (= width 200) (>= (* 100 painted) (* 30 total)))
                                     (<= moving 10))
                          (error "Density failure: ~S ~S seed ~D ~S scene ~D fill ~,2F%% moving ~D"
                                 scene size seed weather (1+ scene-index)
                                 (* 100.0 (/ painted total)) moving))))))))))))))

