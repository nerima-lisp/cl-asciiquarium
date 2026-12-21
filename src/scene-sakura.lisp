(in-package #:cl-asciiquarium)

(defparameter +sakura-roles+
  '((#\p :petal) (#\w :wood) (#\a :water) (#\g :grass)
    (#\m :muted) (#\l :live) (#\f :fg)))

(defparameter +sakura-managed-kinds+
  '(:sakura-background :sakura-tree :petal-curtain :petal-raft
    :duck-family :koi :lantern :sakura-moon))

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
        (height (1- (world-height world))))
    (dotimes (row height)
      (let ((y (floor (* row 23) height)))
        (dotimes (column width)
          (let ((x (floor (* column 80) width)))
            (cond ((= y 11)
                   (setf (aref grid row column) #\~ (aref mask row column) #\a))
                  ((and (> y 11) (< y 19) (or (zerop (mod (+ x (* 3 y)) 4)) (and (< 32 x 70) (<= 14 y 18) (zerop (mod (+ x (* 3 y)) 3)))))
                   (setf (aref grid row column) #\- (aref mask row column) #\a))
                  ((and (>= y 19) (zerop (mod (+ x (* 2 y)) 4)))
                   (setf (aref grid row column) #\' (aref mask row column) #\g)))))))
    (dolist (row '((0 0 "________") (3 1 "*  * \\______")
                   (3 2 "'  ' *    *\\______") (8 3 "'      ** *  *")
                   (11 5 "_________") (7 6 "___/.        \\___")
                   (4 7 "__/     _.-~~-._    \\__")
                   (2 8 "_/ '.   ./|_|__|_|\\ ..   \\_")
                   (0 9 "_/  |  .  /          \\     \\_")
                   (71 6 "____") (69 7 "_/    \\_")
                   (30 17 "_^_") (28 18 "./___\\.")
                   (32 19 "|o|") (32 20 "|_|") (31 21 "_|_|_")))
      (if (< (second row) 4) (sakura-point grid mask (floor (* (first row) width) 80) (second row) (third row) #\m) (sakura-put world grid mask (first row) (second row) (third row) #\m)))))

(defun sakura-tree-picture (world grid mask bloom)
  (let ((width (world-width world))
        (height (1- (world-height world))))
    (dotimes (row height)
      (let ((y (floor (* row 23) height)))
        (dotimes (column width)
          (let* ((x (floor (* column 80) width))
                 (dx (- x 49)) (dy (- y 5)))
            (when (and (< (+ (* dx dx) (* 14 dy dy)) 330)
                       (< (mod (+ (* 7 x) (* 13 y)) 17) (+ 3 (* bloom 4))))
              (setf (aref grid row column)
                    (char ".*o@" (mod (+ x y) 4))
                    (aref mask row column) #\p))))))
    (dolist (row '((48 7 "\\_._/") (49 8 "\\||/")
                   (49 9 "(|||") (47 10 "/|||)\\")))
      (sakura-put world grid mask (first row) (second row) (third row) #\w))))

(defun sakura-petals-picture (world grid mask phase)
  (dotimes (row (max 1 (floor (world-height world) 2)))
    (dotimes (column (world-width world))
      (when (zerop (mod (+ (- column phase) (* row 11)) 23))
        (setf (aref grid row column) #\* (aref mask row column) #\p)))))

(defun sakura-lantern-picture (world grid mask lit)
  (loop for x in '(28 34 40 61 67 73)
        for index from 0
        do (sakura-put world grid mask x 9 "(=)" (if (< index lit) #\l #\m))
           (sakura-put world grid mask (1+ x) 10 "|" #\w)))

(defun sakura-moon-picture (world grid mask visible)
  (when visible
    (sakura-put world grid mask 68 1 ".-O-." #\f)
    (sakura-put world grid mask 70 13 "::" #\a)
    (sakura-put world grid mask 70 14 "::" #\a)))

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
                (:koi ">=((o>")))
         (mask (%glyph-mask art #\l)))
    (make-creature :world world :kind kind :frames (list art) :masks (list mask)
                   :role-styles (%resolve-roles (world-theme world) +sakura-roles+)
                   :data (list :roles +sakura-roles+ :guest guest
                               :start-tick (world-tick world))
                   :ttl (and guest 495) :policy :none :x 0
                   :y (floor (* 13 (world-height world)) 24) :z 5))))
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
    (setf (creature-frame-index tree) (if (= scene 1) (min 2 (floor phase 165)) 2)
          (creature-frame-index petals) (mod (* elapsed (if (eq (world-weather world) :storm) 2 1)) 23)
          (creature-frame-index lantern) (cond ((< scene 5) 0) ((= scene 5) (min 6 (floor phase 82))) (t 6))
          (creature-frame-index moon) (if (>= scene 5) 1 0)
          (entity-x (creature-entity raft)) (if (= scene 6) (floor (* (min phase 495) (max 1 (- (world-width world) 10))) 495) (mod (floor elapsed 4) (max 1 (- (world-width world) 12)))))
    (sakura-sync-actor world :duck-family (= scene 2))
    (sakura-sync-actor world :koi (= scene 4))
    (dolist (kind '(:duck-family :koi))
      (let ((actor (sakura-find world kind)))
        (when actor
          (let ((progress (min 495 (if (getf (creature-data actor) :guest)
                                       (- (world-tick world) (getf (creature-data actor) :start-tick))
                                       phase))))
            (setf (entity-x (creature-entity actor))
                  (floor (* progress (max 1 (- (world-width world) 20))) 495))
            (when (eq kind :koi)
              (setf (entity-y (creature-entity actor))
                    (- (floor (* 11 (world-height world)) 24)
                       (if (< 120 progress 360) 2 0))))))))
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
      (add :sakura-tree 3 (lambda (grid mask index) (sakura-tree-picture world grid mask index)) 1)
      (add :petal-curtain 23 (lambda (grid mask index) (sakura-petals-picture world grid mask index)) 3)
      (add :lantern 7 (lambda (grid mask index) (sakura-lantern-picture world grid mask index)) 4)
      (add :sakura-moon 2 (lambda (grid mask index) (sakura-moon-picture world grid mask (= index 1))) 1)
      (%add-world-creature world
       (make-creature :world world :kind :petal-raft :frames (list "*.*o**.*o*") :masks (list "pppppppppp") :role-styles (%resolve-roles (world-theme world) +sakura-roles+) :data (list :roles +sakura-roles+) :policy :none :x 0 :y (floor (* 11 (world-height world)) 24) :z 4)))
    (sakura-advance world)))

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
