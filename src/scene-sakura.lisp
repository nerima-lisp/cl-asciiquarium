(in-package #:cl-asciiquarium)

(defparameter +sakura-roles+
  '((#\p :sakura) (#\w :wood) (#\a :water) (#\g :forest) (#\m :muted) (#\l :window)
    (#\f :moon) (#\b :bg) (#\r :roof) (#\h :wall) (#\k :bridge) (#\s :particle)
    (#\q :person))
  "Mask characters of the sakura art, and the palette role each one paints.")

(defparameter +sakura-pond-rows+
  '("-     -   -       -    -     -   -       -    -     -   -       -    -     -   -"
    "                                       .                                        "
    "                                                                                "
    "                               . ...·  .·. ...·. . .   .   ··.... .,_           "
    ".   Y Y  .  ~.   .    .  ~.   .    .  ~.   .    .  ~.   .    .  ~.(o >    .  ~. "
    "                                _^_    .·   ·  ·..  · . · .   · .. )(           "
    "                -     -   -   ./___\\.  -     -   -       -    -    ||   -   Y   "
    "                                |o|     (__) . ·..·. .·. .    .             / / "
    "  '  ,    .   \"   ,  '     ,    |_|,    .   \"(__)  '     ,    '  ,    .   \"   , "
    "  \"  '   ,    .   ,  '   \"  ,  _|_|_'   ,    .   , (__) \"  ,    \"  '   ,    .   "
    "  ,    .  '   ,   \" .   ,  '   \"  ,    .  '   ,   \" .   ,  '   \"  ,    .  '   , "))

(defparameter +sakura-pond-mask-rows+
  '("a     a   a       a    a     a   a       a    a     a   a       a    a     a   a"
    "                                       a                                        "
    "                                                                                "
    "                               a aaaa  aaa aaaaa a a   a   aaaaaa aaa           "
    "a   g g  a  aa   a    a  aa   a    a  aa   a    a  aa   a    a  aaqq q    a  aa "
    "                                hhh    aa   a  aaa  a a a a   a aa qq           "
    "                a     a   a   hhhhhhh  a     a   a       a    a    qq   a   g   "
    "                                hlh     gggg g ggggg ggg g    g             g g "
    "  g  g    g   g   g  g     g    hhhg    g   ggggg  g     g    g  g    g   g   g "
    "  g  g   g    g   g  g   g  g  hhhhhg   g    g   g gggg g  g    g  g   g    g   "
    "  g    g  g   g   g g   g  g   g  g    g  g   g   g g   g  g   g  g    g  g   g ")
  "The role of each glyph of +SAKURA-POND-ROWS+.")

(defparameter +sakura-bridge-rows+
  '((11 5 "_________") (7 6 "___/.        \\___") (4 7 "__/     _.-~~-._    \\__")
    (2 8 "_/ '.   ./|_|__|_|\\ ..   \\_") (0 9 "_/  |  .  /          \\     \\_")))

(defparameter +sakura-branch-rows+
  '((0 0 "________") (3 1 "*  * \\______") (3 2 "'  ' *    *\\______") (8 3 "'      ** *  *")))

(defparameter +sakura-tree-buds+
  '("                 .    .                "
  "            . ..... ...' . .           "
  "       .. .  ..... ........  .         "
  "     .  ...  ......'........   .       "
  "      . . ...............  ...         "
  "      .... ... '..... ... .. ..... .   "
  "  ....'../_.. ...... .   .\\'...... ..  "
  ". .... .......... . . \\_._'.........   "
  "  .......... ...\\..../..   '...  .... /"))

