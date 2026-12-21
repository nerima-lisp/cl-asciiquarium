(in-package #:cl-asciiquarium/test)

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
    (unless (> (lcm 260 340 460) 3300) (error "Period too short"))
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
