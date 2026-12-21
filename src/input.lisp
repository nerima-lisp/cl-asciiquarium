;;;; src/input.lisp -- turning decoded cl-tty-kit KEY-EVENTs into WORLD state
;;;; changes: `q' to quit, `r' to redraw/reshuffle, space to pause/resume,
;;;; `+'/`-' to adjust the live fish count, `s'/`g'/`c'/`a'/`m'/`d'/`f' to force
;;;; an immediate shark/guest/school/ship/submarine/diver/fisher spawn, `e' (or a
;;;; left click, see WORLD-APPLY-KEY-EVENTS) to sprinkle food, `t' to
;;;; cycle the visual theme, `w'/`n' to move on to the next weather/time of day,
;;;; `u' to toggle the HUD, `h'/`z' to toggle the help panel and the fish dex
;;;; panel, and `p' to ask for a snapshot of the screen.
(in-package #:cl-asciiquarium)

(defparameter +quit-characters+ (list #\q #\Q)
  "Characters that set WORLD-QUITP on a decoded :CHARACTER event, by
application convention (q/Q). Ctrl-C is matched separately, on the decoded
event's type rather than a character: raw mode clears ISIG (see
cl-tty-kit's raw-mode-sbcl.lisp), so cl-tty-kit's decoder reports Ctrl-C as
a :SPECIAL event with code :CONTROL-C -- see +CONTROL-LETTER-EVENTS+ in
cl-tty-kit's key-tables.lisp -- rather than as a :CHARACTER event or a raw
byte this file would have to inspect itself.")

(defun quit-key-event-p (event)
  "True when decoded cl-tty-kit KEY-EVENT should set WORLD-QUITP: a
:CHARACTER event whose code is a member of +QUIT-CHARACTERS+, or the
:SPECIAL :CONTROL-C event Ctrl-C decodes to."
  (or (and (eq (key-event-type event) :character)
           (member (key-event-code event) +quit-characters+ :test #'char=))
      (and (eq (key-event-type event) :special)
           (eq (key-event-code event) :control-c))))

(defparameter +overlay-kinds+ '(:help-overlay :zukan-overlay)
  "The panels drawn over the water, of which at most one is open.")

(defun world-toggle-overlay (world kind maker)
  "Close WORLD's panel of KIND if it is open, otherwise open it with MAKER, a
function of WORLD returning the panel CREATURE, returning WORLD. Either way
every other panel in +OVERLAY-KINDS+ closes, since they share one place on
the screen. A panel is UI state, not population, so it leaves the list at
once rather than through REMOVEP: a key pressed while paused shows at once."
  (let ((open-p (find kind (world-%creatures world) :key #'creature-kind)))
    (%set-world-creatures
     world
     (remove-if (lambda (creature) (member (creature-kind creature) +overlay-kinds+))
                (world-%creatures world)))
    (unless open-p
      (%add-world-creature world (funcall maker world))))
  world)

(defun world-toggle-help-overlay (world)
  "Toggle the help panel (MAKE-HELP-OVERLAY, art-decor.lisp) through
WORLD-TOGGLE-OVERLAY, returning WORLD. Bound to the `h' key."
  (world-toggle-overlay world :help-overlay #'make-help-overlay))

(defun world-toggle-zukan (world)
  "Toggle the dex panel (MAKE-ZUKAN-OVERLAY, art-zukan.lisp) through
WORLD-TOGGLE-OVERLAY, returning WORLD. Bound to the `z' key."
  (world-toggle-overlay world :zukan-overlay #'make-zukan-overlay))

(defun character-key-event-p (event code)
  "True when decoded cl-tty-kit KEY-EVENT is a :CHARACTER event whose code is
CODE, case-sensitively -- the shape every single-letter binding below shares,
factored out so each binding states only which character it cares about."
  (and (eq (key-event-type event) :character) (char= (key-event-code event) code)))

(defun world-toggle-pause (world)
  "Toggle WORLD-PAUSED-P, returning WORLD. Bound to the space key."
  (setf (world-paused-p world) (not (world-paused-p world)))
  (world-refresh-hud world)
  world)

(defun world-spawn-random-guest (world)
  "Force-spawn a random special guest in WORLD immediately, returning WORLD.
Bound to the `g' key; see RANDOM-GUEST-KIND and SPAWN-GUEST-NOW, spawn.lisp."
  (spawn-guest-now world (random-guest-kind))
  world)

(defparameter +school-no-room-message+ "The tank is too full for a school")

(defun world-spawn-school (world)
  "Spawn a school of fish in WORLD immediately when it fits under
WORLD-MAX-FISH (SPAWN-SCHOOL-IF-ROOM, spawn.lisp), or say why not in the status
bar, returning WORLD. Bound to the `c' key."
  (unless (spawn-school-if-room world)
    (world-notify world +school-no-room-message+))
  world)

(defun world-spawn-ship (world)
  "Spawn a ship that stops and lowers its anchor (MAKE-SHIP, art-guests.lisp)
immediately, returning WORLD. Bound to the `a' key; like every key spawn it
ignores the +MAX-BIG-EVENTS+ cap."
  (spawn-guest-now world :ship)
  world)

(defun world-spawn-submarine (world)
  "Spawn a submarine (SPAWN-SUBMARINE-NOW, art-submarine.lisp) immediately,
returning WORLD. Bound to the `m' key."
  (spawn-submarine-now world)
  world)

(defparameter +diver-no-chest-message+ "No treasure chest for a diver")

(defparameter +diver-busy-message+ "A diver is already out")

(defun world-spawn-diver (world)
  "Send a diver for the treasure chest (SPAWN-DIVER-NOW, art-treasure.lisp)
immediately, returning WORLD. When none can go, the status bar says why: the
screen is too small to hold a chest, or a diver is already out for it. Bound
to the `d' key."
  (unless (spawn-diver-now world)
    (world-notify world (if (find-creature-of-kind world :dinghy)
                            +diver-busy-message+
                            +diver-no-chest-message+)))
  world)

(defun world-spawn-fisher (world)
  "Spawn a fisher in WORLD immediately, returning WORLD. Bound to the `f' key."
  (spawn-fisher-now world)
  world)

(defun world-request-snapshot (world)
  "Ask for a snapshot of the screen, returning WORLD. Bound to the `p' key.
The world does no file I/O: MAKE-FRAME-DRAWER in app.lisp, which holds the
renderer, saves the file right after the next frame is drawn."
  (setf (world-snapshot-requested-p world) t)
  world)

(defparameter +key-bindings+
  (list (cons (list #\r #\R) #'world-redraw)
        (cons (list #\Space) #'world-toggle-pause)
        (cons (list #\+ #\=) #'world-increase-fish-count)
        (cons (list #\- #\_) #'world-decrease-fish-count)
        (cons (list #\g #\G) #'world-spawn-random-guest)
        (cons (list #\c #\C) #'world-spawn-school)
        (cons (list #\a #\A) #'world-spawn-ship)
        (cons (list #\m #\M) #'world-spawn-submarine)
        (cons (list #\d #\D) #'world-spawn-diver)
        (cons (list #\f #\F) #'world-spawn-fisher)
        (cons (list #\e #\E) #'world-scatter-food)
        (cons (list #\t #\T) #'world-cycle-theme)
        (cons (list #\w #\W) #'world-advance-weather)
        (cons (list #\n #\N) #'world-advance-daypart)
        (cons (list #\u #\U) #'world-toggle-hud)
        (cons (list #\h #\H) #'world-toggle-help-overlay)
        (cons (list #\z #\Z) #'world-toggle-zukan)
        (cons (list #\p #\P) #'world-request-snapshot))
  "Every ordinary key binding as data: each entry maps the CHARACTERs that
trigger it to the one-argument (WORLD) action WORLD-APPLY-KEY-EVENT below
runs for it. Quit (q/Q/Ctrl-C) and shark-spawn (s/S, gated on
WORLD-SHARK-ENABLED-P) are handled directly in WORLD-APPLY-KEY-EVENT instead
of here, since neither is a plain \"these characters run this action\"
mapping: quit also matches a non-character :SPECIAL Ctrl-C event, and shark
spawn depends on WORLD state beyond which key was pressed.")

(defun character-event-action (event)
  "Return the action +KEY-BINDINGS+ maps decoded cl-tty-kit KEY-EVENT EVENT's
character to, or NIL when EVENT is not a :CHARACTER event bound to any entry."
  (and (eq (key-event-type event) :character)
       (cdr (assoc (key-event-code event) +key-bindings+
                    :test (lambda (code characters) (member code characters :test #'char=))))))

(defun world-apply-key-event (world event)
  (cond
    ((quit-key-event-p event) (setf (world-quitp world) t))
    ((or (character-key-event-p event #\v) (character-key-event-p event #\V))
     (world-switch-scene world))
    ((and (not (eq (world-scene world) :aquarium))
          (or (character-key-event-p event #\g) (character-key-event-p event #\G)))
     (funcall (scene-definition-guest (scene-definition-for (world-scene world))) world))
    ((and (eq (world-scene world) :aquarium)
          (or (character-key-event-p event #\s) (character-key-event-p event #\S))
          (world-shark-enabled-p world))
     (spawn-shark-now world))
    ((or (eq (world-scene world) :aquarium)
         (and (eq (key-event-type event) :character)
              (find (char-downcase (key-event-code event)) " rtnwuhp")))
     (let ((action (character-event-action event)))
       (when action (funcall action world)))))
  world)

(defun world-apply-key-events (world events)
  "Apply each of EVENTS to WORLD in order, returning WORLD: a MOUSE-EVENT via
WORLD-APPLY-MOUSE-EVENT (update-food.lisp), every other event via
WORLD-APPLY-KEY-EVENT."
  (dolist (event events)
    (if (typep event 'mouse-event)
        (when (eq (world-scene world) :aquarium) (world-apply-mouse-event world event))
        (world-apply-key-event world event)))
  world)
