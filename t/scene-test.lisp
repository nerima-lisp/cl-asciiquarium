(in-package #:cl-asciiquarium/test)

(progn
  (progn (describe "story clock" (it "starts at the first scene"
    (expect (cl-asciiquarium::story-scene-number 0) :to-be 1))
  (it "advances each 550 ticks and wraps after 3300"
    (expect (loop for tick in (quote (549 550 1099 1100 1650 2200 2750 3299 3300))
                  collect (cl-asciiquarium::story-scene-number tick))
            :to-equal (quote (1 2 2 3 4 5 6 6 1))))
  (it "assigns two scenes to each time of day"
    (expect (loop for tick from 0 below 3300 by 550
                  collect (cl-asciiquarium::story-scene-theme tick))
            :to-equal (quote (:coral :coral :abyss :abyss :moonlight :moonlight))))
  (it "advances to the next time-of-day boundary"
    (expect (loop for tick in (quote (0 1099 1100 2199 2200 3299))
                  collect (cl-asciiquarium::story-next-daypart-tick tick))
            :to-equal (quote (1100 1100 2200 2200 3300 3300))))
  (it "starts with the requested theme when the day cycle is disabled"
    (expect (mapcar (lambda (theme) (cl-asciiquarium::scene-initial-theme theme nil))
                    (quote (:abyss :coral)))
            :to-equal (quote (:abyss :coral))))
  (it "starts in the daytime when the day cycle is enabled"
    (expect (cl-asciiquarium::scene-initial-theme :moonlight t) :to-be :coral)))
(describe "scene input and display contracts"
  (it "does not render an empty sakura status group at any requested width"
    (dolist (width '(60 80 200))
      (let* ((world (make-world :scene :sakura :width width :height 24))
             (screen (make-screen width 24)))
        (world-apply-key-events world (decode-input "p"))
        (draw-world screen world)
        (let* ((frame (cl-asciiquarium::screen-text screen))
               (last-line (subseq frame (1+ (position #\Newline frame :from-end t)))))
          (expect (search " ·  · " last-line) :to-be-falsy)
          (expect (search "creatures" last-line) :to-be-truthy)
          (expect (search "playing" last-line) :to-be-truthy)))))
  (it "renders the expected help keys and labels for each scene"
    (dolist (scene '(:aquarium :christmas :winter :sakura))
      (let* ((world (make-world :scene scene :width 100 :height 40))
             (entries (if (eq scene :aquarium)
                          '(("q" . "quit") ("r" . "redraw") ("space" . "pause")
                            ("+ / -" . "fish count") ("s" . "spawn shark") ("g" . "spawn guest")
                            ("c" . "spawn school") ("a" . "ship and anchor") ("m" . "submarine")
                            ("d" . "diver") ("f" . "spawn fisher") ("e" . "sprinkle food")
                            ("t" . "cycle theme") ("w" . "next weather") ("n" . "next time of day")
                            ("u" . "status bar") ("h" . "this help") ("z" . "fish dex")
                            ("p" . "save snapshot") ("v" . "next scene"))
                          '(("q" . "quit") ("r" . "redraw") ("space" . "pause") ("g" . "guest")
                            ("t" . "next time") ("n" . "next time") ("w" . "next weather")
                            ("u" . "status bar") ("h" . "this help") ("p" . "save snapshot")
                            ("v" . "next scene")))))
        (multiple-value-bind (art mask roles) (cl-asciiquarium::help-sprite world)
          (declare (ignore roles))
          (dolist (entry entries)
            (expect (search (format nil "~5A   ~A" (car entry) (cdr entry)) art) :to-be-truthy))
          (expect (count #\k mask)
                  :to-be (loop for (key . nil) in entries
                               sum (count-if-not (lambda (c) (char= c #\Space)) key)))))))
  (it "leaves land scenes unchanged for unsupported keys and the placeholder guest"
    (dolist (scene '(:christmas :winter :sakura))
      (loop for key across "sezcamdf+=-_x bijkl oyg" unless (or (char= key #\Space) (and (member scene '(:winter :sakura :christmas)) (char= key #\g)))
            do (let* ((world (make-world :scene scene :fish-count 0))
                      (before (write-to-string world)))
                 (world-apply-key-events world (decode-input (string key)))
                 (expect (write-to-string world) :to-equal before)))))
  (it "preserves switches, tick, weather position and deadline across scene changes"
    (dolist (flag '(nil t))
      (dolist (scene '(:aquarium :christmas :winter :sakura))
        (dotimes (index 3)
          (let* ((world (make-world :scene scene :fish-count 0 :calm-p flag
                                    :daycycle-p flag :hud-visible-p flag))
                 (order (cl-asciiquarium::scene-definition-weather
                         (cl-asciiquarium::scene-definition-for scene))))
            (setf (cl-asciiquarium::world-tick world) 123
                  (cl-asciiquarium::world-paused-p world) flag
                  (cl-asciiquarium::world-weather world) (nth index order)
                  (cl-asciiquarium::world-weather-at world) 987)
            (world-apply-key-events world (decode-input "v"))
            (expect (list (cl-asciiquarium::world-tick world)
                          (cl-asciiquarium::world-calm-p world)
                          (cl-asciiquarium::world-daycycle-p world)
                          (cl-asciiquarium::world-hud-visible-p world)
                          (cl-asciiquarium::world-paused-p world)
                          (cl-asciiquarium::world-weather-at world))
                    :to-equal (list 123 flag flag flag flag 987))
            (expect (cl-asciiquarium::world-weather world)
                    :to-be (nth index (cl-asciiquarium::scene-definition-weather
                                      (cl-asciiquarium::scene-definition-for
                                       (cl-asciiquarium::world-scene world)))))
            (expect (not (null (find :hud (cl-asciiquarium::world-%creatures world)
                                     :key #'cl-asciiquarium::creature-kind)))
                    :to-be flag))))))))
  (progn
  (defun scene-world-from-cli (arguments)
    (let* ((run-symbol 'cl-asciiquarium:run)
           (original (symbol-function run-symbol))
           (world nil))
      (unwind-protect
           (progn
             (setf (symbol-function run-symbol)
                   (lambda (&rest args)
                     (setf world (make-world :scene (getf args :scene)
                                             :theme (getf args :theme)
                                             :daycycle-p (getf args :daycycle-p)))))
             (cl-asciiquarium::run-handler (parse-argv *app* arguments))
             world)
        (setf (symbol-function run-symbol) original))))
  (describe "scene CLI"
  (it "accepts each declared scene"
    (dolist (name '("aquarium" "christmas" "winter" "sakura"))
      (expect (option-value (parse-argv *app* (list "asciiquarium" "--scene" name)) :scene)
              :to-equal name)))
  (it "rejects an unknown scene"
    (signals cli-invalid-option-value
      (parse-argv *app* '("asciiquarium" "--scene" "summer"))))
  (it "lists scene choices in command line help"
    (let ((output (with-output-to-string (stream)
                    (run-app *app* :argv '("asciiquarium" "--help") :stdout stream))))
      (dolist (text '("--scene" "aquarium" "christmas" "winter" "sakura"))
        (expect (search text output) :to-be-truthy))))
  (it "starts --scene winter --no-daycycle at dusk in scene one"
      (let ((world (scene-world-from-cli '("asciiquarium" "--scene" "winter" "--no-daycycle"))))
        (expect (list (world-theme world) (cl-asciiquarium::world-story-number world))
                :to-equal '(:abyss 1))))
    (it "starts --scene winter --no-daycycle --theme coral in daylight in scene one"
      (let ((world (scene-world-from-cli '("asciiquarium" "--scene" "winter" "--no-daycycle" "--theme" "coral"))))
        (expect (list (world-theme world) (cl-asciiquarium::world-story-number world))
                :to-equal '(:coral 1)))))
  (describe "scene worlds"
  (it "uses the storyboard background colors for all three scenes and dayparts"
    (dolist (case '((:christmas ((20 40 56) (33 27 50) (12 18 38)))
                    (:winter ((20 40 56) (33 27 50) (12 18 38)))
                    (:sakura ((19 32 42) (26 22 38) (10 12 22)))))
      (let ((scene (first case)))
        (expect (mapcar (lambda (theme) (cl-asciiquarium::scene-palette-color scene theme :bg))
                        '(:coral :abyss :moonlight))
                :to-equal (second case)))))
  (it "matches the base aquarium after 3000 seeded ticks"
    (with-seeded-random-state (42)
      (let ((world (make-world :width 80 :height 24))
            (screen (make-screen 80 24)))
        (dotimes (i 3000) (world-advance world))
        (draw-world screen world)
        (expect (cl-asciiquarium::screen-text screen) :to-equal "     '          '          '          '          '          '          ' | /
          '     \\_v_/'          '          '          '          '     - O -'
    '          '.(    ).  '          '          ' \\_v_/    '          '/ | \\
'          '          '          '          '          '          '          '
     '|         '          '          '          '          '          '
~~~~≈/|\\~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~~~≈~~~
-   / | \\ -∘      -    -∘    -   -   ∘   .    -   ∘ -   -      ∘-    -     -∘  -
·. /__|__\\.   .    .  ~.   .    .  ~.   .    .  ~.   . _  .  ~.   .    ._ ~.   .
  -o-o-o-o-                        ·               <(o)=< O  O      <(o)=<
                                      _                ` O              `
 .  ~.   .    .  ~.   .    .  ~.  <(o)=<.  ~.   .    .  ~. o .    .  ~.   .    .
                                      `                o
                        ·                                 o  o    · o
.   .    .  ~.   .    .  ~.   .    .  ~.   .    .  ~.   ..   .  ~.   .    .  ~.
                                                   .       .
  ·  /\\      /\\ \\               \\     .--.   ·  \\      .        \\
   _||_~/--\\._||_.  ~.  ,.,   . |~.  (o  o).  ~.|  .    . .~..  | /\\ .  ~.   .
  |    |    |   /|     \\|/|     /   (\\/)-.(\\/)  /  _     .^.    /<*)_>------.
  |  o | [] |  o||      \\|/  ·  |   .\\(o..o)/()<(o)=<.  /   \\   <(o)=<__$$__|
  |____|____|____|       |      \\  (__/\\__/\\)   \\ /`\\  /_____\\  \\   `|______|
.  ,   .     '  .   ,    .  .  ,   .     '  .   ,    .  .  ,   .     '  .   ,
   .   ,    .   :   '      :   .   ,    .   :   '      :   .   ,    .   :   '
  .   :    ,   .   .  .   '   .   :    ,   .   .  .   '   .   :    ,   .   .  .
 ◆ CORAL   fish 18 · dex 16/16 · ● swimming    The shark is full and swims away"))))
  (it "renders each new scene deterministically after 1000 seeded ticks"
    (flet ((frame-at-1000 (scene)
             (with-seeded-random-state (7)
               (let ((world (make-world :scene scene :width 80 :height 24))
                     (screen (make-screen 80 24)))
                 (dotimes (i 1000) (world-advance world))
                 (draw-world screen world)
                 (cl-asciiquarium::screen-text screen)))))
      (dolist (scene '(:christmas :winter :sakura))
        (expect (frame-at-1000 scene) :to-equal (frame-at-1000 scene)))))
  (it "preserves weather positions across all twelve scene states"
    (dolist (definition cl-asciiquarium::+scene-definitions+)
      (dotimes (index 3)
        (let* ((name (cl-asciiquarium::scene-definition-name definition))
               (world (make-world :scene name :fish-count 0))
               (old-order (cl-asciiquarium::scene-definition-weather definition)))
          (setf (cl-asciiquarium::world-weather world) (nth index old-order))
          (cl-asciiquarium::world-switch-scene world)
          (let ((next-order (cl-asciiquarium::scene-definition-weather
                             (cl-asciiquarium::scene-definition-for
                              (cl-asciiquarium::world-scene world)))))
            (expect (cl-asciiquarium::world-weather world) :to-be (nth index next-order))
            (cl-asciiquarium::world-advance-weather world)
            (expect (cl-asciiquarium::world-weather world) :to-be (nth (mod (1+ index) 3) next-order)))))))
  (it "defines three role-complete palettes within each land scene's color limit"
    (dolist (name '(:christmas :winter :sakura))
      (let ((palettes (cl-asciiquarium::scene-definition-palettes
                       (cl-asciiquarium::scene-definition-for name))))
        (expect (mapcar #'car palettes) :to-equal '(:coral :abyss :moonlight))
        (dolist (palette palettes)
          (let ((entries (cdr palette)))
            (dolist (role '(:bg :fg :muted))
              (expect (getf entries role) :to-be-truthy))
            (expect (<= (length (remove-duplicates
                                 (loop for (role color) on entries by #'cddr collect color)
                                 :test #'equal))
                        (if (eq name :sakura) 10 18))
                    :to-be-truthy))))))
  (it "changes automatic time at the correct story boundaries"
    (let ((world (make-world :scene :winter)))
      (setf (cl-asciiquarium::world-weather-at world) 10000)
      (expect (world-theme world) :to-be :coral)
      (dotimes (i 1100) (world-advance world))
      (expect (list (world-theme world) (cl-asciiquarium::world-story-number world))
              :to-equal '(:abyss 3))
      (dotimes (i 1100) (world-advance world))
      (expect (list (world-theme world) (cl-asciiquarium::world-story-number world))
              :to-equal '(:moonlight 5))
      (dotimes (i 1100) (world-advance world))
      (expect (list (world-theme world) (cl-asciiquarium::world-story-number world))
              :to-equal '(:coral 1))))
  (it "lists the scenes in switch order"
      (expect (mapcar #'cl-asciiquarium::scene-definition-name cl-asciiquarium::+scene-definitions+)
              :to-equal '(:aquarium :christmas :winter :sakura)))
    (it "rejects unknown keyword scenes"
      (expect (lambda () (run :scene :summer)) :to-throw 'asciiquarium-invalid-argument))
    (it "rejects string scene names at the Lisp boundary"
      (expect (lambda () (run :scene "winter")) :to-throw 'asciiquarium-invalid-argument))
    (it "starts a winter world at scene one with the default fixed dusk"
      (let ((w (make-world :scene :winter :daycycle-p nil)))
        (expect (list (world-theme w) (cl-asciiquarium::world-story-number w)) :to-equal '(:abyss 1))))
    (it "starts a winter world at scene one with fixed coral daylight"
      (let ((w (make-world :scene :winter :daycycle-p nil :theme :coral)))
        (expect (list (world-theme w) (cl-asciiquarium::world-story-number w)) :to-equal '(:coral 1))))
    (it "starts an automatic scene in daylight even with a night theme"
      (expect (world-theme (make-world :scene :sakura :theme :moonlight)) :to-be :coral))
    (it "cycles four scenes and returns to aquarium"
      (let ((w (make-world :fish-count 0)))
        (expect (loop repeat 4 do (world-apply-key-events w (decode-input "v"))
                      collect (cl-asciiquarium::world-scene w))
                :to-equal '(:christmas :winter :sakura :aquarium))))
    (it "keeps the weather cycle position when changing scenes"
      (let ((w (make-world :fish-count 0)))
        (cl-asciiquarium::world-advance-weather w)
        (cl-asciiquarium::world-advance-weather w)
        (world-apply-key-events w (decode-input "v"))
        (expect (cl-asciiquarium::world-weather w) :to-be :blizzard)))
    (it "keeps the weather deadline across a switch"
      (let ((w (make-world :fish-count 0)))
        (let ((due (cl-asciiquarium::world-weather-at w)))
          (world-apply-key-events w (decode-input "v"))
          (expect (cl-asciiquarium::world-weather-at w) :to-be due))))
    (it "removes aquarium fish during the switch"
      (let ((w (make-world :fish-count 3)))
        (world-apply-key-events w (decode-input "v"))
        (expect (find :fish (cl-asciiquarium::world-%creatures w) :key #'cl-asciiquarium::creature-kind)
                :to-be-falsy)))
    (it "does not create gulls when the new scene advances time"
      (let ((w (make-world :scene :winter)))
        (world-apply-key-events w (decode-input "nnn"))
        (expect (find :gull (cl-asciiquarium::world-%creatures w) :key #'cl-asciiquarium::creature-kind)
                :to-be-falsy)))
    (it "moves n to scene three"
      (let ((w (make-world :scene :winter)))
        (world-apply-key-events w (decode-input "n"))
        (expect (cl-asciiquarium::world-story-number w) :to-be 3)))
    (it "advances the story while the time of day is fixed"
      (let ((w (make-world :scene :winter :daycycle-p nil)))
        (world-apply-key-events w (decode-input "n"))
        (expect (list (world-theme w) (cl-asciiquarium::world-story-number w))
                :to-equal '(:abyss 3))))
    (it "uses the scene name in snapshot filenames"
      (expect (search "winter-" (cl-asciiquarium::snapshot-file-name 0 0 0 1 1 2026 0 :winter))
              :to-be 0))
    (it "reports the story and scene in the status bar"
      (let ((w (make-world :scene :winter)))
        (multiple-value-bind (art mask roles) (cl-asciiquarium::hud-sprite w)
          (declare (ignore mask roles))
          (expect (and (search "WINTER" art) (search "story 1/6" art)) :to-be-truthy)))))))
