(in-package #:cl-asciiquarium)

(defparameter +winter-reference-ground+ (quote (
    "                                                    .--.                        "
    "                        ^                         .(  ^ ).                      "
    "                       / \\                           / \\                ^       "
    "                ^     /. .\\                         /. .\\      ^       / \\      "
    "                 \\   /.   .\\ ^                     /.:  .\\    / \\     /. .\\     "
    "                  \\^/ ^ :^  ^ \\^  ^  ^  ^  ^  ^  ^/ ^. ^  ^  ^  ^\\ ^ /^  ^ \\^   "
    "                  /^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\/^\\  "
    "                 ____.__|/|_.__._,__.____.__,___.__._,__.____.__,___\\|_._,__.___"
    " ~  / \\-          ~. - .-~ .     ~  -  -  .            .            .  -        "
    "~ .   -._.-'-.__         ~. - .-~ .         .         _________       . ~  -  - "
    "~. - .-~ .     ~  -  -          ~. - .-~      .     __ ≈ ~~ ≈ ~__      ~ .     ~"
    "       ~. ---.__\\     ~  -  -          ~        .  ( ≈ ~~ ≈ ~~ ≈ )     -._-_.-' "
    "         _/   ~. __.-- .     ~                    .( ~~°> ~~ ≈ ~~)-.__/       ~."
    "          -          ~. - .-~          -            ''≈ ~~ ≈ ~~''.     -  -     "
    "           ~  -  -          ~.           .            ''''''''°>   .       ~  - "
    "         -~ .     ~  -  -             __.-~.            .            .  .-~ .   "
    "   ^             .    .                 . \\ |/                           ^      "
    "  /^\\   .    .                 .    .      \\|/|                         /^\\  \\ |"
    " //^\\\\                .    .                 .                         //^\\\\  \\|"
    "   |         .    .                 .    .                               |      "
    ".  .   _     '  .   .    _  .  .   _     '  .   .                       .   .   "
    " .   '    _   .   '      .   .   '    _   .   '      .   .   '    _   .   '     "
    "  .    .   .   .  .   '   _   .    .   .   .  .   '   _   .    .   .   .  .   ' "
  )))
  (progn
  (defun register-winter-ambient ()
    (setf *scene-ambient*
        (acons :winter
          (list (make-ambient :kind :ambient-winter-flock :layer :far :path :one-way :period 620 :speed -2 :x 79 :y 0 :role :person :frames (list (format nil "v   v~% vvv")) :scenes '(1 2 3 4 6) :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-flock-late :layer :far :path :one-way :period 617 :speed -2 :x 48 :y 0 :role :person :frames '("v  v v") :scenes '(5 6) :phase 153 :wrap-p t :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-deer-a :layer :middle :path :one-way :period 347 :speed 4/5 :x 5 :y 17 :role :person :frames (list (format nil "Y-._~% / /")) :scenes '(3 5 6) :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-deer-b :layer :middle :path :one-way :period 379 :speed 4/5 :x 12 :y 17 :role :person :frames (list (format nil "Y-._~% / /")) :scenes '(3 5 6) :phase 107 :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-fisher :layer :middle :path :frames :period 401 :speed 0 :x 55 :y 13 :role :person :frames (list (format nil "o/~%|") (format nil "o-~%|")) :scenes '(1 2 3 4) :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-fisher-home :layer :middle :path :one-way :period 401 :speed -1 :x 75 :y 13 :role :person :frames (list (format nil "o/~%|")) :scenes '(5) :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-sled :layer :middle :path :one-way :period 127 :speed 5 :x 38 :y 15 :role :person :frames '("o-[_]-u-u") :scenes '(2 4 6) :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-fish-a :layer :near :path :sine :period 220 :speed 2 :x 49 :y 14 :amplitude 1 :role :person :frames '("~><~") :scenes '(1 2 3 4) :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-fish-b :layer :near :path :sine :period 380 :speed 2 :x 39 :y 14 :amplitude 1 :role :person :frames '("~<>~") :scenes '(2) :phase 71 :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-lanterns :layer :middle :path :one-way :period 409 :speed -6/5 :x 40 :y 19 :role :window :frames '("*o *o *o") :scenes '(5 6) :small-p t :reference-p t)
            (make-ambient :kind :ambient-winter-aurora :layer :far :path :frames :period 31 :speed 0 :x 20 :y 1 :role :water :frames '("~ ~~~ ~" "~~ ~ ~~" "~~~ ~ ~" "~ ~~ ~~") :scenes '(6) :small-p t :reference-p t))
          (remove :winter *scene-ambient* :key #'car))))
  (register-winter-ambient))
