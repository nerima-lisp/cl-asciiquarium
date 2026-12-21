(in-package #:cl-asciiquarium)

(defparameter +sakura-roles+
  '((#\p :petal) (#\w :wood) (#\a :water) (#\g :grass)
    (#\m :muted) (#\l :live) (#\f :fg)))

(defparameter +sakura-managed-kinds+
  '(:sakura-background :sakura-tree :petal-curtain :petal-raft
    :duck-family :koi :lantern :sakura-moon :sakura-swallows
    :sakura-resting-ducks :sakura-splash :sakura-reeds))

(defun sakura-point (grid mask x y text role)
  (when (< -1 y (array-dimension grid 0))
    (loop for character across text
          for column from x
          when (and (< -1 column (array-dimension grid 1))
                    (char/= character #\Space))
            do (setf (aref grid y column) character
                     (aref mask y column) role))))

(defun sakura-at (world x y)
  (values (floor (* x (world-width world)) 80)
          (floor (* y (1- (world-height world))) 23)))

(defun sakura-put (world grid mask x y text role)
  (multiple-value-bind (column row) (sakura-at world x y)
    (sakura-point grid mask column row text role)))

(defun sakura-picture (world draw)
  (let* ((height (1- (world-height world)))
         (width (world-width world))
         (grid (make-array (list height width) :initial-element #\Space))
         (mask (make-array (list height width) :initial-element #\Space)))
    (funcall draw grid mask)
    (values (%grid-text grid) (%grid-text mask))))

(defun sakura-background (world grid mask)
  (let ((width (world-width world))
        (height (1- (world-height world)))
        (pond '("-     -   -       -    -     -   -       -    -     -   -       -    -     -   -"
          "                                       .                                        "
          "                                                                                "
          "                               . ...·  .·. ...·. . .   .   ··.... .,_           "
          ".   Y Y  .  ~.   .    .  ~.   .    .  ~.   .    .  ~.   .    .  ~.(o >    .  ~. "
          "                                _^_    .·   ·  ·..  · . · .   · .. )(           "
          "                -     -   -   ./___\\.  -     -   -       -    -    ||   -   Y   "
          "                                |o|     (__) . ·..·. .·. .    .             / / "
          "  '  ,    .   \"   ,  '     ,    |_|,    .   \"(__)  '     ,    '  ,    .   \"   , "
          "  \"  '   ,    .   ,  '   \"  ,  _|_|_'   ,    .   , (__) \"  ,    \"  '   ,    .   "
          "  ,    .  '   ,   \" .   ,  '   \"  ,    .  '   ,   \" .   ,  '   \"  ,    .  '   , ")))
    (dotimes (row height)
      (let ((waterline (floor (* 11 height) 23)))
        (cond ((= row waterline)
               (dotimes (column width)
                 (setf (aref grid row column) (if (zerop (mod column 6)) #\≈ #\~)
                       (aref mask row column) #\a)))
              ((> row waterline)
               (let* ((y (max 12 (floor (* row 23) height)))
                      (line (nth (- y 12) pond)))
                 (dotimes (column width)
                   (let* ((x (floor (* column 80) width))
                          (glyph (char line x)))
                     (unless (char= glyph #\Space)
                       (setf (aref grid row column) glyph
                             (aref mask row column) (if (< y 19) #\a #\g))))))))))
    (dolist (row '((0 0 "________") (3 1 "*  * \\______")
                   (3 2 "'  ' *    *\\______") (8 3 "'      ** *  *")
                   (11 5 "_________") (7 6 "___/.        \\___")
                   (4 7 "__/     _.-~~-._    \\__")
                   (2 8 "_/ '.   ./|_|__|_|\\ ..   \\_")
                   (0 9 "_/  |  .  /          \\     \\_")
                   (71 6 "____") (69 7 "_/    \\_")))
      (if (< (second row) 4)
          (sakura-point grid mask (floor (* (first row) width) 80) (second row) (third row) #\m)
          (sakura-put world grid mask (first row) (second row) (third row) #\m))))
  (sakura-put world grid mask 69 8 "/ ...    \\ " #\m)
  (multiple-value-bind (ignored row) (sakura-at world 0 10)
    (declare (ignore ignored))
    (let ((line ",  '   \" -            -   \" |   , |'   \"| ,    /|||)\\ ,   \" |   , |'   \"| ,    .")
          (width (world-width world)))
      (dotimes (column width)
        (let ((glyph (char line (floor (* column 80) width))))
          (unless (or (char= glyph #\Space)
                      (and (< width 80) (find glyph "',\"")))
            (setf (aref grid row column) glyph
                  (aref mask row column) #\m)))))))

(defun sakura-tree-picture (world grid mask bloom)
  (let ((width (world-width world))
        (height (1- (world-height world)))
        (buds '("                 .    .                "
           "            . ..... ...' . .           "
           "       .. .  ..... ........  .         "
           "     .  ...  ......'........   .       "
           "      . . ...............  ...         "
           "      .... ... '..... ... .. ..... .   "
           "  ....'../_.. ...... .   .\\'...... ..  "
           ". .... .......... . . \\_._'.........   "
           "  .......... ...\\..../..   '...  .... /"))
        (flowers '("                 ,    ·                "
           "            . ✿*✿*o @*o* ' '           "
           "       '· ·  *✿o*✿ ****✿✿✿o  ·         "
           "     '  ·oo  o*ooo*✿o*o@*✿**   ,       "
           "      * * ✿o**✿o✿@o*oo@@@  ✿✿*         "
           "      o*✿✿ *o✿ @✿✿o*o o*o *✿ o✿o@o *   "
           "  *✿oo@✿o/_** o✿✿*@✿ ✿   o\\@✿**✿*o o*  "
           "· ✿✿@✿ o*✿✿✿***✿* * * \\_✿_@*@oo@**✿*   "
           "  ',@**o**@✿ ,·*\\',.·/·.   **✿o  @✿·· /")))
    (dotimes (row height)
      (let ((y (floor (* row 23) height)))
        (when (< y 9)
          (dotimes (column width)
            (let ((x (floor (* column 80) width)))
              (when (<= 31 x 69)
                (let* ((offset (- x 31))
                       (bud (char (nth y buds) offset))
                       (flower (char (nth y flowers) offset))
                       (glyph (if (and (plusp bloom)
                                       (or (= bloom 2) (evenp (+ x y))))
                                  flower bud)))
                  (unless (char= glyph #\Space)
                    (setf (aref grid row column) glyph
                          (aref mask row column) #\p)))))))))
    (dolist (row '((49 9 "(|||") (47 10 "/|||)\\"))) (sakura-put world grid mask (first row) (second row) (third row) #\w))))

(progn
  (defun sakura-reeds-picture (world grid mask phase)
    (let ((rows (nth phase '(("    //\\ /    " "  /-)|)v) Y- " "\\ | ||)/)\\\\  ")
                       ("    \\\\/ \\    " "  \\-)|)v) Y- " "/ | ||)\\)//  ")
                       ("    /// /    " "  /-)/)v) Y- " "\\ | ||)/)\\\\  "))))
          (width (world-width world))
          (height (1- (world-height world))))
      (dotimes (row height)
        (let ((y (floor (* row 23) height)))
          (when (<= 17 y 19)
            (dotimes (column width)
              (let ((x (floor (* column 80) width)))
                (when (< x 13)
                  (let ((glyph (char (nth (- y 17) rows) x)))
                    (unless (char= glyph #\Space)
                      (setf (aref grid row column) glyph
                            (aref mask row column) #\g)))))))))))
  (defun sakura-petals-picture (world grid mask phase) (dotimes (row (max 1 (floor (world-height world) 2)))
    (dotimes (column (world-width world))
      (when (zerop (mod (+ (- column phase) (* row 11)) 23))
        (setf (aref grid row column) #\* (aref mask row column) #\p))))))

(defun sakura-lantern-picture (world grid mask lit)
  (loop for x in '(28 34 40 61 67 73)
        for index from 0
        for glowing = (< index lit)
        do (sakura-put world grid mask x 9 "(=)" (if glowing #\l #\m))
           (sakura-put world grid mask (1+ x) 10 "|" #\w)
           (when glowing
             (sakura-put world grid mask x 13 "|" #\a)
             (when (member index '(0 5))
               (sakura-put world grid mask x 15 ":" #\a)))))

(defun sakura-moon-picture (world grid mask phase)
  (case phase
    (0 (sakura-put world grid mask 71 0 "\\ | /" #\f)
       (sakura-put world grid mask 71 1 "- O -" #\f)
       (sakura-put world grid mask 71 2 "/ | \\" #\f))
    (1 (sakura-put world grid mask 68 4 ".-''-." #\f)
       (sakura-put world grid mask 68 5 "(    )" #\f))
    (2 (sakura-put world grid mask 71 5 ".-." #\f))
    (3 (sakura-put world grid mask 71 3 ".-." #\f)
       (sakura-put world grid mask 71 4 "( (" #\f)
       (sakura-put world grid mask 71 5 "`-'" #\f))
    (otherwise nil))
  (sakura-put world grid mask 49 13 "::" #\a)
  (sakura-put world grid mask 49 14 "::" #\a))

(defun sakura-frames (world count draw)
  (let ((frames nil) (masks nil))
    (dotimes (index count)
      (multiple-value-bind (art mask)
          (sakura-picture world (lambda (grid roles) (funcall draw grid roles index)))
        (push art frames)
        (push mask masks)))
    (values (nreverse frames) (nreverse masks))))

(defun sakura-layer (world kind count draw z)
  (multiple-value-bind (frames masks) (sakura-frames world count draw)
    (make-creature :world world :kind kind :frames frames :masks masks
                   :role-styles (%resolve-roles (world-theme world) +sakura-roles+)
                   :data (list :roles +sakura-roles+) :policy :none
                   :x 0 :y 0 :dx 0 :dy 0 :z z)))

(defun sakura-actor (world kind &optional guest) (let ((*scene-palette* :sakura)) (let* ((art (ecase kind
                (:duck-family (format nil "o>  o>  o>    _o>~%(_  (_  (_   (___/"))
                (:koi ">=((°>")))
         (mask (%glyph-mask art #\l)))
    (make-creature :world world :kind kind :frames (list art) :masks (list mask)
                   :role-styles (%resolve-roles (world-theme world) +sakura-roles+)
                   :data (list :roles +sakura-roles+ :guest guest
                               :start-tick (world-tick world))
                   :ttl (and guest 495) :policy :none :x 0
                   :y (round (* 13 (world-height world)) 24) :z 5))))
(defun sakura-public-count (world)
  (let ((kinds (scene-definition-public-kinds (scene-definition-for :sakura))))
    (count-if (lambda (creature)
                (and (not (creature-removep creature))
                     (member (creature-kind creature) kinds)))
              (world-%creatures world))))

(defun sakura-status (world) (hud-sprite world))

(defun sakura-find (world kind)
  (find kind (world-%creatures world) :key #'creature-kind))

(defun sakura-sync-actor (world kind wanted)
  (let ((actor (sakura-find world kind)))
    (cond ((and wanted (null actor))
           (%add-world-creature world (sakura-actor world kind)))
          ((and wanted actor (getf (creature-data actor) :guest))
           (setf (getf (creature-data actor) :guest) nil
                 (creature-ttl actor) nil
                 (creature-removep actor) nil))
          ((and actor (not wanted) (not (getf (creature-data actor) :guest)))
           (%drop-creature-kinds world (list kind))))))

(defun sakura-advance (world)
  (let* ((elapsed (world-story-elapsed world))
         (scene (story-scene-number elapsed))
         (phase (mod elapsed +story-scene-ticks+))
         (tree (sakura-find world :sakura-tree))
         (petals (sakura-find world :petal-curtain))
         (raft (sakura-find world :petal-raft))
         (lantern (sakura-find world :lantern))
         (moon (sakura-find world :sakura-moon)))
    (setf (creature-frame-index (sakura-find world :sakura-reeds))
          (if (or (= scene 3) (eq (world-weather world) :storm))
              2 (mod (floor elapsed 32) 2)))
    (setf (creature-frame-index tree) (if (= scene 1) (min 2 (floor phase 165)) 2)
          (creature-frame-index petals) (mod (* elapsed (if (eq (world-weather world) :storm) 2 1)) 23)
          (creature-frame-index lantern) (cond ((< scene 5) 0) ((= scene 5) (min 6 (floor phase 82))) (t 6))
          (creature-frame-index moon) (cond ((< scene 3) 0) ((< scene 5) 1) ((and (= scene 5) (< phase 100)) 4) ((= scene 5) 2) (t 3))
          (entity-x (creature-entity raft)) (if (= scene 6) (floor (* (min phase 495) (max 1 (- (world-width world) 10))) 495) (mod (floor elapsed 4) (max 1 (- (world-width world) 12)))))
    (progn
      (setf (entity-x (creature-entity (sakura-find world :sakura-swallows)))
            (if (and (< scene 3) (not (eq (world-weather world) :storm)))
                (- (mod (floor elapsed 4) (+ (world-width world) 12)) 6)
                (- 10)))
      (sakura-sync-actor world :duck-family (= scene 2)))
    (progn
      (sakura-sync-actor world :koi (= scene 4))
      (setf (creature-frame-index (sakura-find world :sakura-splash))
              (if (and (= scene 4) (<= 180 phase 300)) 1 0))
      (let* ((ducks (sakura-find world :sakura-resting-ducks))
             (width (world-width world))
             (left (floor (* 3 width) 80))
             (right (min (- width 19) (floor (* 57 width) 80))))
        (setf (creature-frame-index ducks) (if (= scene 6) 1 0)
              (entity-x (creature-entity ducks))
              (cond ((sakura-find world :duck-family) -25)
                    ((= scene 1) left)
                    ((< scene 6) right)
                    (t (- right (floor (* (min phase 495) (- right left)) 495)))))))
    (dolist (kind '(:duck-family :koi))
      (let ((actor (sakura-find world kind)))
        (when actor
          (let ((progress (min 495 (if (getf (creature-data actor) :guest)
                                       (- (world-tick world) (getf (creature-data actor) :start-tick))
                                       phase))))
            (setf (entity-x (creature-entity actor))
                  (if (eq kind :duck-family)
                      (+ (floor (* 3 (world-width world)) 80)
                         (floor (* progress (max 1 (- (world-width world)
                                                      (floor (* 28 (world-width world)) 80)))) 495))
                      (if (getf (creature-data actor) :guest)
                          (floor (* progress (max 1 (- (world-width world) 20))) 495)
                          (if (< progress 180)
                              -20
                              (+ (floor (* 38 (world-width world)) 80)
                                 (floor (* (min 190 (- progress 180)) (floor (* 10 (world-width world)) 80)) 190))))))
            (when (eq kind :koi)
              (setf (entity-y (creature-entity actor))
                    (if (and (not (getf (creature-data actor) :guest)) (> progress 370))
                        (world-height world)
                        (- (floor (* 11 (world-height world)) 24)
                           (if (< 120 progress 360) 1 0)))))))))
    (progn
      (let* ((background (sakura-find world :sakura-background))
             (count (sakura-public-count world)))
        (unless (eql count (getf (creature-data background) :public-count))
          (setf (getf (creature-data background) :public-count) count)
          (world-refresh-hud world)))
      world)))

(defun populate-sakura (world)
  (%drop-creature-kinds world +sakura-managed-kinds+)
  (let ((*scene-palette* :sakura))
    (flet ((add (kind count draw z)
             (%add-world-creature world (sakura-layer world kind count draw z))))
      (add :sakura-background 1 (lambda (grid mask index) (declare (ignore index))
                             (sakura-background world grid mask)) 0)
      (progn
        (add :sakura-tree 3 (lambda (grid mask index) (sakura-tree-picture world grid mask index)) 1)
        (add :sakura-reeds 3 (lambda (grid mask index) (sakura-reeds-picture world grid mask index)) 1))
      (add :petal-curtain 23 (lambda (grid mask index) (sakura-petals-picture world grid mask index)) 3)
      (progn
        (add :lantern 7 (lambda (grid mask index) (sakura-lantern-picture world grid mask index)) 4)
        (add :sakura-splash 2
             (lambda (grid mask index)
               (when (= index 1)
                 (sakura-put world grid mask 37 12 "∘ · ∘" #\a))) 3))
      (progn
        (add :sakura-moon 5 (lambda (grid mask index) (sakura-moon-picture world grid mask index)) 1)
        (let* ((art (format nil "\\v/~%~%   -v-"))
               (mask (%glyph-mask art #\m)))
          (%add-world-creature world
           (make-creature :world world :kind :sakura-swallows :frames (list art)
                          :masks (list mask) :role-styles (%resolve-roles (world-theme world) +sakura-roles+)
                          :data (list :roles +sakura-roles+) :policy :none
                          :x -6 :y (if (< (world-width world) 80) 2 1) :dx 0 :dy 0 :z 1))))
      (%add-world-creature world
       (make-creature :world world :kind :petal-raft :frames (list "*.*o**.*o*") :masks (list "pppppppppp") :role-styles (%resolve-roles (world-theme world) +sakura-roles+) :data (list :roles +sakura-roles+) :policy :none :x 0 :y (floor (* 11 (world-height world)) 24) :z 4)))
    (progn
      (let* ((*scene-palette* :sakura)
             (right (format nil "o>  o>  o>    _o>~%(_  (_  (_   (___/"))
             (left (format nil "<o_    <o  <o  <o~%\\___)   _)  _)  _)")))
        (%add-world-creature world
         (make-creature :world world :kind :sakura-resting-ducks
                        :frames (list right left) :masks (list (%glyph-mask right #\l) (%glyph-mask left #\l))
                        :role-styles (%resolve-roles (world-theme world) +sakura-roles+)
                        :data (list :roles +sakura-roles+) :policy :none
                        :x 0 :y (round (* 13 (world-height world)) 24) :dx 0 :dy 0 :z 5)))
      (sakura-advance world))))

(defun sakura-guest (world)
  (let* ((*scene-palette* :sakura)
         (kind (if (sakura-find world :duck-family) :koi :duck-family)))
    (unless (sakura-find world kind)
      (%add-world-creature world (sakura-actor world kind t))
      (world-refresh-hud world)))
  world)

(dolist (kind +sakura-managed-kinds+)
  (register-creature-restyler kind #'restyle-decor))

(let ((definition (scene-definition-for :sakura)))
  (setf (scene-definition-background definition) #'populate-sakura
        (scene-definition-draw definition) #'sakura-advance
        (scene-definition-status definition) #'sakura-status
        (scene-definition-guest definition) #'sakura-guest))
