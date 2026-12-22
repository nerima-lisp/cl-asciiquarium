(in-package #:cl-asciiquarium/test)

(describe "sakura small resize"
  (it "survives resizing to short screens"
    (dolist (size '((80 5) (40 3)))
      (destructuring-bind (width height) size
        (let ((world (make-world :scene :sakura :width 80 :height 24)))
          (world-resize world width height)
          (dotimes (tick 400)
            (world-advance world)
            (draw-world (make-screen width height) world)))))))

(describe "sakura foreground visibility"
  (it "does not let the bridge overlay cover the lantern"
    (with-seeded-random-state (1)
      (let* ((world (make-world :scene :sakura :width 80 :height 24))
             (screen (make-screen 80 24))
             (all (cl-asciiquarium::world-%creatures world)))
        (world-advance world)
        (draw-world screen world)
        (let ((with-bridge (loop for x from 28 to 32 collect (cell-char (screen-cell screen x 9)))))
          (cl-asciiquarium::%set-world-creatures
           world (remove :sakura-bridge-overlay all :key #'cl-asciiquarium::creature-kind))
          (draw-world screen world)
          (let ((without-bridge (loop for x from 28 to 32 collect (cell-char (screen-cell screen x 9)))))
            (expect with-bridge :to-equal without-bridge)))))))

(describe "sakura walking lanterns"
  (it "leaves the lanterns unlit in scene four"
    (let ((world (make-world :scene :sakura :width 80 :height 24)))
      (setf (cl-asciiquarium::world-story-start world) -1650)
      (cl-asciiquarium::advance-ambient world)
      (dolist (kind '(:ambient-sakura-walker-a :ambient-sakura-walker-b :ambient-sakura-walker-c))
        (let ((actor (find kind (cl-asciiquarium::world-%creatures world)
                           :key #'cl-asciiquarium::creature-kind)))
          (expect (cl-asciiquarium::creature-frame-index actor) :to-be 0))))))

(describe "sakura kite visibility"
  (it "keeps the kite clear of the branch on the top row"
    (let ((world (make-world :scene :sakura :width 80 :height 24)))
      (cl-asciiquarium::sakura-kite world)
      (dotimes (tick 200)
        (world-advance world)
        (let ((kite (find :sakura-kite (cl-asciiquarium::world-%creatures world)
                          :key #'cl-asciiquarium::creature-kind)))
          (expect (>= (cl-asciiquarium::creature-x kite) 8) :to-be-truthy))))))

(describe "sakura one-way movement"
  (it "wraps walkers and the boat only at the screen edge"
    (let ((declarations (cdr (assoc :sakura cl-asciiquarium::*scene-ambient*))))
      (dolist (kind '(:ambient-sakura-walker-a :ambient-sakura-walker-b
                      :ambient-sakura-walker-c :ambient-sakura-boat))
        (let ((ambient (find kind declarations :key #'cl-asciiquarium::ambient-kind))
              (previous nil))
          (dotimes (tick 3300)
            (let ((x (cl-asciiquarium::ambient-position ambient tick 80 24)))
              (when previous
                (expect (or (<= 0 (- x previous) 1)
                            (and (>= previous 78) (<= x 1))) :to-be-truthy))
              (setf previous x))))))))

(defun sakura-test-world (&rest options)
  (apply #'make-world :scene :sakura :width 80 :height 24 :fish-count 0 options))

(defun sakura-test-at (world tick)
  (setf (cl-asciiquarium::world-tick world) tick)
  (cl-asciiquarium::sakura-advance world)
  world)

(progn
  (defun sakura-test-kind (world kind) (cl-asciiquarium::sakura-find world kind))
  (defun sakura-story-frames ()
    (let* ((path (asdf:system-relative-pathname "cl-asciiquarium" "t/data/scenes/sakura/story-80x24.txt"))
           (text (uiop:read-file-string path :external-format :utf-8))
           (parts (uiop:split-string text :separator (list #\Page))))
      (unless (= (length parts) 13) (error "Expected 12 storyboard frames and one small frame"))
      (loop for part in parts repeat 12
            collect (uiop:split-string (string-trim '(#\Newline #\Return) part)
                                       :separator (list #\Newline)))))
  (defun sakura-story-cell (frame x y)
    (let ((row (nth y frame)))
      (if (< x (length row)) (char row x) #\Space)))
  (defun sakura-story-screen (index) (let* ((*random-state* (sb-ext:seed-random-state 1)) (world (make-world :scene :sakura :width 80 :height 24)) (screen (make-screen 80 24)) (weather (case index (5 :rain) (6 :storm) (otherwise :clear))) (tick (+ (* (floor index 2) 550) (if (oddp index) 275 0)))) (cl-asciiquarium::world-change-weather world weather) (setf (cl-asciiquarium::world-weather-at world) 10000) (dotimes (step tick) (world-advance world)) (cl-asciiquarium::%set-world-creatures world (remove-if (lambda (creature) (or (getf (cl-asciiquarium::creature-data creature) :ambient) (member (cl-asciiquarium::creature-kind creature) (quote (:rain-sheet :storm-sheet :petal-curtain :sakura-kite))))) (cl-asciiquarium::world-%creatures world))) (draw-world screen world) screen))
  (defun sakura-assert-region (frame screen index label y-start y-end x-start x-end)
    (loop for y from y-start below y-end do
      (loop for x from x-start below x-end
            for expected = (sakura-story-cell frame x y)
            for actual = (cell-char (screen-cell screen x y))
            unless (char= expected actual)
              do (error "Frame ~D ~A mismatch at (~D,~D): expected ~S got ~S"
                        (1+ index) label x y expected actual)))))

(describe "sakura story"
  (it "loads the reference storyboard"
    (let ((path (merge-pathnames "t/data/scenes/sakura/story-80x24.txt"
                                 (asdf:system-source-directory "cl-asciiquarium"))))
      (with-open-file (stream path)
        (expect (read-line stream nil) :to-be-truthy))))
  (it "starts with the tree, petals, raft and lanterns"
    (let ((world (sakura-test-world)))
      (dolist (kind '(:sakura-tree :petal-curtain :petal-raft :lantern))
        (expect (sakura-test-kind world kind) :to-be-truthy))))
  (it "opens the tree during the first scene"
    (let* ((world (sakura-test-world))
           (tree (sakura-test-kind world :sakura-tree)))
      (expect (cl-asciiquarium::creature-frame-index tree) :to-be 0)
      (sakura-test-at world 400)
      (expect (cl-asciiquarium::creature-frame-index tree) :to-be 2)))
  (it "moves a family of at least three ducks across the pond"
    (let ((world (sakura-test-world)))
      (sakura-test-at world 550)
      (let* ((duck (sakura-test-kind world :duck-family))
             (start (cl-asciiquarium::creature-x duck)))
        (expect duck :to-be-truthy)
        (expect (>= (count #\> (aref (cl-asciiquarium::creature-frames duck) 0)) 3) :to-be-truthy)
        (sakura-test-at world 1045)
        (expect (> (cl-asciiquarium::creature-x duck) start) :to-be-truthy))))
  (it "shows a leaping koi in the fourth scene"
    (let ((world (sakura-test-world)))
      (sakura-test-at world 1650)
      (let* ((koi (sakura-test-kind world :koi))
             (baseline (cl-asciiquarium::creature-y koi)))
        (sakura-test-at world 1850)
        (expect (< (cl-asciiquarium::creature-y koi) baseline) :to-be-truthy))))
  (it "moves petals twice as far in a storm"
    (let* ((world (sakura-test-world))
           (petals (sakura-test-kind world :petal-curtain)))
      (sakura-test-at world 1)
      (expect (cl-asciiquarium::creature-frame-index petals) :to-be 1)
      (setf (cl-asciiquarium::world-weather world) :storm)
      (sakura-test-at world 1)
      (expect (cl-asciiquarium::creature-frame-index petals) :to-be 2)))
  (it "moves the petal raft over time"
    (let* ((world (sakura-test-world))
           (raft (sakura-test-kind world :petal-raft))
           (start (cl-asciiquarium::creature-x raft)))
      (sakura-test-at world 20)
      (expect (> (cl-asciiquarium::creature-x raft) start) :to-be-truthy)))
  (it "lights lanterns by story scene with a fixed daytime theme"
    (let* ((world (sakura-test-world :daycycle-p nil :theme :coral))
           (lantern (sakura-test-kind world :lantern)))
      (sakura-test-at world 1650)
      (expect (cl-asciiquarium::creature-frame-index lantern) :to-be 0)
      (sakura-test-at world 2450)
      (expect (> (cl-asciiquarium::creature-frame-index lantern) 0) :to-be-truthy)
      (sakura-test-at world 2750)
      (expect (cl-asciiquarium::creature-frame-index lantern) :to-be 6)))
  (it "summons a guest and avoids duplicating its kind"
    (let ((world (sakura-test-world)))
      (world-apply-key-events world (decode-input "g"))
      (expect (sakura-test-kind world :duck-family) :to-be-truthy)
      (world-apply-key-events world (decode-input "g"))
      (world-apply-key-events world (decode-input "g"))
      (expect (count :duck-family (cl-asciiquarium::world-%creatures world)
                     :key #'cl-asciiquarium::creature-kind) :to-be 1)))
  (it "rebuilds the landscape without duplicate public kinds"
    (let ((world (sakura-test-world)))
      (cl-asciiquarium::populate-sakura world)
      (expect (count :sakura-tree (cl-asciiquarium::world-%creatures world)
                     :key #'cl-asciiquarium::creature-kind) :to-be 1)))
  (it "counts only public kinds in the status"
    (let ((world (sakura-test-world)))
      (multiple-value-bind (art mask roles) (cl-asciiquarium::sakura-status world)
        (declare (ignore mask roles))
        (expect (search "creatures 4" art) :to-be-truthy))))
  (it "renders only ASCII in ASCII mode"
    (let* ((cl-asciiquarium::*ascii* t)
           (world (sakura-test-world))
           (screen (make-screen 80 24)))
      (draw-world screen world)
      (expect (every (lambda (character) (< (char-code character) 128))
                     (cl-asciiquarium::screen-text screen)) :to-be-truthy)))
  (it "matches all storyboard keyframes and protected regions"
    (let ((frames (sakura-story-frames))
          (minimums '(1728 1575 1556 1566 1561 1520 1445 1551 1533 1526 1516 1515)))
      (loop for frame in frames for minimum in minimums for index from 0 do
        (unless (= (length frame) 24) (error "Frame ~D does not have 24 rows" (1+ index)))
        (let* ((screen (sakura-story-screen index))
               (matches (loop for y below 24 sum
                          (loop for x below 80
                                count (char= (sakura-story-cell frame x y)
                                             (cell-char (screen-cell screen x y)))))))
          (unless (>= matches minimum)
            (error "Frame ~D matches ~D cells, expected at least ~D" (1+ index) matches minimum))
          (sakura-assert-region frame screen index "reeds" 16 20 0 13)
          (sakura-assert-region frame screen index "reflection" 13 15 49 51))))))

(describe "sakura integration"
  (it "advances a complete cycle without consuming random numbers for the story"
    (let* ((world (sakura-test-world))
           (state (sb-ext:seed-random-state 42))
           (expected (make-random-state state)))
      (let ((*random-state* state))
        (dotimes (tick 3301)
          (sakura-test-at world tick))
        (expect (random 1000000) :to-be (let ((*random-state* expected)) (random 1000000))))
      (expect (cl-asciiquarium::world-story-number world) :to-be 1)))
  (it "advances naturally through all six scenes"
    (let ((world (sakura-test-world :calm-p t)))
      (dotimes (tick 3300)
        (world-advance world)
        (when (= tick 549) (expect (sakura-test-kind world :duck-family) :to-be-truthy))
        (when (= tick 1649) (expect (sakura-test-kind world :koi) :to-be-truthy)))
      (expect (cl-asciiquarium::world-story-number world) :to-be 1)))
  (it "returns the raft to the edge by the end of the last scene"
    (let ((world (sakura-test-world)))
      (sakura-test-at world (+ 2750 495))
      (expect (cl-asciiquarium::creature-x (sakura-test-kind world :petal-raft)) :to-be 70)))
  (it "keeps the scene composition after resize and redraw"
    (let ((world (sakura-test-world)))
      (world-resize world 60 18)
      (cl-asciiquarium::world-redraw world)
      (dolist (kind '(:sakura-tree :petal-curtain :petal-raft :lantern))
        (expect (count kind (cl-asciiquarium::world-%creatures world)
                       :key #'cl-asciiquarium::creature-kind) :to-be 1))))
  (it "keeps nonblank density within the requested range"
    (dolist (size '((60 18) (80 24)))
      (dolist (weather '(:clear :rain :storm))
        (dotimes (scene 6)
          (let* ((width (first size))
                 (height (second size))
                 (world (make-world :scene :sakura :width width :height height :fish-count 0))
                 (screen (make-screen width height)))
            (cl-asciiquarium::world-change-weather world weather)
            (sakura-test-at world (+ (* scene 550) 275))
            (draw-world screen world)
            (let ((painted (loop for y below (1- height)
                                 sum (loop for x below width
                                           count (char/= #\Space (cell-char (screen-cell screen x y)))))))
              (expect (>= (* 100 painted) (* 30 width (1- height))) :to-be-truthy)
              (expect (<= (* 100 painted) (* (if (eq weather :storm) 55 45) width (1- height)))
                      :to-be-truthy)))))))
  (it "keeps the top branch in the first four rows"
    (let* ((world (sakura-test-world))
           (picture (sakura-test-kind world :sakura-background))
           (lines (cl-asciiquarium::split-sprite-lines (aref (cl-asciiquarium::creature-frames picture) 0))))
      (expect (search "________" (first lines)) :to-be-truthy)
      (expect (search "*\\______" (third lines)) :to-be-truthy))))

(describe "sakura motion boundaries"
  (it "keeps petal movement continuous when the pattern wraps"
    (let* ((world (sakura-test-world))
           (petals (sakura-test-kind world :petal-curtain))
           (frames (cl-asciiquarium::creature-frames petals))
           (last-row (first (cl-asciiquarium::split-sprite-lines (aref frames 22))))
           (first-row (first (cl-asciiquarium::split-sprite-lines (aref frames 0)))))
      (expect (loop for x below 79 always (char= (char last-row x) (char first-row (1+ x))))
              :to-be-truthy)
      (sakura-test-at world 22)
      (expect (cl-asciiquarium::creature-frame-index petals) :to-be 22)
      (sakura-test-at world 23)
      (expect (cl-asciiquarium::creature-frame-index petals) :to-be 0)))
  (it "hands a summoned duck to the story at the scene boundary"
    (let ((guest-world (sakura-test-world))
          (story-world (sakura-test-world)))
      (sakura-test-at guest-world 549)
      (world-apply-key-events guest-world (decode-input "g"))
      (sakura-test-at guest-world 800)
      (sakura-test-at story-world 800)
      (let ((guest-duck (sakura-test-kind guest-world :duck-family))
            (story-duck (sakura-test-kind story-world :duck-family)))
        (expect (cl-asciiquarium::creature-x guest-duck)
                :to-be (cl-asciiquarium::creature-x story-duck))
        (expect (cl-asciiquarium::creature-ttl guest-duck) :to-be-falsy)))))
(progn
(describe "sakura acceptance regressions"
  (it "keeps the hanging branch in the first four rows at both sizes"
    (dolist (size '((60 18) (200 50)))
      (let* ((world (make-world :scene :sakura :width (first size) :height (second size)))
             (background (sakura-test-kind world :sakura-background))
             (lines (cl-asciiquarium::split-sprite-lines
                     (aref (cl-asciiquarium::creature-frames background) 0)))
             (rows (loop for line in lines for row from 0
                         when (search "\\______" line) collect row)))
        (expect rows :to-equal '(1 2))
        (expect (every (lambda (row) (<= 0 row 3)) rows) :to-be-truthy))))
  (it "expires a summoned guest after 495 ticks and updates the displayed count"
    (let ((world (sakura-test-world)))
      (world-apply-key-events world (decode-input "g"))
      (dotimes (tick 494) (world-advance world))
      (expect (sakura-test-kind world :duck-family) :to-be-truthy)
      (let ((hud (sakura-test-kind world :hud)))
        (expect (search "creatures 5" (aref (cl-asciiquarium::creature-frames hud) 0)) :to-be-truthy))
      (world-advance world)
      (expect (sakura-test-kind world :duck-family) :to-be-falsy)
      (let ((hud (sakura-test-kind world :hud)))
        (expect (cl-asciiquarium::sakura-public-count world) :to-be 4)
        (expect (search "creatures 4" (aref (cl-asciiquarium::creature-frames hud) 0)) :to-be-truthy))))
  (it "shows the duck family in the actual HUD count"
    (let ((world (sakura-test-world)))
      (sakura-test-at world 550)
      (expect (sakura-test-kind world :duck-family) :to-be-truthy)
      (expect (cl-asciiquarium::sakura-public-count world) :to-be 5)
      (expect (search "creatures 5"
                      (aref (cl-asciiquarium::creature-frames (sakura-test-kind world :hud)) 0))
              :to-be-truthy)))
  (it "finishes duck and koi motion by tick 495 on a 200-column screen"
    (dolist (entry '((:duck-family 550) (:koi 1650)))
      (let* ((world (make-world :scene :sakura :width 200 :height 50))
             (kind (first entry))
             (start (second entry)))
        (sakura-test-at world start)
        (let* ((actor (sakura-test-kind world kind))
               (initial (cl-asciiquarium::creature-x actor)))
          (sakura-test-at world (+ start 495))
          (let ((end-x (cl-asciiquarium::creature-x actor))
                (end-y (cl-asciiquarium::creature-y actor)))
            (expect (> end-x initial) :to-be-truthy)
            (sakura-test-at world (+ start 549))
            (expect (cl-asciiquarium::creature-x actor) :to-be end-x)
            (expect (cl-asciiquarium::creature-y actor) :to-be end-y))))))
  (it "lights the sixth lantern no later than tick 495"
    (let* ((world (sakura-test-world))
           (lantern (sakura-test-kind world :lantern)))
      (sakura-test-at world (+ 2200 491))
      (expect (cl-asciiquarium::creature-frame-index lantern) :to-be 5)
      (sakura-test-at world (+ 2200 492))
      (expect (cl-asciiquarium::creature-frame-index lantern) :to-be 6)
      (sakura-test-at world (+ 2200 495))
      (expect (cl-asciiquarium::creature-frame-index lantern) :to-be 6))))
(progn
(describe "sakura rich scene contracts"
  (progn (it "fixes the ambient declarations" (let ((rows '((:ambient-sakura-walker-a :far :lap 1 740 (1 2 3 4 5 6) :person)
                  (:ambient-sakura-walker-b :far :lap 1 860 (1 2 3 4 5 6) :person) (:ambient-sakura-walker-c :far :lap 1 940 (1 2 3 4 5 6) :person)
                  (:ambient-sakura-bridge :middle :arc 1 600 (1 2 3 4 5) :person)
                  (:ambient-sakura-koi-a :near :sine 2 260 (1 2 3 4 5 6) :person)
                  (:ambient-sakura-koi-b :near :sine 2 340 (1 2 3 4 5 6) :person) (:ambient-sakura-koi-c :near :sine 2 380 (1 2 3 4 5 6) :person)
                  (:ambient-sakura-butterfly :near :sine 3 140 (1 2 3) :person)
                  (:ambient-sakura-boat :middle :one-way 1/2 2400 (3 4 5 6) :wall)
                  ))
          (declarations (cdr (assoc :sakura cl-asciiquarium::*scene-ambient*))))
      (unless (= (length rows) (length declarations)) (error "Incorrect declaration count"))
      (dolist (row rows)
        (let ((entry (find (first row) declarations :key #'cl-asciiquarium::ambient-kind)))
          (unless (and entry (equal (rest row)
                   (list (cl-asciiquarium::ambient-layer entry) (cl-asciiquarium::ambient-path entry)
                         (cl-asciiquarium::ambient-speed entry) (cl-asciiquarium::ambient-period entry)
                         (cl-asciiquarium::ambient-scenes entry) (cl-asciiquarium::ambient-role entry))))
            (error "Incorrect declaration ~S" (first row))))))) (it "switches lanterns at night and accelerates branches in wind" (let ((world (sakura-test-world))) (flet ((at (elapsed) (setf (cl-asciiquarium::world-story-start world) (- elapsed)) (cl-asciiquarium::sakura-advance world) (cl-asciiquarium::advance-ambient world))) (at 9) (unless (= 0 (cl-asciiquarium::creature-frame-index (sakura-test-kind world :sakura-background))) (error "Branch advanced too early")) (cl-asciiquarium::world-change-weather world :storm) (at 9) (unless (= 1 (cl-asciiquarium::creature-frame-index (sakura-test-kind world :sakura-background))) (error "Storm did not accelerate branch")) (cl-asciiquarium::world-change-weather world :clear) (at 1134) (unless (= 0 (cl-asciiquarium::creature-frame-index (sakura-test-kind world :sakura-background))) (error "Scene three did not accelerate branch")) (at 2200) (dolist (kind '(:ambient-sakura-walker-a :ambient-sakura-walker-b :ambient-sakura-walker-c)) (unless (= 1 (cl-asciiquarium::creature-frame-index (sakura-test-kind world kind))) (error "Missing nighttime lantern: ~S" kind))) (at 1) (dolist (kind '(:ambient-sakura-walker-a :ambient-sakura-walker-b :ambient-sakura-walker-c)) (unless (= 0 (cl-asciiquarium::creature-frame-index (sakura-test-kind world kind))) (error "Lantern visible by day: ~S" kind)))))))
  (it "keeps rain and storm sparse, muted, masked and behind actors"
    (dolist (weather '(:rain :storm))
      (dolist (calm '(nil t))
        (let* ((world (sakura-test-world :calm-p calm))
               (limit (if (eq weather :rain) 3 6)))
          (cl-asciiquarium::world-change-weather world weather)
          (let* ((sheet (sakura-test-kind world (if (eq weather :rain) :rain-sheet :storm-sheet)))
                 (frames (cl-asciiquarium::creature-frames sheet)))
            (unless (= 1 (cl-asciiquarium::creature-z sheet)) (error "Wrong weather layer"))
            (unless (equal '((#\m :rain)) (getf (cl-asciiquarium::creature-data sheet) :roles))
              (error "Wrong weather color"))
            (loop for art across frames do
              (let ((lines (cl-asciiquarium::split-sprite-lines art)))
                (unless (<= (* 100 (count-if (lambda (c) (and (char/= c #\Space) (char/= c #\Newline))) art))
                            (* limit 80 23))
                  (error "Weather density exceeds limit"))
                (loop for line in lines for y from 0 do
                  (loop for c across line for x from 0
                        when (and (char/= c #\Space) (cl-asciiquarium::sakura-weather-masked-p world y x))
                          do (error "Weather inside protected region"))))))))))
  (it "spawns a kite only when its scene and cooldown permit"
    (let ((world (sakura-test-world)))
      (setf (cl-asciiquarium::world-guest-cooldown world) 1)
      (cl-asciiquarium::maybe-spawn-scene-guest world)
      (unless (sakura-test-kind world :sakura-kite) (error "Missing kite")))
    (let ((world (sakura-test-world)))
      (setf (cl-asciiquarium::world-tick world) 1100
            (cl-asciiquarium::world-guest-cooldown world) 0)
      (cl-asciiquarium::maybe-spawn-scene-guest world)
      (when (sakura-test-kind world :sakura-kite) (error "Kite spawned outside its scenes")))
    (let ((world (sakura-test-world)))
      (setf (cl-asciiquarium::world-guest-cooldown world) 2)
      (cl-asciiquarium::maybe-spawn-scene-guest world)
      (when (sakura-test-kind world :sakura-kite) (error "Kite spawned during cooldown")))))
(progn
(describe "sakura ambient positions"
  (progn (it "fixes each path origin and amplitude" (let ((declarations (cdr (assoc :sakura cl-asciiquarium::*scene-ambient*))))
      (dolist (row '((:ambient-sakura-walker-a 1 10 1 0)
                     (:ambient-sakura-walker-b 2 10 1 103) (:ambient-sakura-walker-c 3 10 1 430)
                     (:ambient-sakura-bridge 0 5 1 0)
                     (:ambient-sakura-koi-a 14 15 1 0)
                     (:ambient-sakura-koi-b 30 15 1 91) (:ambient-sakura-koi-c 4 15 1 57)
                     (:ambient-sakura-butterfly 2 19 1 0)
                     (:ambient-sakura-boat 15 16 1 0)
                     ))
        (let ((entry (find (first row) declarations :key #'cl-asciiquarium::ambient-kind)))
          (unless (and entry
                       (equal (rest row) (list (cl-asciiquarium::ambient-x entry)
                                               (cl-asciiquarium::ambient-y entry)
                                               (cl-asciiquarium::ambient-amplitude entry)
                                               (cl-asciiquarium::ambient-phase entry))))
            (error "Incorrect path origin ~S" (first row))))))) (it "keeps the bridge walker visible above every bridge pixel" (dolist (size '((60 18) (70 20) (80 24) (100 30) (200 50))) (let* ((world (make-world :scene :sakura :width (first size) :height (second size))) (declaration (find :ambient-sakura-bridge (cdr (assoc :sakura cl-asciiquarium::*scene-ambient*)) :key #'cl-asciiquarium::ambient-kind)) (bridge (sakura-test-kind world :sakura-bridge-overlay)) (lines (cl-asciiquarium::split-sprite-lines (cl-asciiquarium::creature-art bridge))) (ys nil)) (dotimes (tick 2750) (multiple-value-bind (x y) (cl-asciiquarium::ambient-position declaration tick (first size) (second size)) (pushnew y ys) (loop for (row from to) in (list (list y (1+ x) (+ x 2)) (list (1+ y) x (+ x 3))) for line = (nth row lines) when line do (loop for column from from below to when (and (< column (length line)) (char/= (char line column) #\Space)) do (error "Bridge hides walker at ~S tick ~D" size tick))))) (unless (> (length ys) 1) (error "Bridge walker has no vertical arc at ~S" size)))))))
(describe "sakura petal curtain bounds"
  (it "keeps the changing curtain smaller than half the screen"
    (dolist (size '((60 18) (80 24) (200 50)))
      (let* ((world (make-world :scene :sakura :width (first size) :height (second size)))
             (curtain (sakura-test-kind world :petal-curtain)))
        (multiple-value-bind (width height) (cl-asciiquarium::sprite-dimensions (cl-asciiquarium::creature-art curtain))
          (unless (and (= width (first size)) (< (* 2 height) (second size)))
            (error "Unexpected curtain bounds ~S at ~S" (list width height) size)))))))
)
)
)

(describe "sakura avenue walkers"
  (it "crosses the screen once per own period: 37, 43 and 47 seconds"
    (let ((declarations (cdr (assoc :sakura cl-asciiquarium::*scene-ambient*))))
      (loop for (kind period) in '((:ambient-sakura-walker-a 740)
                                   (:ambient-sakura-walker-b 860)
                                   (:ambient-sakura-walker-c 940))
            for ambient = (find kind declarations :key #'cl-asciiquarium::ambient-kind)
            do (dolist (width '(80 200))
                 (flet ((column (tick)
                          (cl-asciiquarium::ambient-position ambient tick width 24)))
                   (let ((wraps (loop for tick from 1 to (* 3 period)
                                      count (< (column tick) (column (1- tick))))))
                     (expect wraps :to-be 3)
                     (dotimes (tick period)
                       (expect (column (+ tick period)) :to-be (column tick))))))))))

(defun sakura-painted-p (arts x y)
  "True when any of ARTS, each a list of rows, paints the cell."
  (some (lambda (rows)
          (let ((row (nth y rows)))
            (and row (< -1 x (length row)) (char/= (char row x) #\Space))))
        arts))

(defun check-sakura-bridge-walker (width height)
  (let* ((world (make-world :scene :sakura :width width :height height))
         (walker (find :ambient-sakura-bridge
                       (cdr (assoc :sakura cl-asciiquarium::*scene-ambient*))
                       :key #'cl-asciiquarium::ambient-kind)))
    (flet ((frames (kind)
             (map 'list #'cl-asciiquarium::split-sprite-lines
                  (cl-asciiquarium::creature-frames (sakura-test-kind world kind)))))
      (let ((bridge (frames :sakura-bridge-overlay))
            (branches (mapcar (lambda (rows) (subseq rows 0 4)) (frames :sakura-background)))
            (tree (frames :sakura-tree))
            (lanterns (last (frames :lantern))))
        (dotimes (tick 600)
          (multiple-value-bind (x y) (cl-asciiquarium::ambient-position walker tick width height)
            (unless (and (<= 0 x (- width 3)) (<= 0 y (- height 3)))
              (error "Bridge walker off screen at ~Dx~D tick ~D" width height tick))
            (loop for (column row) in (list (list (1+ x) y) (list x (1+ y))
                                            (list (1+ x) (1+ y)) (list (+ x 2) (1+ y)))
                  when (or (sakura-painted-p bridge column row) (sakura-painted-p branches column row)
                           (sakura-painted-p tree column row) (sakura-painted-p lanterns column row))
                    do (error "Bridge walker overlaps scenery at ~Dx~D (~D,~D) tick ~D"
                              width height column row tick))
            (unless (some (lambda (column)
                            (and (sakura-painted-p bridge column (+ y 2))
                                 (not (sakura-painted-p tree column (+ y 2)))
                                 (not (sakura-painted-p lanterns column (+ y 2)))))
                          (list x (1+ x) (+ x 2)))
              (error "Bridge walker floats at ~Dx~D (~D,~D) tick ~D" width height x y tick))))))))

(describe "sakura bridge walker sweep"
  (it "stands on visible bridge and hides no branch, blossom or lantern at any size"
    (loop for width from 60 to 200 do
      (loop for height from 18 to 50 do
        (check-sakura-bridge-walker width height)))))

(describe "sakura butterfly flight"
  (it "changes wings every fourteen ticks and holds them in calm mode"
    (dolist (calm '(nil t))
      (let ((world (make-world :scene :sakura :width 80 :height 24 :calm-p calm))
            (frames '()))
        (dolist (tick '(1 13 14 27 28))
          (setf (cl-asciiquarium::world-story-start world) (- tick))
          (cl-asciiquarium::advance-ambient world)
          (push (cl-asciiquarium::creature-frame-index
                 (sakura-test-kind world :ambient-sakura-butterfly))
                frames))
        (expect (nreverse frames) :to-equal (if calm '(0 0 0 0 0) '(0 0 1 1 0)))))))
