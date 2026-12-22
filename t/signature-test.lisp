(in-package #:cl-asciiquarium/test)

(progn
  (defun signature-visible-p (creature width height)
    (let ((x (round (cl-asciiquarium::creature-x creature)))
          (y (round (cl-asciiquarium::creature-y creature))))
      (loop for line in (cl-asciiquarium::split-sprite-lines (cl-asciiquarium::creature-art creature))
            for row from y
            thereis (and (<= 0 row) (< row height)
                         (loop for character across line for column from x
                               thereis (and (<= 0 column) (< column width)
                                            (char/= character #\Space)))))))
  (describe "scene signatures"
    (it "shows each required kind within one cycle for every configuration"
      (dolist (entry '((:christmas :xmas-tree :sleigh :present :hat-child :snowman :house)
                       (:winter :frozen-lake :fisher :snowman :fox :hare :cabin)
                       (:sakura :sakura-tree :petal-curtain :petal-raft :duck-family :koi :lantern)))
        (let* ((scene (first entry))
               (required (rest entry))
               (weathers (cl-asciiquarium::scene-definition-weather
                          (cl-asciiquarium::scene-definition-for scene))))
          (dolist (size '((60 18) (80 24) (200 50)))
            (destructuring-bind (width height) size
              (loop for seed from 1 to 3 do
                (dolist (settings '((nil t :abyss) (t t :abyss) (nil nil :coral)))
                  (dolist (weather weathers)
                    (with-seeded-random-state (seed)
                      (let ((world (make-world :scene scene :width width :height height
                                               :calm-p (first settings) :daycycle-p (second settings)
                                               :theme (third settings)))
                            (missing (copy-list required)))
                        (cl-asciiquarium::world-change-weather world weather)
                        (setf (cl-asciiquarium::world-weather-at world) 10000)
                        (dotimes (tick 3300)
                          (dolist (creature (cl-asciiquarium::world-%creatures world))
                            (when (and (member (cl-asciiquarium::creature-kind creature) missing)
                                       (signature-visible-p creature width height))
                              (setf missing (remove (cl-asciiquarium::creature-kind creature) missing))))
                          (world-advance world))
                        (unless (null missing)
                          (error "Missing visible kinds ~S: ~S ~S seed ~D settings ~S weather ~S"
                                 missing scene size seed settings weather))))))))))))))

(defun signature-ambient-overlays-p (creature order column row)
  (some (lambda (other)
          ;; The butterfly passes over the bridge by design.
          (when (and (not (and (eq (cl-asciiquarium::creature-kind creature) :sakura-bridge-overlay)
                               (eq (cl-asciiquarium::creature-kind other) :ambient-sakura-butterfly)))
                     (or (getf (cl-asciiquarium::creature-data other) :ambient)
                    (member (cl-asciiquarium::creature-kind other) '(:christmas-shooting-star :winter-shooting-star :winter-owl :sakura-kite))))
            (let* ((x (- column (round (cl-asciiquarium::creature-x other))))
                   (y (- row (round (cl-asciiquarium::creature-y other))))
                   (line (and (<= 0 y) (nth y (cl-asciiquarium::split-sprite-lines
                                               (cl-asciiquarium::creature-art other))))))
              (and line (<= 0 x) (< x (length line)) (char/= (char line x) #\Space)))))
        (rest (member creature order))))

(defun check-christmas-signature-occlusion (width height) (let ((world (make-world :scene :christmas :width width :height height))
        (actual (make-screen width height))
        (baseline (make-screen width height)))
    (cl-asciiquarium::world-change-weather world :clear)
    (setf (cl-asciiquarium::world-weather-at world) 10000
          (cl-asciiquarium::world-guest-cooldown world) 10000)
    (dotimes (tick 3300)
      (when t
        (let* ((creatures (cl-asciiquarium::world-%creatures world))
               (order (copy-list (cl-asciiquarium::%world-render-order world)))
               (required (remove-if-not
                          (lambda (creature)
                            (member (cl-asciiquarium::creature-kind creature)
                                    '(:xmas-tree :sleigh :present :hat-child :snowman :house)))
                          creatures)))
          (draw-world actual world)
          (unwind-protect
               (progn
                 (cl-asciiquarium::%set-world-creatures
                  world (remove-if (lambda (creature)
                                     (or (getf (cl-asciiquarium::creature-data creature) :ambient)
                                         (eq (cl-asciiquarium::creature-kind creature) :christmas-shooting-star)))
                                   creatures))
                 (draw-world baseline world))
            (cl-asciiquarium::%set-world-creatures world creatures))
          (dolist (creature required)
            (let ((x (round (cl-asciiquarium::creature-x creature)))
                  (y (round (cl-asciiquarium::creature-y creature))))
              (loop for line in (cl-asciiquarium::split-sprite-lines (cl-asciiquarium::creature-art creature))
                    for row from y do
                (loop for glyph across line for column from x
                      when (and (<= 0 column) (< column width) (<= 0 row) (< row (1- height))
                                (char/= glyph #\Space)
                                (char= glyph (cl-tty-kit:cell-char (cl-tty-kit:screen-cell baseline column row)))
                                (or (char/= glyph (cl-tty-kit:cell-char (cl-tty-kit:screen-cell actual column row)))
                                    (signature-ambient-overlays-p creature order column row)))
                        do (error "Occluded ~S at ~Dx~D (~D,~D), tick ~D"
                                  (cl-asciiquarium::creature-kind creature) width height column row tick)))))))
      (world-advance world))))

(defun check-winter-signature-occlusion (width height)
  (let ((world (make-world :scene :winter :width width :height height))
        (actual (make-screen width height))
        (baseline (make-screen width height)))
    (cl-asciiquarium::world-change-weather world :clear)
    (setf (cl-asciiquarium::world-weather-at world) 10000
          (cl-asciiquarium::world-guest-cooldown world) 10000)
    (dotimes (tick 3300)
      (when (and (>= tick 2200) (zerop (mod tick 120)))
        (funcall (if (evenp (floor tick 120))
                     #'cl-asciiquarium::winter-shooting-star
                     #'cl-asciiquarium::winter-owl) world))
      (when t
        (let* ((creatures (cl-asciiquarium::world-%creatures world))
               (order (copy-list (cl-asciiquarium::%world-render-order world)))
               (required (remove-if-not
                          (lambda (creature)
                            (member (cl-asciiquarium::creature-kind creature)
                                    '(:frozen-lake :fisher :snowman :fox :hare :cabin :winter-hole-cover)))
                          creatures)))
          (draw-world actual world)
          (unwind-protect
               (progn
                 (cl-asciiquarium::%set-world-creatures
                  world (remove-if (lambda (creature)
                                     (or (getf (cl-asciiquarium::creature-data creature) :ambient)
                                         (member (cl-asciiquarium::creature-kind creature) '(:winter-shooting-star :winter-owl))))
                                   creatures))
                 (draw-world baseline world))
            (cl-asciiquarium::%set-world-creatures world creatures))
          (dolist (creature required)
            (let ((x (round (cl-asciiquarium::creature-x creature)))
                  (y (round (cl-asciiquarium::creature-y creature))))
              (loop for line in (cl-asciiquarium::split-sprite-lines (cl-asciiquarium::creature-art creature))
                    for row from y do
                (loop for glyph across line for column from x
                      when (and (<= 0 column) (< column width) (<= 0 row) (< row (1- height))
                                (char/= glyph #\Space)
                                (char= glyph (cl-tty-kit:cell-char (cl-tty-kit:screen-cell baseline column row)))
                                (or (char/= glyph (cl-tty-kit:cell-char (cl-tty-kit:screen-cell actual column row)))
                                    (signature-ambient-overlays-p creature order column row)))
                        do (error "Occluded ~S at ~Dx~D (~D,~D), tick ~D"
                                  (cl-asciiquarium::creature-kind creature) width height column row tick)))))))
      (world-advance world))))
(describe "winter signatures remain visible"
  (it "at 60x18" (check-winter-signature-occlusion 60 18))
  (it "at 70x20" (check-winter-signature-occlusion 70 20))
  (it "at 80x24" (check-winter-signature-occlusion 80 24))
  (it "at 100x30" (check-winter-signature-occlusion 100 30))
  (it "at 200x50" (check-winter-signature-occlusion 200 50)))

(progn
(describe "christmas signatures remain visible"
  (it "at 60x18" (check-christmas-signature-occlusion 60 18))
  (it "at 70x20" (check-christmas-signature-occlusion 70 20))
  (it "at 80x24" (check-christmas-signature-occlusion 80 24))
  (it "at 100x30" (check-christmas-signature-occlusion 100 30))
  (it "at 200x50" (check-christmas-signature-occlusion 200 50)))
(defun check-sakura-house-visibility (baseline actual width height tick)
  (dolist (row '((71 6 "____") (69 7 "_/    \\_") (69 8 "/ ...    \\ ")))
    (let ((x (floor (* (first row) width) 80))
          (y (floor (* (second row) (1- height)) 23)))
      (loop for glyph across (third row) for column from x
            when (and (< column width) (char/= glyph #\Space)
                      (char= glyph (cell-char (screen-cell baseline column y))))
              do (unless (char= glyph (cell-char (screen-cell actual column y)))
                   (error "Sakura house occluded at (~D,~D), tick ~D" column y tick))))))

(defun sakura-butterfly-at-p (creatures column row)
  (some (lambda (creature)
          (and (eq (cl-asciiquarium::creature-kind creature) :ambient-sakura-butterfly)
               (= column (cl-asciiquarium::creature-x creature))
               (= row (cl-asciiquarium::creature-y creature))))
        creatures))

(defun check-sakura-signature-occlusion (width height)
  (let ((world (make-world :scene :sakura :width width :height height))
        (actual (make-screen width height))
        (baseline (make-screen width height)))
    (cl-asciiquarium::world-change-weather world :clear)
    (setf (cl-asciiquarium::world-weather-at world) 10000
          (cl-asciiquarium::world-guest-cooldown world) 10000)
    (dotimes (tick 3300)
      (when t
        (let* ((creatures (cl-asciiquarium::world-%creatures world))
               (order (copy-list (cl-asciiquarium::%world-render-order world)))
               (required (remove-if-not
                          (lambda (creature)
                            (member (cl-asciiquarium::creature-kind creature)
                                    '(:sakura-tree :sakura-bridge-overlay :petal-raft :duck-family :koi :lantern)))
                          creatures)))
          (draw-world actual world)
          (unwind-protect
               (progn
                 (cl-asciiquarium::%set-world-creatures
                  world (remove-if (lambda (creature)
                                     (or (getf (cl-asciiquarium::creature-data creature) :ambient)
                                         (eq (cl-asciiquarium::creature-kind creature) :sakura-kite)))
                                   creatures))
                 (draw-world baseline world))
            (cl-asciiquarium::%set-world-creatures world creatures))
          (check-sakura-house-visibility baseline actual width height tick)
          (dolist (creature required)
            (let ((x (round (cl-asciiquarium::creature-x creature)))
                  (y (round (cl-asciiquarium::creature-y creature))))
              (loop for line in (cl-asciiquarium::split-sprite-lines (cl-asciiquarium::creature-art creature))
                    for row from y do
                (loop for glyph across line for column from x
                      when (and (<= 0 column) (< column width) (<= 0 row) (< row (1- height))
                                (char/= glyph #\Space)
                                (char= glyph (cl-tty-kit:cell-char (cl-tty-kit:screen-cell baseline column row)))
                                (or (and (char/= glyph (cl-tty-kit:cell-char (cl-tty-kit:screen-cell actual column row)))
                                         (not (and (eq (cl-asciiquarium::creature-kind creature) :sakura-bridge-overlay)
                                                   (sakura-butterfly-at-p creatures column row))))
                                    (signature-ambient-overlays-p creature order column row)))
                        do (error "Occluded ~S at ~Dx~D (~D,~D), tick ~D"
                                  (cl-asciiquarium::creature-kind creature) width height column row tick)))))))
      (world-advance world))))
(describe "sakura signatures remain visible" (it "at 60x18" (check-sakura-signature-occlusion 60 18)) (it "at 70x20" (check-sakura-signature-occlusion 70 20)) (it "at 80x24" (check-sakura-signature-occlusion 80 24)) (it "at 100x30" (check-sakura-signature-occlusion 100 30)) (it "at 200x50" (check-sakura-signature-occlusion 200 50))))

