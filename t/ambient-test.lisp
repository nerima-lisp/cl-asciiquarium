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

(progn
 (describe "ambient registration" (it "checks the combined period of registered declarations in each story scene"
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
        (check-style '(143 170 187) '(20 40 56))
        (dotimes (tick 1110) (world-advance world))
        (check-style '(122 143 162) '(33 27 50))
        (dotimes (tick 1100) (world-advance world))
        (check-style '(112 122 154) '(12 18 38)))))
  (it "rejects a color role absent from the scene palette"
    (let* ((declaration (cl-asciiquarium::make-ambient
                         :kind :ambient-invalid-role :layer :far :path :frames
                         :period 4000 :role :snowdim :frames '("x")))
           (cl-asciiquarium::*scene-ambient* (list (cons :christmas (list declaration))))
           (message (handler-case (progn (make-world :scene :christmas) nil)
                      (error (condition) (princ-to-string condition)))))
      (unless (and message (search "SNOWDIM" message) (search "CHRISTMAS" message))
        (error "Missing scene color role was not rejected: ~S" message)))))
 (describe "christmas ambient contracts" (it "scales reference positions and delays the reindeer until the second half of scene three"
    (let* ((world (make-world :scene :christmas :width 80 :height 24))
           (declarations (cdr (assoc :christmas cl-asciiquarium::*scene-ambient*)))
           (smoke (find :ambient-smoke-a declarations :key #'cl-asciiquarium::ambient-kind)))
      (multiple-value-bind (x y) (cl-asciiquarium::ambient-position smoke 0 200 50)
        (unless (and (= x 20) (= y 13)) (error "Reference position is incorrect: ~D,~D" x y)))
      (flet ((reindeer () (find :ambient-reindeer (cl-asciiquarium::world-%creatures world)
                                :key #'cl-asciiquarium::creature-kind)))
        (setf (cl-asciiquarium::world-tick world) 1374)
        (cl-asciiquarium::advance-ambient world)
        (when (reindeer) (error "Reindeer appeared before scene three midpoint"))
        (incf (cl-asciiquarium::world-tick world))
        (cl-asciiquarium::advance-ambient world)
        (unless (reindeer) (error "Reindeer missing after scene three midpoint"))
        (setf (cl-asciiquarium::world-tick world) 2200)
        (cl-asciiquarium::advance-ambient world)
        (unless (reindeer) (error "Reindeer missing at scene five start")))))
  (it "only spawns a single short-lived shooting star in scenes five and six"
    (let ((world (make-world :scene :christmas :width 80 :height 24)))
      (setf (cl-asciiquarium::world-guest-cooldown world) 10000)
      (flet ((stars () (count :christmas-shooting-star (cl-asciiquarium::world-%creatures world)
                              :key #'cl-asciiquarium::creature-kind)))
        (cl-asciiquarium::christmas-shooting-star world)
        (unless (zerop (stars)) (error "Star appeared before scene five"))
        (setf (cl-asciiquarium::world-tick world) 2200)
        (cl-asciiquarium::christmas-shooting-star world)
        (cl-asciiquarium::christmas-shooting-star world)
        (unless (= (stars) 1) (error "Star count was not one"))
        (dotimes (tick 19) (world-advance world))
        (unless (= (stars) 1) (error "Star expired before one second"))
        (world-advance world)
        (unless (zerop (stars)) (error "Star did not expire"))
        (setf (cl-asciiquarium::world-tick world) 2750)
        (cl-asciiquarium::christmas-shooting-star world)
        (unless (= (stars) 1) (error "Star missing in scene six")))))
 (it "keeps existing actors when the reindeer joins"
   (let ((world (make-world :scene :christmas)))
     (setf (cl-asciiquarium::world-tick world) 1374)
     (cl-asciiquarium::advance-ambient world)
     (let ((cloud (find :ambient-cloud-a (cl-asciiquarium::world-%creatures world)
                        :key #'cl-asciiquarium::creature-kind)))
       (incf (cl-asciiquarium::world-tick world))
       (cl-asciiquarium::advance-ambient world)
       (unless (and cloud (eq cloud (find :ambient-cloud-a (cl-asciiquarium::world-%creatures world)
                                        :key #'cl-asciiquarium::creature-kind)))
         (error "Existing cloud was replaced at the reindeer entrance")))))
 (it "removes a shooting star when scene six ends"
   (let ((world (make-world :scene :christmas)))
     (setf (cl-asciiquarium::world-tick world) 3299
           (cl-asciiquarium::world-guest-cooldown world) 10000)
     (cl-asciiquarium::christmas-shooting-star world)
     (world-advance world)
     (when (find :christmas-shooting-star (cl-asciiquarium::world-%creatures world)
                 :key #'cl-asciiquarium::creature-kind)
       (error "Star remained after scene six"))))
 (it "does not draw guest randomness before scene five"
   (let* ((world (make-world :scene :christmas))
          (*random-state* (sb-ext:seed-random-state 42))
          (state (make-random-state *random-state*)))
     (dotimes (tick 2200)
       (setf (cl-asciiquarium::world-tick world) tick
             (cl-asciiquarium::world-guest-cooldown world) 0)
       (cl-asciiquarium::maybe-spawn-scene-guest world)
       (cl-asciiquarium::christmas-shooting-star world)
       (unless (equalp *random-state* state)
         (error "Guest lottery consumed randomness at tick ~D" tick))
       (when (find :christmas-shooting-star (cl-asciiquarium::world-%creatures world)
                   :key #'cl-asciiquarium::creature-kind)
         (error "Star appeared at tick ~D" tick)))))))

(defun check-christmas-declarations (rows)
  (let ((declarations (cdr (assoc :christmas cl-asciiquarium::*scene-ambient*))))
    (dolist (row rows)
      (destructuring-bind (kind layer path speed period scenes role) row
        (let ((ambient (find kind declarations :key #'cl-asciiquarium::ambient-kind)))
          (unless ambient (error "Missing declaration ~S" kind))
          (unless (equal (list (cl-asciiquarium::ambient-layer ambient)
                               (cl-asciiquarium::ambient-path ambient)
                               (cl-asciiquarium::ambient-speed ambient)
                               (cl-asciiquarium::ambient-period ambient)
                               (cl-asciiquarium::ambient-scenes ambient)
                               (cl-asciiquarium::ambient-role ambient))
                         (list layer path speed period scenes role))
            (error "Incorrect declaration ~S" kind)))))))

(progn
(describe "christmas declaration values"
  (it "fixes both clouds" (check-christmas-declarations
    '((:ambient-cloud-a :far :one-way 2/5 460 (1 2 3 4 5 6) :cloud)
      (:ambient-cloud-b :far :one-way 2/5 380 (1 2 3 4 5 6) :cloud))))
  (it "fixes the cat" (check-christmas-declarations
    '((:ambient-cat :middle :sine 3/2 260 (2 3 4 5 6) :person))))
  (it "fixes both villagers" (check-christmas-declarations
    '((:ambient-villager-a :middle :round-trip 3/4 340 (2 3 4 5 6) :person)
      (:ambient-villager-b :middle :round-trip 3/4 580 (2 3 4 5 6) :person))))
  (it "fixes all four skaters" (check-christmas-declarations
    '((:ambient-skater-a :middle :sine 3/2 260 (1 2 3 4 5 6) :person)
      (:ambient-skater-b :middle :sine 3/2 340 (1 2 3 4 5 6) :person)
      (:ambient-skater-c :middle :sine 3/2 380 (1) :person)
      (:ambient-skater-d :middle :sine 3/2 460 (1) :person))))
  (it "fixes the dog" (check-christmas-declarations
    '((:ambient-dog :near :round-trip 2 220 (3 4 5 6) :person))))
  (it "fixes the reindeer" (check-christmas-declarations
    '((:ambient-reindeer :far :one-way -3/2 290 (3 5) :person))))
  (it "fixes all three smoke plumes" (check-christmas-declarations
    '((:ambient-smoke-a :middle :frames 0 13 (1 2 3 4 5 6) :cloud)
      (:ambient-smoke-b :middle :frames 0 17 (1 2 3 4 5 6) :cloud)
      (:ambient-smoke-c :middle :frames 0 19 (1 2 3 4 5 6) :cloud))))
  (it "wraps clouds at the screen edge"
    (let* ((declarations (cdr (assoc :christmas cl-asciiquarium::*scene-ambient*)))
           (cloud (find :ambient-cloud-a declarations :key #'cl-asciiquarium::ambient-kind)))
      (unless (and (cl-asciiquarium::ambient-wrap-p cloud)
                   (= (cl-asciiquarium::ambient-position cloud 3900 80 24) 78)
                   (= (cl-asciiquarium::ambient-position cloud 4000 80 24) 0)
                   (= (cl-asciiquarium::ambient-position cloud 1000 60 18) 20)
                   (= (cl-asciiquarium::ambient-position cloud 1000 200 50) 20))
        (error "Cloud did not wrap at the screen edge"))))
  (it "starts reindeer at the right edge in scenes three and five"
    (let ((world (make-world :scene :christmas :width 80 :height 24)))
      (dolist (tick '(1375 2200))
        (setf (cl-asciiquarium::world-tick world) tick)
        (cl-asciiquarium::advance-ambient world)
        (let ((reindeer (find :ambient-reindeer (cl-asciiquarium::world-%creatures world)
                              :key #'cl-asciiquarium::creature-kind)))
          (unless (and reindeer (= (cl-asciiquarium::creature-x reindeer) 79))
            (error "Reindeer did not enter at the edge at tick ~D" tick))))
      (setf (cl-asciiquarium::world-tick world) 2489)
      (cl-asciiquarium::advance-ambient world)
      (let* ((reindeer (find :ambient-reindeer (cl-asciiquarium::world-%creatures world)
                             :key #'cl-asciiquarium::creature-kind))
             (before (cl-asciiquarium::creature-x reindeer)))
        (incf (cl-asciiquarium::world-tick world))
        (cl-asciiquarium::advance-ambient world)
        (unless (<= (abs (- before (cl-asciiquarium::creature-x reindeer))) 1)
          (error "Reindeer jumped at its declared period")))))
  (it "fixes shooting star movement, layer, and color"
    (let ((world (make-world :scene :christmas)))
      (setf (cl-asciiquarium::world-tick world) 2200)
      (cl-asciiquarium::christmas-shooting-star world)
      (let* ((star (find :christmas-shooting-star (cl-asciiquarium::world-%creatures world)
                         :key #'cl-asciiquarium::creature-kind))
             (entity (cl-asciiquarium::creature-entity star))
             (cl-asciiquarium::*scene-palette* :christmas))
        (unless (and (= (cl-asciiquarium::entity-dx entity) 3/4)
                     (= (cl-asciiquarium::entity-dy entity) 1/10)
                     (= (cl-asciiquarium::creature-z star) 1)
                     (equal (cl-asciiquarium::creature-style star)
                            (cl-asciiquarium::color-style :far :theme (cl-asciiquarium::world-theme world))))
          (error "Incorrect shooting star"))))))
(describe "seasonal guest random state"
  (it "keeps global randomness unchanged and repeats the same seeded lottery"
    (labels ((sample ()
               (let* ((*random-state* (sb-ext:seed-random-state 77))
                      (world (make-world :scene :winter))
                      (before (make-random-state *random-state*))
                      (choices nil)
                      (cl-asciiquarium::*scene-guest-spawners*
                        (list (cons :winter
                                    (list (list '(1) (lambda (w) (declare (ignore w)) (push :a choices)) :isolated)
                                          (list '(1) (lambda (w) (declare (ignore w)) (push :b choices)) :isolated))))))
                 (let ((delays nil))
                   (dotimes (i 8)
                     (setf (cl-asciiquarium::world-guest-cooldown world) 0)
                     (cl-asciiquarium::maybe-spawn-scene-guest world)
                     (push (cl-asciiquarium::world-guest-cooldown world) delays))
                   (unless (equalp before *random-state*) (error "Guest lottery changed global randomness"))
                   (list choices delays)))))
      (unless (equal (sample) (sample)) (error "Guest lottery is not reproducible"))))
  (it "does not consume guest randomness without an eligible scene"
    (let* ((world (make-world :scene :winter))
           (before (make-random-state (cl-asciiquarium::world-guest-random-state world)))
           (cl-asciiquarium::*scene-guest-spawners* (list (cons :winter (list (list '(2) #'identity :isolated))))))
      (cl-asciiquarium::maybe-spawn-scene-guest world)
      (unless (equalp before (cl-asciiquarium::world-guest-random-state world))
        (error "Guest lottery drew outside an eligible scene")))))
)