(defparameter +sakura-tree-flowers+
  '("                 ,    ·                "
  "            . ✿*✿*o @*o* ' '           "
  "       '· ·  *✿o*✿ ****✿✿✿o  ·         "
  "     '  ·oo  o*ooo*✿o*o@*✿**   ,       "
  "      * * ✿o**✿o✿@o*oo@@@  ✿✿*         "
  "      o*✿✿ *o✿ @✿✿o*o o*o *✿ o✿o@o *   "
  "  *✿oo@✿o/_** o✿✿*@✿ ✿   o\\@✿**✿*o o*  "
  "· ✿✿@✿ o*✿✿✿***✿* * * \\_✿_@*@oo@**✿*   "
  "  ',@**o**@✿ ,·*\\',.·/·.   **✿o  @✿·· /"))

(defparameter +sakura-lantern-columns+ '(28 34 40 61 67 73))

(defparameter +sakura-managed-kinds+
  '(:sakura-background :sakura-bridge-overlay :sakura-tree :petal-curtain :petal-raft
    :duck-family :koi :lantern :sakura-moon :sakura-swallows
    :sakura-resting-ducks :sakura-splash :sakura-reeds))

(defun sakura-glyph-p (text index)
  (and (< -1 index (length text)) (char/= (char text index) #\Space)))

(defun sakura-bridge-cell-p (width height x y)
  (loop for (start row text) in +sakura-bridge-rows+
        thereis (and (= y (floor (* row (1- height)) 23))
                     (sakura-glyph-p text (- x (floor (* start width) 80))))))

(defun sakura-branch-cell-p (width x y)
  "True when any sway frame of the hanging branch paints the cell."
  (loop for (start row text) in +sakura-branch-rows+
        thereis (and (= y row)
                     (loop for sway in '(0 1 -1)
                           thereis (sakura-glyph-p text (- x (floor (* start width) 80) sway))))))

(defun sakura-tree-cell-p (width height x y)
  (let ((row (floor (* y 23) (1- height)))
        (column (floor (* x 80) width)))
    (and (< row 9) (<= 31 column 69)
         (or (sakura-glyph-p (nth row +sakura-tree-buds+) (- column 31))
             (sakura-glyph-p (nth row +sakura-tree-flowers+) (- column 31))))))

(defun sakura-lantern-cell-p (width height x y)
  (loop for start in +sakura-lantern-columns+
        thereis (or (and (= y (floor (* 9 (1- height)) 23))
                         (<= 0 (- x (floor (* start width) 80)) 2))
                    (and (= y (floor (* 10 (1- height)) 23))
                         (= x (floor (* (1+ start) width) 80))))))

(defun sakura-bridge-clear-p (width height x y)
  "True when a walker glyph at the cell hides neither bridge, branch, blossom nor lantern."
  (not (or (sakura-bridge-cell-p width height x y)
           (sakura-branch-cell-p width x y)
           (sakura-tree-cell-p width height x y)
           (sakura-lantern-cell-p width height x y))))

(defun sakura-bridge-support-p (width height x y)
  "True when the cell shows bridge a walker can stand on."
  (and (sakura-bridge-cell-p width height x y)
       (not (sakura-tree-cell-p width height x y))
       (not (sakura-lantern-cell-p width height x y))))

(defun sakura-bridge-track (width height)
  "Positions (X . Y) of the walker's top left cell, left to right: its head is
one cell at X+1, its three-cell body stands on the highest visible bridge cells
below it, and neither hides anything."
  (let ((right (min (- width 3)
                    (loop for (start nil text) in +sakura-bridge-rows+
                          maximize (+ (floor (* start width) 80) (1- (length text)))))))
    (loop for x from 0 to right
          for y = (loop for y from 0 below (- height 2)
                        when (and (sakura-bridge-clear-p width height (1+ x) y)
                                  (loop for column from x to (+ x 2)
                                        always (sakura-bridge-clear-p width height column (1+ y)))
                                  (loop for column from x to (+ x 2)
                                        thereis (sakura-bridge-support-p width height column (+ y 2))))
                          return y)
          when y collect (cons x y))))

(defvar *sakura-bridge-tracks* (make-hash-table :test #'equal)
  "SAKURA-BRIDGE-TRACK memoized by (WIDTH . HEIGHT).")

(defun sakura-bridge-position (ambient width height x y)
  (declare (ignore ambient y))
  (let* ((key (cons width height))
         (track (or (gethash key *sakura-bridge-tracks*)
                    (setf (gethash key *sakura-bridge-tracks*)
                          (coerce (sakura-bridge-track width height) 'vector)))))
    (if (zerop (length track))
        (values -2 0)
        (let ((position (aref track (min (1- (length track))
                                         (floor (* x 80 (length track)) (* width 30))))))
          (values (car position) (cdr position))))))

(defun sakura-point (grid mask x y text role)
  (when (< -1 y (array-dimension grid 0))
    (loop for character across text
          for column from x
          for index from 0
          when (and (< -1 column (array-dimension grid 1))
                    (char/= character #\Space))
            do (setf (aref grid y column) character
                     (aref mask y column)
                     (if (characterp role) role (char role index))))))

(defun sakura-at (world x y)
  (values (floor (* x (world-width world)) 80)
          (floor (* y (1- (world-height world))) 23)))

(defun sakura-put (world grid mask x y text role)
  (multiple-value-bind (column row) (sakura-at world x y)
    (sakura-point grid mask column row text role)))

(defun sakura-picture (world draw &optional rows) (let* ((height (or rows (1- (world-height world)))) (width (world-width world)) (grid (make-array (list height width) :initial-element #\Space)) (mask (make-array (list height width) :initial-element #\Space))) (funcall draw grid mask) (values (%grid-text grid) (%grid-text mask))))

(defun sakura-background (world grid mask sway)
  (let ((width (world-width world))
        (height (1- (world-height world))))
    (dotimes (row height)
      (let ((waterline (floor (* 11 height) 23)))
        (cond ((= row waterline)
               (dotimes (column width)
                 (setf (aref grid row column) (if (zerop (mod column 6)) #\≈ #\~)
                       (aref mask row column) #\a)))
              ((> row waterline)
               (let* ((y (max 12 (floor (* row 23) height)))
                      (line (nth (- y 12) +sakura-pond-rows+))
                      (roles (nth (- y 12) +sakura-pond-mask-rows+)))
                 (dotimes (column width)
                   (let* ((x (floor (* column 80) width))
                          (glyph (char line x)))
                     (unless (char= glyph #\Space)
                       (setf (aref grid row column) glyph
                             (aref mask row column) (char roles x))))))))))
    (loop for (start row text) in +sakura-branch-rows+
          do (sakura-point grid mask
                           (+ (floor (* start width) 80) (case sway (1 1) (2 -1) (otherwise 0)))
                           row text
                           (map 'string (lambda (glyph) (if (char= glyph #\*) #\p #\w)) text)))
    (loop for (start row text) in +sakura-bridge-rows+
          do (sakura-put world grid mask start row text #\k)))
  (sakura-put world grid mask 71 6 "____" #\r)
  (sakura-put world grid mask 69 7 "_/    \\_" #\r)
  (sakura-put world grid mask 69 8 "/ ...    \\ " "h lll    h  ")
  (multiple-value-bind (ignored row) (sakura-at world 0 10)
    (declare (ignore ignored))
    (let ((line ",  '   \" -            -   \" |   , |'   \"| ,    /|||)\\ ,   \" |   , |'   \"| ,    .")
          (width (world-width world)))
      (dotimes (column width)
        (let* ((x (floor (* column 80) width))
               (glyph (char line x)))
          (unless (or (char= glyph #\Space)
                      (and (< width 80) (find glyph "',\"")))
            (setf (aref grid row column) glyph
                  (aref mask row column)
                  (if (and (<= 46 x 53) (find glyph "/|\\()")) #\w #\g))))))))

(defun sakura-tree-picture (world grid mask bloom)
  (let ((width (world-width world))
        (height (1- (world-height world))))
    (dotimes (row height)
      (let ((y (floor (* row 23) height)))
        (when (< y 9)
          (dotimes (column width)
            (let ((x (floor (* column 80) width)))
              (when (<= 31 x 69)
                (let* ((offset (- x 31))
                       (bud (char (nth y +sakura-tree-buds+) offset))
                       (flower (char (nth y +sakura-tree-flowers+) offset))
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
  (defun sakura-petals-picture (world grid mask phase) (dotimes (row (array-dimension grid 0)) (dotimes (column (world-width world)) (when (and (not (sakura-weather-masked-p world row column)) (or (not (world-calm-p world)) (evenp row)) (zerop (mod (+ (- column phase) (* row 11)) 23))) (setf (aref grid row column) #\, (aref mask row column) #\s))))))

(defun sakura-lantern-picture (world grid mask lit)
  (loop for x in +sakura-lantern-columns+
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

(defun sakura-frames (world count draw &optional rows) (let ((frames nil) (masks nil)) (dotimes (index count) (multiple-value-bind (art mask) (sakura-picture world (lambda (grid roles) (funcall draw grid roles index)) rows) (push art frames) (push mask masks))) (values (nreverse frames) (nreverse masks))))

(progn
  (defun sakura-role-styles (world)
    (let ((styles (%resolve-roles (world-theme world) +sakura-roles+)))
      (setf (cdr (assoc #\b styles)) (background-style (world-theme world)))
      styles))
  (defun sakura-layer (world kind count draw z)
    (multiple-value-bind (frames masks) (sakura-frames world count draw (case kind (:petal-curtain (max 1 (floor (1- (world-height world)) 2))) (:sakura-bridge-overlay (1+ (floor (* 9 (1- (world-height world))) 23)))))
      (when (eq kind :sakura-background)
        (setf masks (mapcar (lambda (mask) (substitute #\b #\Space mask)) masks)))
      (make-creature :world world :kind kind :frames frames :masks masks
                     :role-styles (sakura-role-styles world)
                     :data (list :roles +sakura-roles+) :policy :none
                     :x 0 :y 0 :dx 0 :dy 0 :z z))))

(defun sakura-actor (world kind &optional guest) (let ((*scene-palette* :sakura)) (let* ((art (ecase kind
                (:duck-family (format nil "o>  o>  o>    _o>~%(_  (_  (_   (___/"))
                (:koi ">=((°>")))
         (mask (%glyph-mask art #\q)))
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
          (creature-frame-index petals) (mod (* (floor elapsed (if (world-calm-p world) 2 1)) (if (eq (world-weather world) :storm) 2 1)) 23)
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
        (setf (creature-frame-index background)
              (if (world-calm-p world) 0
                  (mod (floor elapsed (if (or (= scene 3) (eq (world-weather world) :storm)) 9 19)) 3)))
        (unless (eql count (getf (creature-data background) :public-count))
          (setf (getf (creature-data background) :public-count) count)
          (world-refresh-hud world)))
      world)))

(defun populate-sakura (world)
  (%drop-creature-kinds world +sakura-managed-kinds+)
  (let ((*scene-palette* :sakura))
    (flet ((add (kind count draw z)
             (%add-world-creature world (sakura-layer world kind count draw z))))
      (add :sakura-background 3 (lambda (grid mask index)
                             (sakura-background world grid mask index)) 0)
      (progn
        (progn (add :sakura-tree 3 (lambda (grid mask index) (sakura-tree-picture world grid mask index)) 3) (add :sakura-bridge-overlay 1 (lambda (grid mask index) (declare (ignore index)) (dolist (row +sakura-bridge-rows+) (sakura-put world grid mask (first row) (second row) (third row) #\k))) 0))
        (add :sakura-reeds 3 (lambda (grid mask index) (sakura-reeds-picture world grid mask index)) 1))
      (add :petal-curtain 23 (lambda (grid mask index) (sakura-petals-picture world grid mask index)) 1)
      (progn
        (add :lantern 7 (lambda (grid mask index) (sakura-lantern-picture world grid mask index)) 4)
        (add :sakura-splash 2
             (lambda (grid mask index)
               (when (= index 1)
                 (sakura-put world grid mask 37 12 "∘ · ∘" #\a))) 3))
      (progn
        (add :sakura-moon 5 (lambda (grid mask index) (sakura-moon-picture world grid mask index)) 1)
        (let* ((art (format nil "\\v/~%~%   -v-"))
               (mask (%glyph-mask art #\q)))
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
                        :frames (list right left) :masks (list (%glyph-mask right #\q) (%glyph-mask left #\q))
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

(progn (dolist (kind +sakura-managed-kinds+) (register-creature-restyler kind (function restyle-decor))) (register-creature-restyler :sakura-background (lambda (world creature) (let ((*scene-palette* :sakura)) (%set-creature-colors creature :style (color-style :fg :theme (world-theme world)) :role-styles (sakura-role-styles world))))))

(defparameter +sakura-walker-frames+
  (list (format nil " o~%/|\\") (format nil " o~%/|*"))
  "A person by day, and holding a lantern at night.")

(defparameter +sakura-bridge-walker-frames+
  (list (format nil " o~%/|\\") (format nil " o~%/| ")))

(defparameter +sakura-butterfly-frames+
  (list (format nil "(\\\"/)~%(/^\\)") (format nil "{\\\"/}~%{/^\\}")))

(defconstant +sakura-butterfly-flap-ticks+ 14)

(defun sakura-butterfly-frame (world ambient frame)
  "The wing frame at the story tick; calm mode holds FRAME."
  (declare (ignore ambient))
  (if (world-calm-p world)
      frame
      (mod (floor (world-story-elapsed world) +sakura-butterfly-flap-ticks+) 2)))

(defparameter +sakura-boat-frames+
  (list (format nil "  |\\~%  |_\\~%\\___/")))

(progn
  (defun sakura-weather-masked-p (world row column) (let ((x (floor (* column 80) (world-width world))) (y (floor (* row 23) (1- (world-height world))))) (or (and (<= 28 x 74) (<= y 10)) (and (<= 34 x 52) (<= 11 y 15)) (and (< x 13) (<= 16 y 20)))))
  (defun sakura-weather-frames (world weather)
    (%weather-frames
     (1- (world-height world)) (world-width world)
     (lambda (frame row column)
       (unless (sakura-weather-masked-p world row column)
         ;; A drop keeps its (column + row) as it falls, so it moves one row
         ;; down and one column left per frame and the four frames loop.
         (let* ((spacing (if (eq weather :rain) 24 12))
                (spacing (if (world-calm-p world) (* 2 spacing) spacing)))
           (when (< (mod (+ (* 618 (+ column row)) (* 257 (%falling-row row frame))) 1000)
                    (floor 1000 spacing))
             (values (if (eq weather :rain) #\' #\/) #\m)))))))
  (defun make-sakura-weather-sheet (world)
    (let ((weather (world-weather world)))
      (when (member weather '(:rain :storm))
        (%make-cached-decor
         world (if (eq weather :rain) :rain-sheet :storm-sheet)
         (list :sakura-weather weather (world-width world) (world-height world) (world-calm-p world))
         (lambda () (sakura-weather-frames world weather))
         '((#\m :rain)) :z 1 :frame-period (if (world-calm-p world) 6 3)))))
  (setf *scene-ambient*
        (acons :sakura
               (list (make-ambient :kind :ambient-sakura-walker-a :frame-selector (lambda (world ambient frame) (declare (ignore ambient frame)) (if (>= (world-story-number world) 5) 1 0)) :layer :far :z 2 :path :lap :period 740 :x 1 :y 10 :role :person :frames +sakura-walker-frames+ :small-p t :reference-p t) (make-ambient :kind :ambient-sakura-walker-b :frame-selector (lambda (world ambient frame) (declare (ignore ambient frame)) (if (>= (world-story-number world) 5) 1 0)) :layer :far :z 2 :path :lap :period 860 :phase 103 :x 2 :y 10 :role :person :frames +sakura-walker-frames+ :small-p t :reference-p t) (make-ambient :kind :ambient-sakura-walker-c :frame-selector (lambda (world ambient frame) (declare (ignore ambient frame)) (if (>= (world-story-number world) 5) 1 0)) :layer :far :z 2 :path :lap :period 940 :phase 430 :x 3 :y 10 :role :person :frames +sakura-walker-frames+ :small-p t :reference-p t) (make-ambient :kind :ambient-sakura-bridge :position-selector #'sakura-bridge-position :layer :middle :path :arc :speed 1 :period 600 :x 0 :y 5 :amplitude 1 :role :person :frames +sakura-bridge-walker-frames+ :scenes (quote (1 2 3 4 5)) :small-p t :reference-p t) (make-ambient :kind :ambient-sakura-koi-a :layer :near :path :sine :speed 2 :period 260 :x 14 :y 15 :amplitude 1 :role :person :frames '("><>" "<><") :small-p t :reference-p t) (make-ambient :kind :ambient-sakura-koi-b :layer :near :path :sine :speed 2 :period 340 :phase 91 :x 30 :y 15 :amplitude 1 :role :person :frames '("><>" "<><") :small-p t :reference-p t) (make-ambient :kind :ambient-sakura-koi-c :layer :near :path :sine :speed 2 :period 380 :phase 57 :x 4 :y 15 :amplitude 1 :role :person :frames '("><>" "<><") :small-p t :reference-p t) (make-ambient :kind :ambient-sakura-butterfly :layer :near :path :sine :speed 3 :period 140 :x 2 :y 19 :amplitude 1 :role :person :frames +sakura-butterfly-frames+ :frame-selector #'sakura-butterfly-frame :scenes '(1 2 3) :reference-p t)
                (make-ambient :kind :ambient-sakura-boat :layer :middle :path :one-way :wrap-p t :speed 1/2 :period 2400 :x 15 :y 16 :role :wall :frames +sakura-boat-frames+ :scenes '(3 4 5 6) :reference-p t))
               (remove :sakura *scene-ambient* :key #'car)))
  (progn
  (defun sakura-kite (world)
    (when (and (member (world-story-number world) '(1 2))
               (not (sakura-find world :sakura-kite)))
      (let ((*scene-palette* :sakura))
        (%add-world-creature
         world (make-creature :world world :kind :sakura-kite :frames '("<>" "X ")
                              :x 12 :y 0 :z 2 :ttl 240 :policy :none
                              :style (color-style :muted :theme (world-theme world))
                              :data (list :tick (lambda (world creature)
                                                  (if (member (world-story-number world) '(1 2))
                                                      (setf (entity-x (creature-entity creature))
                                                            (+ 12 (round (* 3 (sin (/ (world-tick world) 35.0))))))
                                                      (setf (creature-removep creature) t)))))))))
  (register-creature-restyler :sakura-kite
    (lambda (world creature)
      (let ((*scene-palette* :sakura))
        (%set-creature-colors creature :style (color-style :muted :theme (world-theme world))))))
  (setf *scene-guest-spawners*
        (acons :sakura (list (list (quote (1 2)) (function sakura-kite) :isolated)) (remove :sakura *scene-guest-spawners* :key (function car))))
  (let ((definition (scene-definition-for :sakura)))
    (setf (scene-definition-background definition) #'populate-sakura
          (scene-definition-draw definition) #'sakura-advance
          (scene-definition-status definition) #'sakura-status
          (scene-definition-guest definition) #'sakura-guest
          (scene-definition-weather-sheet definition) #'make-sakura-weather-sheet))))
