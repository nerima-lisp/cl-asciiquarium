(in-package #:cl-asciiquarium)

(progn
(defparameter +christmas-managed-kinds+
  '(:christmas-ground :xmas-tree :christmas-lights :house :snowman
    :hat-child :christmas-child :sleigh :present :christmas-sky))

(defun christmas-find (world kind)
  (find kind (world-%creatures world) :key #'creature-kind))

(defun christmas-grid (world)
  (let* ((width (world-width world))
         (height (1- (world-height world)))
         (grid (make-array (list height width) :initial-element #\Space)))
    (dotimes (y height)
      (dotimes (x width)
        (let* ((source-y (floor (* y 23) height))
               (glyph (char (nth source-y +christmas-reference-ground+)
                            (floor (* x 80) width))))
          (setf (aref grid y x)
                (if (and (> width 80) (>= source-y 12) (char= glyph #\Space)
                         (zerop (mod (+ (* 3 x) (* 11 y)) 4)))
                    #\. glyph)))))
    (%grid-text grid)))

(defun christmas-coordinate (world x y)
  (values (floor (* x (world-width world)) 80)
          (floor (* y (1- (world-height world))) 23)))

(defun christmas-actor (world kind art x y &key (z 1) ttl (dx 0) data (role :fg))
  (multiple-value-bind (column row) (christmas-coordinate world x y)
    (let ((*scene-palette* :christmas))
      (make-creature :world world :kind kind :frames (list art)
                     :x column :y row :z z :dx dx :ttl ttl :data data
                     :policy :none :style (color-style role :theme (world-theme world))))))

(defun christmas-tree-art ()
  (format nil "   *~%  /o\\~% /_o_\\~% /^ o\\~%/^o^ ^\\~%/o__o__o\\~% /^ o ^\\~% /^o^ ^ o\\~%/_o__o__o_\\~%    [_]"))

(defun christmas-tree (world)
  (christmas-actor world :xmas-tree (christmas-tree-art) 54 2 :z 1 :role :tree))

(defun christmas-lights (world)
  (multiple-value-bind (x y) (christmas-coordinate world 54 2)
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
                     :x x :y y :z 2 :policy :none
                     :frame-period (blink-frame-period world 25)))))

(defun christmas-house (world x)
  (multiple-value-bind (column row) (christmas-coordinate world x 8)
    (let ((*scene-palette* :christmas))
      (make-creature :world world :kind :house
                     :frames (list (format nil " .~~~~~~~~~~~~~~.~%/o_o_o_o_o\\~% |[] @ []|~% |__|#|__|")
                                   (format nil " .~~~~~~~~~~~~~~.~%/o_o_o_o_o\\~% |[*]@[*]|~% |__|#|__|"))
                     :x column :y row :z 1 :policy :none
                     :data (list :house-index (floor x 13))
                     :style (color-style :window :theme (world-theme world))))))

(defun christmas-sleigh (world guest)
  (let ((sleigh (christmas-actor world :sleigh
                   (format nil " _#.[+]     Y      Y~%\\_(o)__/~~~~~~==o>~~~~~~==o>")
                   0 0 :z 3 :ttl (and guest 495)
                   :data (list :guest guest :start-tick (world-tick world)) :role :red)))
    (setf (entity-x (creature-entity sleigh)) -12)
    sleigh))

(defun christmas-public-count (world)
  (let ((kinds (scene-definition-public-kinds (scene-definition-for :christmas))))
    (loop for creature in (world-%creatures world)
          count (and (not (creature-removep creature))
                     (member (creature-kind creature) kinds)))))

(defun christmas-status (world)
  (let ((groups (%status-groups world))
        (count (christmas-public-count world)))
    (dolist (group groups)
      (dolist (segment (cdr group))
        (when (search "creatures " (car segment))
          (setf (car segment) (format nil "creatures ~D" count)))))
    (let ((*scene-palette* :christmas)
          (width (world-width world)))
      (multiple-value-bind (right-art right-mask) (%segments-text (%status-hints world))
        (multiple-value-bind (left-art left-mask)
            (%fitting-status-summary
             groups (if (and (world-notification world) (< (length right-art) width))
                        (- width 1 (length right-art)) width))
          (let* ((right-p (<= (+ (length left-art) 1 (length right-art)) width))
                 (right-art (if right-p right-art ""))
                 (right-mask (if right-p right-mask ""))
                 (gap (- width (length left-art) (length right-art))))
            (values (concatenate 'string left-art (make-string gap :initial-element #\Space) right-art)
                    (concatenate 'string left-mask (make-string gap :initial-element #\p) right-mask)
                    (%resolve-roles (world-theme world) +status-bar-roles+))))))))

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
    (ceiling (* (+ column 10) 495) (+ width 24))))

(defun christmas-child (world kind)
  (multiple-value-bind (x y) (christmas-coordinate world 45 12)
    (let ((*scene-palette* :christmas))
      (make-creature :world world :kind kind
                     :frames (if (eq kind :hat-child)
                                 (list (format nil " _#.~% (o>~%\\=====")
                                       (format nil " _#.~% (o>~% / \\"))
                                 (list (format nil " .-.~% (o>~%\\=====")
                                       (format nil " .-.~% (o>~% / \\")))
                     :x x :y y :z 3 :policy :none
                     :style (color-style (if (eq kind :hat-child) :red :muted)
                                         :theme (world-theme world))))))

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
             (x (- (floor (* progress (+ width 24)) 495) 12)))
        (when (christmas-position guest x 0)
          (incf (world-render-change-count world)))))
    (dolist (kind '(:hat-child :christmas-child))
      (let ((child (christmas-find world kind)))
        (when child
          (let* ((hat (eq kind :hat-child))
                 (start (if hat 45 38))
                 (stop (if hat 6 12))
                 (build (if hat 17 28))
                 (x (cond ((= scene 1) (christmas-motion-coordinate width start stop phase 495))
                          ((< phase 120) (christmas-motion-coordinate width stop build phase 120))
                          ((< phase 400) (floor (* width build) 80))
                          (t (christmas-motion-coordinate width build -16 (- phase 400) 95))))
                 (y (if (= scene 1)
                        (floor (* (1- height) (+ (* 12 (- 495 phase)) (* 18 phase))) (* 23 495))
                        (floor (* (1- height) 16) 23)))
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
        (let ((frame (cond ((<= scene 2) 0) ((<= scene 4) 1) (t 2))))
          (unless (= frame (creature-frame-index sky))
            (setf (creature-frame-index sky) frame)
            (incf (world-render-change-count world))))))
    (when lights
      (setf (entity-x (creature-entity lights))
            (if (>= scene 3) (floor (* 54 width) 80) (- width))))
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
                 (row (if (= scene 4) (min 11 (1+ (floor (- phase release) 8))) 11))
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
  (%drop-creature-kinds world +christmas-managed-kinds+)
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
  (%add-world-creature world
                       (christmas-actor world :christmas-ground
                                        (christmas-grid world) 0 0 :z 0 :role :muted))
  (let ((*scene-palette* :christmas))
    (%add-world-creature world
      (make-creature :world world :kind :christmas-sky
                     :frames (list (format nil "\\ | /~%- O -~%/ | \\")
                                   (format nil ".-''-.~%(      )")
                                   (format nil "*     .~%   *~%.     *"))
                     :x (floor (* 70 (world-width world)) 80) :y 0
                     :z 1 :policy :none :style (color-style :fg :theme (world-theme world)))))
  (%add-world-creature world (christmas-tree world))
  (%add-world-creature world (christmas-lights world))
  (dolist (x '(0 13 26)) (%add-world-creature world (christmas-house world x)))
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
                              ((:christmas-ground :christmas-child) :muted)
                              (:xmas-tree :tree)
                              (:house :window)
                              (:christmas-sky :fg)
                              (otherwise :red))
                            :theme (world-theme world)))))))
(register-creature-restyler :christmas-lights #'restyle-decor)

(let ((definition (scene-definition-for :christmas)))
  (setf (scene-definition-background definition) #'populate-christmas
        (scene-definition-draw definition) #'advance-christmas
        (scene-definition-status definition) #'christmas-status
        (scene-definition-guest definition) #'christmas-guest)))
