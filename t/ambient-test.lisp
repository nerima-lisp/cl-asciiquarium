(in-package #:cl-asciiquarium/test)

(defun check-ambient-periods (registry)
  (dolist (entry registry)
    (loop for story from 1 to 6 do
      (let ((periods (loop for declaration in (cdr entry)
                           when (member story (cl-asciiquarium::ambient-scenes declaration))
                             collect (cl-asciiquarium::ambient-period declaration))))
        (when (and periods (<= (reduce #'lcm periods) 3300))
          (error "Ambient periods repeat too soon: ~S scene ~D" (car entry) story))))))

(describe "ambient paths"
  (it "calculates each path from the story tick without randomness"
    (dolist (path '(:one-way :round-trip :sine :arc :frames))
      (let* ((ambient (cl-asciiquarium::make-ambient
                       :kind :ambient-test :layer :far :path path :period 260
                       :speed 1 :role :muted :frames '("x") :x 2 :y 4))
             (state (sb-ext:seed-random-state 123))
             (*random-state* (make-random-state state)))
        (multiple-value-bind (x y) (cl-asciiquarium::ambient-position ambient 65 80 24)
          (multiple-value-bind (x2 y2) (cl-asciiquarium::ambient-position ambient 325 80 24)
            (unless (and (= x x2) (= y y2)) (error "Nonperiodic path ~S" path)))
          (unless (and (<= 0 x 79) (<= 0 y 22)) (error "Out of bounds")))
        (unless (= (random 100000) (random 100000 state)) (error "Path drew randomness")))))
  (it "allows long combined periods and reduces small-screen declarations"
    (let* ((large (cl-asciiquarium::make-ambient :kind :ambient-large :layer :near
                   :path :frames :period 17 :role :muted :frames '("x")))
           (small (cl-asciiquarium::make-ambient :kind :ambient-small :layer :far
                   :path :frames :period 19 :role :muted :frames '("x") :small-p t))
           (cl-asciiquarium::*scene-ambient* (list (cons :winter (list large small))))
           (world (make-world :scene :winter :width 60 :height 18)))
      (unless (equal (cl-asciiquarium::ambient-declarations world) (list small))
        (error "Small screen did not reduce declarations"))))
  (it "rebuilds registered creatures on resize and holds frames in calm mode"
    (let* ((declaration (cl-asciiquarium::make-ambient
                         :kind :ambient-test :layer :far :path :frames
                         :period 2 :role :muted :frames '("x" "y") :small-p t))
           (cl-asciiquarium::*scene-ambient* (list (cons :winter (list declaration))))
           (world (make-world :scene :winter :width 80 :height 24 :calm-p t)))
      (dotimes (tick 5) (world-advance world))
      (cl-asciiquarium::world-resize world 60 18)
      (let ((creatures (remove-if-not
                        (lambda (creature) (eq (cl-asciiquarium::creature-kind creature) :ambient-test))
                        (cl-asciiquarium::world-%creatures world))))
        (unless (and (= 1 (length creatures))
                     (zerop (cl-asciiquarium::creature-frame-index (first creatures))))
          (error "Ambient resize or calm behavior failed")))))
  (it "creates and removes creatures at their declared story scenes"
    (let* ((declaration (cl-asciiquarium::make-ambient
                         :kind :ambient-test :layer :far :path :one-way
                         :period 260 :role :far :frames '("x") :scenes '(2)))
           (cl-asciiquarium::*scene-ambient* (list (cons :winter (list declaration))))
           (world (make-world :scene :winter)))
      (flet ((present-p () (find :ambient-test (cl-asciiquarium::world-%creatures world)
                                 :key #'cl-asciiquarium::creature-kind)))
        (when (present-p) (error "Ambient appeared before its scene"))
        (dotimes (tick 550) (world-advance world))
        (unless (present-p) (error "Ambient missing in its scene"))
        (dotimes (tick 550) (world-advance world))
        (when (present-p) (error "Ambient remained after its scene")))))
  (it "marks frame changes for rendering"
    (let* ((declaration (cl-asciiquarium::make-ambient
                         :kind :ambient-test :layer :far :path :frames
                         :period 2 :role :muted :frames '("x" "y")))
           (cl-asciiquarium::*scene-ambient* (list (cons :winter (list declaration))))
           (world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-tick world) 2
            (cl-asciiquarium::world-render-change-count world) 0)
      (cl-asciiquarium::advance-ambient world)
      (unless (plusp (cl-asciiquarium::world-render-change-count world))
        (error "Frame change was not marked for rendering")))))

(describe "ambient registration"
  (it "checks the combined period of registered declarations in each story scene"
    (check-ambient-periods cl-asciiquarium::*scene-ambient*)
    (check-ambient-periods '((:winter)))
    (let* ((declarations (loop for period in '(275 550 1100)
                               collect (cl-asciiquarium::make-ambient
                                        :kind :ambient-period-test :layer :far :path :frames
                                        :period period :role :muted :frames '("x"))))
           (rejected (handler-case (progn (check-ambient-periods (list (cons :winter declarations))) nil)
                       (error () t))))
      (unless rejected (error "Short combined periods were accepted"))))
  (it "recolors the foreground and background at daypart transitions"
    (let* ((cl-asciiquarium::*color-mode* :truecolor)
           (declaration (cl-asciiquarium::make-ambient
                         :kind :ambient-color-test :layer :far :path :frames
                         :period 4000 :role :muted :frames '("x")))
           (cl-asciiquarium::*scene-ambient* (list (cons :winter (list declaration))))
           (world (make-world :scene :winter :width 80 :height 24 :daycycle-p t))
           (creature (find :ambient-color-test (cl-asciiquarium::world-%creatures world)
                           :key #'cl-asciiquarium::creature-kind)))
      (unless creature (error "Ambient test creature missing"))
      (flet ((check-style (fg bg)
               (let ((style (cl-asciiquarium::creature-style creature)))
                 (unless (and (member (apply #'style-fg fg) style :test #'equal)
                              (member (apply #'cl-tty-kit:style-bg bg) style :test #'equal))
                   (error "Incorrect ambient style: ~S" style)))))
        (check-style '(143 170 187) '(15 34 48))
        (dotimes (tick 1110) (world-advance world))
        (check-style '(122 143 162) '(11 20 32))
        (dotimes (tick 1100) (world-advance world))
        (check-style '(112 122 154) '(10 13 24)))))
  (it "rejects a color role absent from the scene palette"
    (let* ((declaration (cl-asciiquarium::make-ambient
                         :kind :ambient-invalid-role :layer :far :path :frames
                         :period 4000 :role :snowdim :frames '("x")))
           (cl-asciiquarium::*scene-ambient* (list (cons :christmas (list declaration))))
           (message (handler-case (progn (make-world :scene :christmas) nil)
                      (error (condition) (princ-to-string condition)))))
      (unless (and message (search "SNOWDIM" message) (search "CHRISTMAS" message))
        (error "Missing scene color role was not rejected: ~S" message)))))
