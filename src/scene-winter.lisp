(in-package #:cl-asciiquarium)

(defun winter-grid (world &optional closed-p) (let* ((width (world-width world)) (height (1- (world-height world))) (grid (make-array (list height width) :initial-element #\Space))) (dotimes (y height) (let* ((source-y (floor (* y 23) height)) (line (nth source-y +winter-reference-ground+))) (dotimes (x width) (let* ((source-x (floor (* x 80) width)) (glyph (char line source-x))) (setf (aref grid y x) (if (and closed-p (<= 10 source-y 14) (<= 52 source-x 70) (find glyph "≈~°><")) #\- glyph)))))) (%grid-text grid)))

(defun winter-style (world kind)
  (let ((*scene-palette* :winter))
    (color-style (case kind
                   (:winter-landscape :muted)
                   (:frozen-lake :ice)
                   (:fisher :focal)
                   ((:cabin :fox) :ember)
                   (otherwise :fg))
                 :theme (world-theme world))))
(defun winter-creature (world kind art x y &key (z 1))
  (make-creature :world world :kind kind :frames (list art)
                 :x x :y y :z z :policy :none
                 :style (winter-style world kind)))

(defun winter-lake-art (width &optional closed-p) (let* ((ice (if closed-p (floor width 5) (floor (* width 2) 3))) (water (ceiling width 4)) (line (make-string width :initial-element #\Space))) (setf (char line (floor width 4)) #\_ (char line (1- ice)) #\_ (char line (1- width)) #\_) (loop for x from ice below (+ ice water) do (setf (char line x) #\~)) line))

(defun winter-sky (world)
  (make-creature :world world :kind :winter-sky
                 :frames (list (format nil "\\ | /~%- O -~%/ | \\")
                               (format nil ".    *       .~%  *       .~%.      *      ."))
                 :x (floor (world-width world) 2) :y 0 :z 1 :policy :none
                 :style (winter-style world :winter-sky)))
(defun winter-hole-cover (world) (make-creature :world world :kind :winter-hole-cover :frames (list "o" "_") :x (floor (* (world-width world) 3) 5) :y (floor (world-height world) 2) :z 2 :policy :none :style (winter-style world :frozen-lake)))
(defun winter-tracks (world y)
  (let ((width (world-width world)))
    (make-creature :world world :kind :winter-tracks
                   :frames (loop for step from 0 to 7
                                 collect (let ((line (make-string width :initial-element #\Space)))
                                           (loop for x downfrom (1- width) to (- width (floor (* width step) 7)) by 4 do (setf (char line x) #\.))
                                           line))
                   :x 0 :y y :z 1 :policy :none :style (winter-style world :winter-landscape))))
(defun winter-fox (world x y)
  (make-creature :world world :kind :fox :frames '(" /\\_/\\ >" " /\\_/\\ >< >")
                 :x x :y y :z 1 :policy :none :style (winter-style world :fox)))
(defun winter-fisher (world x y)
  (make-creature :world world :kind :fisher
                 :frames (list (format nil " o~%/|~%/ |")
                               (format nil " o /~%/|/|~%_/\\_")
                               (format nil " o /~%/|/|~%_/\\_<>") )
                 :x x :y y :z 1 :policy :none :style (winter-style world :fisher)))
(defun winter-cabin (world x y)
  (make-creature :world world :kind :cabin
                 :frames (list (format nil "  _||____~% /       \\~%/_________\\~%| []  [] |")
                               (format nil "   ~~  ~%  _||____~% /       \\~%/_________\\~%| []  [] |")
                               (format nil "   *  ~%  _||____~% /       \\~%/_________\\~%| [*] [*]|")
                               (format nil "       ~%  _||_~~__~% /       \\~%/_________\\~%| []  [] |"))
                 :x x :y y :z 1 :policy :none :style (winter-style world :cabin)))
(defun populate-winter-background (world)
  (%drop-creature-kinds world '(:frozen-lake :fisher :snowman :fox :hare :cabin :winter-landscape :winter-sky :winter-tracks :winter-hole-cover))
  (populate-snow-background world)
  (let* ((width (world-width world))
         (height (world-height world))
         (shore (floor (* (1- height) 3) 4)))
    (dolist (creature
             (list (make-creature :world world :kind :winter-landscape :frames (list (winter-grid world) (winter-grid world t)) :x 0 :y 0 :z 0 :policy :none :style (winter-style world :winter-landscape))
                   (make-creature :world world :kind :frozen-lake :frames (list (winter-lake-art width) (winter-lake-art width t)) :x 0 :y (floor height 2) :z -1 :policy :none :style (winter-style world :frozen-lake))
                   (winter-hole-cover world)
                   (winter-sky world)
                   (winter-cabin world 3 (max 0 (- (floor height 3) 4)))
                   (winter-creature world :snowman (format nil "  _n_~% (o >)~%( : : )~%(_____) ") (floor (* width 4) 5) shore)
                   (winter-fisher world 4 (- (floor height 2) 3))
                   (winter-fox world (- width) shore)
                   (winter-tracks world (1+ shore))
                   (winter-creature world :hare "( o>" (- width) shore)))
      (%add-world-creature world creature)))
  world)

(defun winter-position (world kind x y)
  (let ((creature (find kind (world-%creatures world) :key #'creature-kind)))
    (when creature
      (let ((entity (creature-entity creature)))
        (unless (and (= x (entity-x entity)) (= y (entity-y entity)))
          (setf (entity-x entity) x (entity-y entity) y)
          (incf (world-render-change-count world)))))))

(defun winter-frame (world kind frame)
  (let ((creature (find kind (world-%creatures world) :key #'creature-kind)))
    (unless (= frame (creature-frame-index creature))
      (setf (creature-frame-index creature) frame)
      (incf (world-render-change-count world)))))
(defun advance-winter (world)
  (advance-snow world)
  (let* ((width (world-width world))
         (height (world-height world))
         (scene (world-story-number world))
         (phase (min 495 (mod (world-story-elapsed world) 550)))
         (shore (floor (* (1- height) 3) 4))
         (fisher-target (floor (* width 3) 5))
         (travel (floor (* (- fisher-target 5) phase) 495)))
    (winter-frame world :winter-landscape (if (= scene 6) 1 0))
    (winter-frame world :frozen-lake (if (= scene 6) 1 0))
    (winter-frame world :winter-hole-cover (if (= scene 6) 1 0))
    (winter-frame world :winter-sky (if (>= scene 6) 1 0))
    (winter-frame world :fox (if (and (= scene 4) (>= phase 275)) 1 0))
    (winter-frame world :fisher (case scene (3 (if (< phase 275) 1 2)) ((2 4) 1) (otherwise 0)))
    (winter-frame world :cabin (cond ((= scene 6) 2) ((= scene 5) (if (evenp (floor phase 50)) 1 3)) (t 0)))
    (winter-position world :fisher (case scene (1 (+ 5 travel)) (5 (if (= phase 495) (- width) (- fisher-target travel))) (6 (- width)) (otherwise fisher-target)) (if (= scene 5) (- (floor height 2) 3 (floor (* 3 phase) 495)) (- (floor height 2) 3)))
    (winter-position world :hare (if (= scene 2) (if (= phase 495) width (floor (* (- width 4) phase) 495)) (- width)) shore)
    (winter-frame world :winter-tracks (if (= scene 4) (floor (* phase 7) 495) 0))
    (winter-position world :fox (if (= scene 4) (if (= phase 495) (- width) (- width 9 (floor (* (- width 9) phase) 495))) (- width)) shore))
  world)

(defun winter-status (world) (hud-sprite world))

(defun winter-guest (world)
  (unless (find :winter-guest (world-%creatures world) :key #'creature-kind)
    (%add-world-creature world
                         (make-creature :world world :kind :winter-guest :frames (list "~v~")
                                        :x 0 :y 2 :dx 1 :dy 0 :ttl (world-width world)
                                        :z 1 :policy :none :style (world-style world :white))))
  world)

(setf (scene-definition-background (scene-definition-for :winter)) 'populate-winter-background
      (scene-definition-draw (scene-definition-for :winter)) 'advance-winter
      (scene-definition-status (scene-definition-for :winter)) 'winter-status
      (scene-definition-guest (scene-definition-for :winter)) 'winter-guest)

(dolist (kind (quote (:winter-landscape :frozen-lake :cabin :snowman :fox :hare :winter-sky :winter-guest :winter-tracks :winter-hole-cover))) (register-creature-restyler kind (lambda (world creature) (%set-creature-colors creature :style (if (eq (world-scene world) :winter) (winter-style world (creature-kind creature)) (world-style world :white))))))

(register-creature-restyler
 :fisher (lambda (world creature)
           (if (eq (world-scene world) :winter)
               (%set-creature-colors creature :style (winter-style world :fisher))
               (restyle-fisher world creature))))
