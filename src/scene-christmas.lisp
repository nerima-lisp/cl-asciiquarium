(in-package #:cl-asciiquarium)

(progn
(defparameter +christmas-managed-kinds+
  '(:christmas-ground :xmas-tree :christmas-lights :house :snowman
    :hat-child :christmas-child :sleigh :present :christmas-sky))

(defun christmas-find (world kind)
  (find kind (world-%creatures world) :key #'creature-kind))

(defun christmas-ground-role (x y glyph)
  (let ((line (nth y +christmas-reference-ground+)))
    (flet ((tree-edge-p ()
             (and (find glyph "/\\")
                  (or (and (plusp x) (char= (char line (1- x)) #\^))
                      (and (< x 79) (char= (char line (1+ x)) #\^))))))
      (cond ((char= glyph #\^) (if (= y 12) #\v #\f))
            ((and (<= 6 y 8) (tree-edge-p)) #\f)
            ((find glyph ".,':;") #\s)
            ((and (= y 4) (find glyph "~(")) #\c)
            ((<= y 6) #\m)
            ((and (= y 8) (find glyph "[o]")) #\w)
            ((<= y 11) (cond ((find glyph "|=+-") #\a) ((= y 7) #\m) (t #\g)))
            ((and (<= y 14) (find glyph "~-")) #\v)
            (t #\g)))))

(defun christmas-grid (world)
  (let* ((width (world-width world))
         (height (1- (world-height world)))
         (grid (make-array (list height width) :initial-element #\Space))
         (mask (make-array (list height width) :initial-element #\Space)))
    (dotimes (y height)
      (dotimes (x width)
        (let* ((source-y (floor (* y 23) height))
               (source-x (floor (* x 80) width))
               (glyph (char (nth source-y +christmas-reference-ground+) source-x)))
          (cond ((and (> width 80) (>= source-y 12) (char= glyph #\Space)
                      (zerop (mod (+ (* 3 x) (* 11 y)) 4)))
                 (setf (aref grid y x) #\. (aref mask y x) #\s))
                ((char/= glyph #\Space)
                 (setf (aref grid y x) glyph
                       (aref mask y x) (christmas-ground-role source-x source-y glyph)))))))
    (when (< width 80)
      (let ((column (floor (* width 11) 60))
            (row (floor (* height 5) 17)))
        (loop for character across "[o]" for offset from 0
              do (when (and (< row height) (< (+ column offset) width))
                   (setf (aref grid row (+ column offset)) character
                         (aref mask row (+ column offset)) #\w)))
        (loop for offset from 1 to 3
              do (when (and (< (+ row offset) height) (< (1+ column) width))
                   (setf (aref grid (+ row offset) (1+ column)) #\|
                         (aref mask (+ row offset) (1+ column)) #\a)))))
    (values (%grid-text grid) (%grid-text mask))))

(defun christmas-coordinate (world x y)
  (values (floor (* x (world-width world)) 80)
          (floor (* y (1- (world-height world))) 23)))

(defun christmas-actor (world kind art x y &key (z 1) ttl (dx 0) data (role :fg) mask)
  (multiple-value-bind (column row) (christmas-coordinate world x y)
    (let ((*scene-palette* :christmas))
      (make-creature :world world :kind kind :frames (list art)
                     :masks (and mask (list mask))
                     :role-styles (and mask (%scene-role-styles (world-theme world)))
                     :x column :y row :z z :dx dx :ttl ttl :data data
                     :policy :none :style (color-style role :theme (world-theme world))))))

(defun christmas-sky-mask (art role)
  (%char-mask art (constantly role)))

(defun christmas-sky-art (world objects)
  (let* ((width (world-width world))
         (height (1- (world-height world)))
         (grid (make-array (list height width) :initial-element #\Space)))
    (dolist (object objects)
      (destructuring-bind (x y text &optional (dy 0)) object
        (multiple-value-bind (column row) (christmas-coordinate world x y)
          (loop for character across text for offset from 0
                for target = (+ column offset)
                when (< target width) do
                  (when (< (+ row dy) height)
                    (setf (aref grid (+ row dy) target) character))))))
    (%grid-text grid)))

(defun christmas-tree-art ()
  (format nil "     ✦~%    /o\\~%   /_o_\\~%   /^ o\\~%  /^o^ ^\\~% /o__o__o\\~%  /^ o ^\\~% /^o^ ^ o\\~%/_o__o__o_\\~%    [_]"))

(defun christmas-tree (world)
  (let ((art (christmas-tree-art)))
    (christmas-actor world :xmas-tree art 53 2 :z 2 :role :tree
                     :mask (%char-mask art (lambda (character)
                                             (case character
                                               ((#\✦ #\o) #\w)
                                               ((#\[ #\]) #\a)
                                               (t #\f)))))))

(defun christmas-lights (world)
  (multiple-value-bind (x y) (christmas-coordinate world 53 2)
    (let* ((*scene-palette* :christmas)
           (art (map 'string (lambda (character)
                               (if (or (char= character #\o) (char= character #\Newline))
                                   character #\Space))
                     (christmas-tree-art)))
           (masks (list (%glyph-mask art #\a) (%glyph-mask art #\b))))
      (make-creature :world world :kind :christmas-lights
                     :frames (list art art) :masks masks
                     :role-styles (%resolve-roles (world-theme world) '((#\a :red) (#\b :gold)))
                     :data (list :roles '((#\a :red) (#\b :gold)))
                     :x x :y y :z 3 :policy :none
                     :frame-period (blink-frame-period world 25)))))

(defun christmas-house-mask (art)
  (let ((line 0))
    (map 'string (lambda (character)
                   (cond ((char= character #\Newline) (incf line) character)
                         ((char= character #\Space) character)
                         ((find character "[*]o") #\w)
                         ((char= character #\@) #\f)
                         ((or (< line 2) (char= character #\#)) #\r)
                         (t #\a)))
         art)))

(defun christmas-house (world x)
  (multiple-value-bind (column row) (christmas-coordinate world x 8)
    (let ((*scene-palette* :christmas)
          (frames (list (format nil " .~~~~~~~~~~~~~~.~%/o_o_o_o_o\\~% |[] @ []|~% |__|#|__|")
                        (format nil " .~~~~~~~~~~~~~~.~%/o_o_o_o_o\\~% |[*]@[*]|~% |__|#|__|"))))
      (make-creature :world world :kind :house
                     :frames frames
                     :masks (mapcar #'christmas-house-mask frames)
                     :role-styles (%scene-role-styles (world-theme world))
                     :x column :y row :z 1 :policy :none
                     :data (list :house-index (floor x 14))
                     :style (color-style :wall :theme (world-theme world))))))

(defun christmas-sleigh (world guest)
  (let* ((art (format nil "  _#.[+]     Y      Y~%\\_(o)__/~~~~~~==o>~~~~~~==o>"))
         (sleigh (christmas-actor world :sleigh art 0 0 :z 3 :ttl (and guest 495)
                   :data (list :guest guest :start-tick (world-tick world)) :role :red
                   :mask (let ((column -1) (line 0))
                           (map 'string (lambda (character)
                                          (incf column)
                                          (cond ((char= character #\Newline)
                                                 (setf column -1) (incf line) character)
                                                ((char= character #\Space) character)
                                                ((and (zerop line) (<= 5 column 7)) #\w)
                                                ((or (char= character #\Y)
                                                     (and (= line 1) (>= column 8)))
                                                 #\p)
                                                (t #\r)))
                                art)))))
    (setf (entity-x (creature-entity sleigh)) -12)
    sleigh))

(defun christmas-public-count (world)
  (let ((kinds (scene-definition-public-kinds (scene-definition-for :christmas))))
    (loop for creature in (world-%creatures world)
          count (and (not (creature-removep creature))
                     (member (creature-kind creature) kinds)))))

(defun christmas-status (world) (hud-sprite world))

(defun christmas-position (creature x y)
  (let ((entity (creature-entity creature)))
    (unless (and (= x (entity-x entity)) (= y (entity-y entity)))
      (setf (entity-x entity) x (entity-y entity) y)
      t)))

(defun christmas-add-present (world index)
  (%add-world-creature world
                       (christmas-actor world :present "[+]" (+ 52 (* index 10)) 1
                                        :z 3 :role :red :data (list :present-index index))))

(defun christmas-present-release (world index)
  (let* ((width (world-width world))
         (column (floor (* width (+ 52 (* index 10))) 80)))
    (ceiling (* (+ column (floor (* 12 width) 80) -2) 320) width)))

(defun christmas-child (world kind)
  (multiple-value-bind (x y) (christmas-coordinate world 45 12)
    (let ((*scene-palette* :christmas)
          (frames (if (eq kind :hat-child)
                      (list (format nil "  _#.~%  <o)~%\\=====")
                            (format nil "_#.~%(o>~%/ \\"))
                      (list (format nil "  .-.~%  <o)~%\\=====")
                            (format nil ".-.~%(o>~%/ \\")))))
      (make-creature :world world :kind kind
                     :frames frames
                     :masks (mapcar (lambda (art)
                                      (%char-mask art (lambda (character)
                                                        (case character
                                                          (#\# #\r)
                                                          (#\= #\a)
                                                          (t #\p)))))
                                    frames)
                     :role-styles (%scene-role-styles (world-theme world))
                     :x x :y y :z 3 :policy :none
                     :style (color-style :person :theme (world-theme world))))))

(defun christmas-snowman (world)
  (multiple-value-bind (x y) (christmas-coordinate world 22 16)
    (let ((*scene-palette* :christmas))
      (make-creature :world world :kind :snowman
                     :frames (list (format nil "~%~%`---'")
                                   (format nil "~%( : )~%`---'")
                                   (format nil " (o>~%( : )~%`---'"))
                     :x x :y y :z 2 :policy :none
                     :style (color-style :fg :theme (world-theme world))))))

(defun christmas-sync (world kind wanted)
  (let ((actor (christmas-find world kind)))
    (cond ((and wanted (null actor))
           (%add-world-creature
            world (ecase kind
                    ((:hat-child :christmas-child) (christmas-child world kind))
                    (:snowman (christmas-snowman world)))))
          ((and (not wanted) actor)
           (%drop-creature-kinds world (list kind))))))

(defun christmas-motion-coordinate (width start end progress duration)
  (floor (* width (+ (* start (- duration progress)) (* end progress)))
         (* 80 duration)))

(defun christmas-sled-x (width hat phase)
  (let* ((start (if hat 45 38))
         (stop (if hat 6 12))
         (hundredths
           (if (and hat (> phase 275))
               (floor (+ (* 2575 (- 495 phase)) (* 600 (- phase 275))) 220)
               (max (* stop 100) (- (* start 100) (* 7 phase))))))
    (floor (* width hundredths) 8000)))

(defun christmas-hill-y (world x offset)
  (let* ((width (world-width world))
         (base-x (min 58 (max 0 (+ (/ (* 80 x) width) offset))))
         (reference-y (+ 9 (round (* 10 (expt (/ (- 58 base-x) 58) 4/5))))))
    (floor (* reference-y (1- (world-height world))) 23)))

(defun advance-christmas (world)
  (advance-snow world)
  (let* ((scene (world-story-number world))
         (phase (min 495 (mod (world-story-elapsed world) 550)))
         (width (world-width world))
         (height (world-height world))
         (ground (christmas-find world :christmas-ground))
         (lights (christmas-find world :christmas-lights))
         (guest (christmas-find world :sleigh)))
    (christmas-sync world :hat-child (<= scene 2))
    (christmas-sync world :christmas-child (<= scene 2))
    (christmas-sync world :snowman (or (> scene 2) (and (= scene 2) (>= phase 160))))
    (when (and (= scene 4) guest (getf (creature-data guest) :guest))
      (%drop-creature-kinds world '(:sleigh))
      (setf guest nil))
    (when (and (= scene 4) (null guest))
      (%add-world-creature world (christmas-sleigh world nil)))
    (setf guest (christmas-find world :sleigh))
    (when (and guest (not (getf (creature-data guest) :guest)) (/= scene 4))
      (%drop-creature-kinds world '(:sleigh))
      (setf guest nil))
    (when guest
      (let* ((progress (if (getf (creature-data guest) :guest)
                           (min 495 (- (world-tick world) (getf (creature-data guest) :start-tick)))
                           phase))
             (x (if (getf (creature-data guest) :guest)
                    (- (floor (* progress (+ width 24)) 495) 12)
                    (min (+ width 12)
                         (- (floor (* progress width) 320) (floor (* 12 width) 80))))))
        (when (christmas-position guest x 0)
          (incf (world-render-change-count world)))))
    (dolist (kind '(:hat-child :christmas-child))
      (let ((child (christmas-find world kind)))
        (when child
          (let* ((hat (eq kind :hat-child))
                 (stop (if hat 6 12))
                 (build (if hat 17 28))
                 (x (cond ((= scene 1) (christmas-sled-x width hat phase))
                          ((< phase 120) (christmas-motion-coordinate width stop build phase 120))
                          ((< phase 400) (floor (* width build) 80))
                          (t (christmas-motion-coordinate width build -16 (- phase 400) 95))))
                 (y (christmas-hill-y world x (if (= scene 1) 3 1)))
                 (frame (if (= scene 1) 0 1)))
            (when (or (christmas-position child x y)
                      (/= frame (creature-frame-index child)))
              (setf (creature-frame-index child) frame)
              (incf (world-render-change-count world)))))))
    (let ((snowman (christmas-find world :snowman)))
      (when snowman
        (let ((frame (if (> scene 2) 2 (cond ((>= phase 320) 2) ((>= phase 240) 1) (t 0)))))
          (unless (= frame (creature-frame-index snowman))
            (setf (creature-frame-index snowman) frame)
            (incf (world-render-change-count world))))))
    (dolist (house (world-%creatures world))
      (when (eq (creature-kind house) :house)
        (let* ((index (getf (creature-data house) :house-index))
               (lit (case scene
                      ((1 2) 0)
                      (3 (min 3 (1+ (floor (* phase 3) 495))))
                      ((4 5) 3)
                      (6 (max 0 (- 3 (floor (* phase 3) 495))))))
               (frame (if (< index lit) 1 0)))
          (unless (= frame (creature-frame-index house))
            (setf (creature-frame-index house) frame)
            (incf (world-render-change-count world))))))
    (let ((sky (christmas-find world :christmas-sky)))
      (when sky
        (let ((frame (cond ((<= scene 2) 0)
                           ((<= scene 4) 1)
                           ((eq (world-weather world) :blizzard) 3)
                           (t 2))))
          (unless (= frame (creature-frame-index sky))
            (setf (creature-frame-index sky) frame)
            (incf (world-render-change-count world))))))
    (when lights
      (setf (entity-x (creature-entity lights))
            (if (>= scene 3) (floor (* 53 width) 80) (- width))))
    (let* ((target (cond ((< scene 4) 0)
                         ((= scene 4) (loop for index below 2
                                           count (>= phase (christmas-present-release world index))))
                         (t 2)))
           (count (count :present (world-%creatures world) :key #'creature-kind)))
      (when (> count target) (%drop-creature-kinds world '(:present)) (setf count 0))
      (loop for index from count below target do (christmas-add-present world index))
      (dolist (present (world-%creatures world))
        (when (eq (creature-kind present) :present)
          (let* ((index (getf (creature-data present) :present-index))
                 (release (christmas-present-release world index))
                 (row (if (= scene 4) (min 11 (1+ (floor (- phase release) 10))) 11))
                 (x (floor (* width (+ 52 (* index 10))) 80))
                 (y (floor (* (1- height) row) 23)))
            (when (christmas-position present x y)
              (incf (world-render-change-count world)))))))
    (let ((count (christmas-public-count world)))
      (unless (eql count (getf (creature-data ground) :public-count))
        (setf (getf (creature-data ground) :public-count) count)
        (world-refresh-hud world))))
  world)

(defun populate-christmas (world)
  (let ((sleigh (christmas-find world :sleigh)))
    (%drop-creature-kinds world
                          (if (and sleigh (getf (creature-data sleigh) :guest))
                              (remove :sleigh +christmas-managed-kinds+)
                              +christmas-managed-kinds+)))
  (populate-snow-background world)
  (%drop-creature-kinds world (list :scene-ground))
  (%set-creature-frames (snow-controller world)
                        (snow-cover-frames world
                          (loop for (row left right) in '((8 0 39) (3 56 61) (5 55 63)
                                                              (7 54 64) (9 54 66)
                                                              (12 48 79) (15 35 79) (19 10 79))
                                collect (list (floor (* row (1- (world-height world))) 23)
                                              (floor (* left (world-width world)) 80)
                                              (min (1- (world-width world))
                                                   (floor (* right (world-width world)) 80))))))
  (multiple-value-bind (art mask) (christmas-grid world)
    (%add-world-creature world
                         (christmas-actor world :christmas-ground art 0 0
                                          :z 0 :role :ground :mask mask)))
  (let ((*scene-palette* :christmas))
    (let ((frames (list
                              (christmas-sky-art world '((71 0 "\\ | /") (71 0 "- O -" 1) (71 0 "/ | \\" 2)))
                              (christmas-sky-art world '((69 4 ".-''-.") (68 4 "(      )" 1)))
                              (christmas-sky-art world '((0 0 ".") (14 0 "*") (29 0 ".") (43 0 "*")
                                                         (72 0 ".-.") (8 1 "*") (23 1 ".")
                                                         (37 1 "*") (71 0 "(  (" 1) (2 2 "*")
                                                         (17 2 ".") (31 2 "*") (47 2 ".")
                                                         (72 0 "`-'" 2) (11 3 ".") (25 3 "*")
                                                         (40 3 ".") (5 4 ".") (19 4 "*")
                                                         (34 4 ".") (48 4 "*")))
                              (christmas-sky-art world '((72 0 "`-'" 2))))))
      (%add-world-creature world
        (make-creature :world world :kind :christmas-sky
                       :frames frames
                       :masks (mapcar #'christmas-sky-mask frames '(#\w #\c #\o #\o))
                       :role-styles (%scene-role-styles (world-theme world))
                       :x 0 :y 0
                       :z 1 :policy :none :style (color-style :fg :theme (world-theme world))))))
  (%add-world-creature world (christmas-tree world))
  (%add-world-creature world (christmas-lights world))
  (dolist (x (if (< (world-width world) 80) '(0 19) '(0 14 28)))
    (%add-world-creature world (christmas-house world x)))
  (advance-christmas world))

(defun christmas-guest (world)
  (unless (or (= (world-story-number world) 4) (christmas-find world :sleigh))
    (%add-world-creature world (christmas-sleigh world t))
    (world-refresh-hud world))
  world)

(dolist (kind '(:christmas-ground :xmas-tree :house :hat-child :christmas-child :sleigh :present :christmas-sky))
  (register-creature-restyler kind
   (lambda (world creature)
     (let ((*scene-palette* :christmas))
       (%set-creature-colors creature
        :style (color-style (case (creature-kind creature)
                              (:christmas-ground :ground)
                              (:christmas-child :person)
                              (:hat-child :person)
                              (:xmas-tree :tree)
                              (:house :wall)
                              (:christmas-sky :fg)
                              (otherwise :red))
                            :theme (world-theme world))
        :role-styles (%scene-role-styles (world-theme world)))))))
(register-creature-restyler :christmas-lights #'restyle-decor)

(progn
 (defun christmas-shooting-star (world)
   (when (and (member (world-story-number world) '(5 6))
              (not (find :christmas-shooting-star (world-%creatures world) :key #'creature-kind)))
     (let ((*scene-palette* :christmas))
       (%add-world-creature world
         (make-creature :world world :kind :christmas-shooting-star :frames '("*-") :x 0 :y 0 :dx 3/4 :dy 1/10
                        :ttl 20 :z 1 :policy :none
                        :style (color-style :far :theme (world-theme world))
 :data (list :tick (lambda (world creature)
                     (unless (member (world-story-number world) '(5 6))
                       (setf (creature-removep creature) t)))))))))
 (register-creature-restyler :christmas-shooting-star
   (lambda (world creature)
     (let ((*scene-palette* :christmas))
       (%set-creature-colors creature :style (color-style :far :theme (world-theme world))))))
 (setf *scene-guest-spawners*
       (acons :christmas (list (list (quote (5 6)) (function christmas-shooting-star) :shared)) (remove :christmas *scene-guest-spawners* :key (function car))))
 (let ((definition (scene-definition-for :christmas))) (setf (scene-definition-background definition) #'populate-christmas
        (scene-definition-draw definition) #'advance-christmas
        (scene-definition-status definition) #'christmas-status
        (scene-definition-guest definition) #'christmas-guest))))
