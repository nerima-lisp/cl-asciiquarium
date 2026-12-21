(in-package #:cl-asciiquarium/test)

(defun winter-kind-count (world kind)
  (count kind (cl-asciiquarium::world-%creatures world)
         :key #'cl-asciiquarium::creature-kind))

(defun advance-winter-ticks (world count)
  (dotimes (i count) (world-advance world))
  world)

(describe "winter scenes"
  (it "loads the storyboard fixture"
    (let ((path (asdf:system-relative-pathname "cl-asciiquarium" "t/data/scenes/winter/story-80x24.txt")))
      (expect (probe-file path) :to-be-truthy)
      (expect (> (length (uiop:read-file-string path)) 20000) :to-be-truthy)))
  (it "places the landscape anchors from the storyboard"
    (let* ((path (asdf:system-relative-pathname "cl-asciiquarium" "t/data/scenes/winter/story-80x24.txt"))
           (reference (uiop:split-string (uiop:read-file-string path) :separator '(#\Newline)))
           (rendered (uiop:split-string (cl-asciiquarium::winter-grid (make-world :scene :winter))
                                        :separator '(#\Newline))))
      (dolist (position '((0 52) (1 24) (3 22) (6 24) (8 21) (9 56) (10 55) (10 60)))
        (destructuring-bind (row column) position
          (expect (char (nth row rendered) column)
                  :to-be (char (nth row reference) column))))))
  (it "starts with one snowman"
    (expect (winter-kind-count (make-world :scene :winter) :snowman) :to-be 1))
  (it "keeps one snowman for two story cycles"
    (let ((world (make-world :scene :winter)))
      (dotimes (scene 12)
        (declare (ignore scene))
        (expect (winter-kind-count world :snowman) :to-be 1)
        (advance-winter-ticks world 550))))
  (it "contains a cabin and a lake"
    (let ((world (make-world :scene :winter)))
      (expect (winter-kind-count world :cabin) :to-be 1)
      (expect (winter-kind-count world :frozen-lake) :to-be 1)))
  (it "keeps open water between twenty and sixty percent"
    (dolist (width '(60 80 200))
      (let* ((art (cl-asciiquarium::winter-lake-art width))
             (water (count #\~ art)))
        (expect (<= (* 20 width) (* 100 water) (* 60 width)) :to-be-truthy))))
  (it "freezes the fishing area in scene six while retaining open water"
    (let* ((world (make-world :scene :winter))
           (day (uiop:split-string (cl-asciiquarium::winter-grid world) :separator '(#\Newline)))
           (night (uiop:split-string (cl-asciiquarium::winter-grid world t) :separator '(#\Newline)))
           (lake (cl-asciiquarium::winter-lake-art 80 t)))
      (expect (char (nth 10 day) 55) :to-be #\≈)
      (expect (char (nth 10 night) 55) :to-be #\-)
      (expect (count #\~ lake) :to-be 20)))
  (it "moves the fisher towards the lake by tick 495"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (advance-winter-ticks world 495)
      (let ((fisher (find :fisher (cl-asciiquarium::world-%creatures world)
                          :key #'cl-asciiquarium::creature-kind)))
        (expect (cl-asciiquarium::creature-x fisher) :to-be 48))))
  (it "takes the fisher indoors by the end of scene five"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (advance-winter-ticks world 2694)
      (let ((fisher (find :fisher (cl-asciiquarium::world-%creatures world)
                          :key #'cl-asciiquarium::creature-kind)))
        (progn (expect (list (cl-asciiquarium::creature-x fisher) (cl-asciiquarium::creature-y fisher)) :to-equal (quote (6 7))) (world-advance world) (expect (< (cl-asciiquarium::creature-x fisher) -8) :to-be-truthy))
        (advance-winter-ticks world 330)
        (expect (< (cl-asciiquarium::creature-x fisher) -8) :to-be-truthy))))
  (it "shows the hare during scene two"
    (let ((world (make-world :scene :winter)))
      (advance-winter-ticks world 825)
      (let ((hare (find :hare (cl-asciiquarium::world-%creatures world)
                        :key #'cl-asciiquarium::creature-kind)))
        (expect (<= 0 (cl-asciiquarium::creature-x hare) 79) :to-be-truthy))))
  (it "shows the fox during scene four"
    (let ((world (make-world :scene :winter)))
      (advance-winter-ticks world 1925)
      (let ((fox (find :fox (cl-asciiquarium::world-%creatures world)
                       :key #'cl-asciiquarium::creature-kind)))
        (expect (<= 0 (cl-asciiquarium::creature-x fox) 79) :to-be-truthy))))
  (it "shows the catch during the third scene" (let ((world (make-world :scene :winter))) (setf (cl-asciiquarium::world-weather-at world) 10000) (advance-winter-ticks world 1200) (let ((fisher (find :fisher (cl-asciiquarium::world-%creatures world) :key (function cl-asciiquarium::creature-kind)))) (expect (search "<>" (creature-art fisher)) :to-be-falsy) (advance-winter-ticks world 175) (expect (search "<>" (creature-art fisher)) :to-be-truthy))))
  (it "leaves tracks and picks up a fish in the fourth scene" (let ((world (make-world :scene :winter))) (setf (cl-asciiquarium::world-weather-at world) 10000) (advance-winter-ticks world 1750) (let* ((fox (find :fox (cl-asciiquarium::world-%creatures world) :key (function cl-asciiquarium::creature-kind))) (tracks (find :winter-tracks (cl-asciiquarium::world-%creatures world) :key (function cl-asciiquarium::creature-kind))) (earlier (creature-art tracks))) (expect (search "< >" (creature-art fox)) :to-be-falsy) (advance-winter-ticks world 175) (expect (search "< >" (creature-art fox)) :to-be-truthy) (expect (> (count #\. (creature-art tracks)) (count #\. earlier)) :to-be-truthy) (dotimes (x (length earlier)) (when (char= (char earlier x) #\.) (expect (char= (char (creature-art tracks) x) #\.) :to-be-truthy))))))
  (it "animates the chimney smoke in the fifth scene"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (advance-winter-ticks world 2201)
      (let* ((cabin (find :cabin (cl-asciiquarium::world-%creatures world) :key #'cl-asciiquarium::creature-kind))
             (before (creature-art cabin)))
        (advance-winter-ticks world 50)
        (expect (equal before (creature-art cabin)) :to-be-falsy))))
  (it "spawns a guest on request"
    (let ((world (make-world :scene :winter)))
      (world-apply-key-events world (decode-input "g"))
      (expect (winter-kind-count world :winter-guest) :to-be 1)))
  (it "does not duplicate a guest on repeated requests"
    (let ((world (make-world :scene :winter)))
      (world-apply-key-events world (decode-input (make-string 20 :initial-element #\g)))
      (expect (winter-kind-count world :winter-guest) :to-be 1)))
  (it "makes blizzard denser than snow" (dolist (size (quote ((60 18) (80 24) (200 50)))) (destructuring-bind (width height) size (dotimes (frame 4) (let ((snow 0) (blizzard 0)) (dotimes (y (1- height)) (dotimes (x width) (when (cl-asciiquarium::snow-sheet-cell :snow frame y x) (incf snow)) (when (cl-asciiquarium::snow-sheet-cell :blizzard frame y x) (incf blizzard)))) (expect (>= blizzard (* 2 snow)) :to-be-truthy))))))
  (it "moves blizzard flakes horizontally"
    (expect (cl-asciiquarium::snow-sheet-cell :blizzard 0 0 0) :to-be #\*)
    (expect (cl-asciiquarium::snow-sheet-cell :blizzard 1 0 1) :to-be #\*))
  (it "does not strike lightning during a sustained blizzard"
    (let ((world (make-world :scene :winter :calm-p nil)))
      (cl-asciiquarium::world-change-weather world :blizzard)
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (dotimes (tick 2000)
        (world-advance world)
        (expect (winter-kind-count world :flash) :to-be 0))))
  (it "does not consume random numbers for story movement"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (with-seeded-random-state (31415)
        (let ((before (make-random-state *random-state*)))
          (advance-winter-ticks world 3300)
          (expect (random 1000000) :to-be (random 1000000 before))))))
  (it "uses no allocation on ordinary blizzard weather ticks"
    (let ((world (make-world :scene :winter)))
      (cl-asciiquarium::world-change-weather world :blizzard)
      (setf (cl-asciiquarium::world-weather-at world) 1000000
            (cl-asciiquarium::world-tick world) 1)
      (dotimes (i 100) (cl-asciiquarium::advance-sky-events world))
      (let ((before (sb-ext:get-bytes-consed)))
        (dotimes (i 10000) (cl-asciiquarium::advance-sky-events world))
        (expect (- (sb-ext:get-bytes-consed) before) :to-be 0))))
  (it "accumulates snow to the capped third level"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-weather world) :snow
            (cl-asciiquarium::world-weather-at world) 10000)
      (advance-winter-ticks world 1450)
      (expect (cl-asciiquarium::world-snow-level world) :to-be 3)))
  (it "resets the accumulation interval on each weather change"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (cl-asciiquarium::world-change-weather world :snow)
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (advance-winter-ticks world 149)
      (cl-asciiquarium::world-change-weather world :clear)
      (cl-asciiquarium::world-change-weather world :snow)
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (advance-winter-ticks world 149)
      (expect (cl-asciiquarium::world-snow-level world) :to-be 0)
      (world-advance world)
      (expect (cl-asciiquarium::world-snow-level world) :to-be 1)))
  (it "adds more snow marks at every depth"
    (let ((frames (cl-asciiquarium::snow-cover-frames (make-world :scene :winter))))
      (expect (loop for frame in frames collect (count #\* frame))
              :to-equal (sort (loop for frame in frames collect (count #\* frame)) #'<))
      (expect (loop for (a b) on frames while b
                    always (< (count #\* a) (count #\* b))) :to-be-truthy)))
  (it "preserves snow depth when switching from christmas to winter"
    (let ((world (make-world :scene :christmas)))
      (setf (cl-asciiquarium::world-snow-level world) 2)
      (cl-asciiquarium::world-switch-scene world)
      (expect (cl-asciiquarium::world-snow-level world) :to-be 2)))
  (it "melts snow after clear intervals"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-snow-level world) 3
            (cl-asciiquarium::world-weather-at world) 10000)
      (advance-winter-ticks world 600)
      (expect (cl-asciiquarium::world-snow-level world) :to-be 0))))
