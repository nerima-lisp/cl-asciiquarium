(in-package #:cl-asciiquarium)

(progn (defparameter +christmas-reference-ground+ (quote (
    "                                                                                "
    "                                                                                "
    "                                                                                "
    "                                                                                "
    "        ~        _____________      ~           __                              "
    "_      (       _/     ^     . \\_   (          _/                              _/"
    " \\____)____ __/ ^ .  /^\\       .\\_)__________/                     __________/  "
    "  ^   |=|  /   /^\\   .            |=|  ^    ^  .                       ^ .  ^   "
    "           [o]          .[o]         ./^\\  /^\\                        /^\\  /^\\  "
    "            |             |.            .                                      ."
    "            |             |                .         /               .          "
    "            |             |            +--+--+--                        .       "
    "^~~~~~^~~~~~^~~~~~^~~~~~^~~~~~^~~~~~^~~~~~^~~~~~^~~~~~^~~___^_~~~~^~~~~~^~~~~~^~"
    "-  ~ -- ~  - -  ~ -- ~  - -  ~ -- ~  - -  ~ -- ~  - -_^_/...  \\___^_~ -- ~  - - "
    " ~ -  ~~ -   ~ -  ~~ -   ~ -  ~~ -   ~ -  ~~ -  ^___/  ..'   '....  \\___^__-  ~~"
    "                                           ____/:  :         ,    ''  . . .\\__^_"
    ".    ,  .   .    ,  .   .    ,  .   ._____/..:   '                     '   . .  "
    "                               _____/.   .:' ' ',,       ,,                '    "
    "   ,  .   .    ,  .   .  _____/   .      '         ,     ,     ,     ,      , , "
    "                  ^_____/     .'       ,      , ,                   ,   ,    ,  "
    "           _^____/ . ....' '    ,          ,,   ,   ,  ,             ,        ,,"
    "    __^___/ . .      '    ,        ,    ,                  ,, ,,     , ,, ,     "
    "^__/     ..''                   ,    ,           ,       ,   ,     , , ,,,  ,   "
  )))
  (setf *scene-ambient* (acons :christmas (list
    (make-ambient :kind :ambient-cloud-a :wrap-p t :layer :far :path :one-way :period 460 :speed 2/5 :x 0 :y 1 :role :cloud :frames '("(~~~)") :scenes '(1 2 3 4 5 6) :phase 0 :small-p t :reference-p t)
    (make-ambient :kind :ambient-cloud-b :wrap-p t :layer :far :path :one-way :period 380 :speed 2/5 :x 24 :y 3 :role :cloud :frames '("(~~)") :scenes '(1 2 3 4 5 6) :phase 77 :small-p t :reference-p t)
    (make-ambient :kind :ambient-cat :layer :middle :path :sine :period 260 :speed 3/2 :x 1 :y 3 :amplitude 0 :role :person :frames '("=^=") :scenes '(2 3 4 5 6) :phase 0 :small-p t :reference-p t)
    (make-ambient :kind :ambient-villager-a :layer :middle :path :round-trip :period 340 :speed 3/4 :x 0 :y 12 :role :person :frames (list (format nil "o*~%/|")) :scenes '(2 3 4 5 6) :phase 0 :small-p t :reference-p t)
    (make-ambient :kind :ambient-villager-b :layer :middle :path :round-trip :period 580 :speed 3/4 :x 15 :y 12 :role :person :frames (list (format nil "*o~%|\\")) :scenes '(2 3 4 5 6) :phase 127 :small-p t :reference-p t)
    (make-ambient :kind :ambient-skater-a :layer :middle :path :sine :period 260 :speed 3/2 :x 1 :y 20 :amplitude 0 :role :person :frames (list (format nil "o/~%_")) :scenes '(1 2 3 4 5 6) :phase 0 :small-p t :reference-p t)
    (make-ambient :kind :ambient-skater-b :layer :middle :path :sine :period 340 :speed 3/2 :x 4 :y 20 :amplitude 0 :role :person :frames (list (format nil "\\o~%_")) :scenes '(1 2 3 4 5 6) :phase 83 :small-p t :reference-p t)
    (make-ambient :kind :ambient-skater-c :layer :middle :path :sine :period 380 :speed 3/2 :x 3 :y 15 :role :person :frames (list (format nil "o-~%_/")) :scenes '(1) :phase 43 :small-p t :reference-p t)
    (make-ambient :kind :ambient-skater-d :layer :middle :path :sine :period 460 :speed 3/2 :x 5 :y 15 :role :person :frames (list (format nil "-o~%\\_")) :scenes '(1) :phase 181 :small-p t :reference-p t)
    (make-ambient :kind :ambient-dog :layer :near :path :round-trip :period 220 :speed 2 :x 12 :y 20 :role :person :frames '("Uo-") :scenes '(3 4 5 6) :phase 0 :small-p t :reference-p t)
    (make-ambient :kind :ambient-reindeer :layer :far :path :one-way :period 290 :speed -3/2 :x 79 :y 0 :role :person :frames '("Y Y Y Y") :scenes '(3 5) :start-scene 3 :start-phase 275 :small-p t :reference-p t)
    (make-ambient :kind :ambient-smoke-a :layer :middle :path :frames :period 13 :speed 0 :x 8 :y 6 :role :cloud :frames '("." "~" "o") :scenes '(1 2 3 4 5 6) :phase 0 :small-p t :reference-p t)
    (make-ambient :kind :ambient-smoke-b :layer :middle :path :frames :period 17 :speed 0 :x 7 :y 5 :role :cloud :frames '("~" "o" ".") :scenes '(1 2 3 4 5 6) :phase 0 :small-p t :reference-p t)
    (make-ambient :kind :ambient-smoke-c :layer :middle :path :frames :period 19 :speed 0 :x 36 :y 6 :role :cloud :frames '("o" "." "~") :scenes '(1 2 3 4 5 6) :phase 0 :small-p t :reference-p t))
    (remove :christmas *scene-ambient* :key #'car))))
