(in-package #:cl-asciiquarium/test)

(progn
  (defparameter *density-motion-enabled* '((:christmas . t) (:winter . t) (:sakura . t)))
  (defun density-positions (world)
    (let ((positions (make-hash-table :test #'eq)))
      (dolist (creature (cl-asciiquarium::world-%creatures world) positions)
        (unless (or (cl-asciiquarium::creature-removep creature)
                    (member (cl-asciiquarium::creature-kind creature) '(:rain-sheet :storm-sheet :snow-sheet :flash :petal-curtain :winter-aurora)))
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
                      (dotimes (tick (- (if (zerop scene-index) 275 550) 20))
                        (world-advance world))
                      (let ((moving (density-advance-second world scene seed (1+ scene-index) 14)))
                      (draw-world screen world)
                      (let* ((painted (loop for y below (1- height)
                                            sum (loop for x below width
                                                      count (char/= #\Space
                                                                    (cell-char (screen-cell screen x y))))))
                             (total (* width (1- height)))
                             (maximum (if (member weather (quote (:storm :blizzard))) (if (eq scene :sakura) 50 55) 45)))
                        (unless (and (<= (* 100 painted) (* maximum total))
                                     (or (= width 200) (>= (* 100 painted) (* 30 total)))
                                     (<= moving 20))
                          (error "Density failure: ~S ~S seed ~D ~S scene ~D fill ~,2F%% moving ~D"
                                 scene size seed weather (1+ scene-index)
                                 (* 100.0 (/ painted total)) moving)))))))))))))))

(defun density-check-maximum (seen peak scene seed story second)
  (declare (ignorable peak))
  (let ((count (hash-table-count seen)))
    (when (> count 20)
      (error "Too many moving creatures: ~S seed ~D scene ~D second ~D: ~D"
             scene seed story second count))
    count))

(defun density-advance-second (world scene seed story second)
  (let ((previous (density-positions world)) (seen (make-hash-table :test #'eq)) (peak 0))
    (dotimes (tick 20)
      (world-advance world)
      (let* ((now (density-positions world)) (moving (density-moving previous now)))
        (setf peak (max peak (length moving)))
        (dolist (creature moving) (setf (gethash creature seen) t))
        (setf previous now)))
    (density-check-maximum seen peak scene seed story second)))

(defun density-check-motion-window (world scene seed story)
  (let ((total 0))
    (dotimes (second 27)
      (let ((count (density-advance-second world scene seed story (1+ second))))
        (when (< count 3)
          (error "Fewer than three movers: ~S seed ~D scene ~D second ~D" scene seed story (1+ second)))
        (incf total count)))
    (when (< total (* 27 6)) (error "Average motion below six: ~S seed ~D scene ~D" scene seed story))))

(describe "moving-creature upper bound"
  (it "counts distinct movers across the whole second"
    (let* ((declarations
             (loop for index below 25
                   collect (cl-asciiquarium::make-ambient
                            :kind (intern (format nil "AMBIENT-DENSITY-~D" index) :keyword)
                            :layer :far :path :round-trip :period 400 :phase (* 13 index)
                            :speed 3 :role :muted :frames '("x") :y 2)))
           (cl-asciiquarium::*scene-ambient* (list (cons :winter declarations)))
           (world (make-world :scene :winter :width 80 :height 24))
           (message (handler-case (progn (density-advance-second world :winter 73 1 1) nil)
                      (error (condition) (princ-to-string condition)))))
      (unless (and message (search "Too many moving creatures: :WINTER seed 73 scene 1 second 1" message))
        (error "The one-second upper bound did not reject 25 movers: ~S" message)))))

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
                    (density-check-motion-window world (car entry) seed (1+ scene))
                    (dotimes (tick 10) (world-advance world))))))))))))

