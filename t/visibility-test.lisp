(in-package #:cl-asciiquarium/test)

(defun sakura-weather-lines (world)
  (let ((sheet (find-if (lambda (creature)
                          (member (cl-asciiquarium::creature-kind creature) '(:rain-sheet :storm-sheet)))
                        (cl-asciiquarium::world-%creatures world))))
    (loop for frame across (cl-asciiquarium::creature-frames sheet)
          collect (cl-asciiquarium::split-sprite-lines frame))))

(describe "sakura weather visibility"
  (it "moves drops one row down and one column left per frame, across the loop seam"
    (dolist (weather '(:rain :storm))
      (let ((world (make-world :scene :sakura :width 80 :height 24)))
        (cl-asciiquarium::world-change-weather world weather)
        (let ((frames (sakura-weather-lines world))
              (moved 0))
          (dotimes (index 4)
            (let ((now (nth index frames))
                  (next (nth (mod (1+ index) 4) frames)))
              (loop for y below 22 do
                (loop for x from 1 below 80
                      unless (or (cl-asciiquarium::sakura-weather-masked-p world y x)
                                 (cl-asciiquarium::sakura-weather-masked-p world (1+ y) (1- x)))
                        do (expect (char (nth (1+ y) next) (1- x)) :to-be (char (nth y now) x))
                           (when (char/= (char (nth y now) x) #\Space) (incf moved))))))
          (expect (> moved 0) :to-be-truthy)))))
  (it "scatters particles over the columns of the whole screen"
    (dolist (size '((60 18) (80 24) (200 50)))
      (dolist (weather '(:rain :storm))
        (dolist (calm '(nil t))
          (destructuring-bind (width height) size
            (let ((world (make-world :scene :sakura :width width :height height :calm-p calm)))
              (cl-asciiquarium::world-change-weather world weather)
              ;; A column counts when any frame of the loop paints it.
              (let* ((frames (sakura-weather-lines world))
                     (columns (loop for x below width
                                    count (some (lambda (lines)
                                                  (some (lambda (line) (char/= (char line x) #\Space)) lines))
                                                frames))))
                (unless (>= (* columns 3) width)
                  (error "Only ~D particle columns: ~S ~S calm ~S" columns size weather calm)))))))))
  (it "keeps weather out of the tree and lantern region"
    (dolist (weather '(:rain :storm))
      (let ((world (make-world :scene :sakura :width 80 :height 24)))
        (cl-asciiquarium::world-change-weather world weather)
        (let ((sheet (find (if (eq weather :rain) :rain-sheet :storm-sheet)
                           (cl-asciiquarium::world-%creatures world)
                           :key #'cl-asciiquarium::creature-kind)))
          (loop for frame across (cl-asciiquarium::creature-frames sheet) do
            (let ((rows (cl-asciiquarium::split-sprite-lines frame)))
              (loop for y from 0 to 10 do
                (loop for x from 28 to 74 do
                  (expect (char (nth y rows) x) :to-be #\Space))))))))))

(defun visibility-cells (screen width height)
  (loop for y below (1- height) append
    (loop for x below width collect (cell-char (screen-cell screen x y)))))

(defun visibility-mask (world kinds screen width height)
  (cl-tty-kit:screen-clear screen)
  (dolist (creature (cl-asciiquarium::%world-render-order world))
    (when (member (cl-asciiquarium::creature-kind creature) kinds)
      (cl-asciiquarium::creature-blit screen creature)))
  (visibility-cells screen width height))

(defun visibility-luminance (rgb)
  (labels ((linear (value)
             (let ((v (/ value 255.0d0)))
               (if (<= v 0.04045d0) (/ v 12.92d0)
                   (expt (/ (+ v 0.055d0) 1.055d0) 2.4d0)))))
    (+ (* 0.2126d0 (linear (first rgb))) (* 0.7152d0 (linear (second rgb)))
       (* 0.0722d0 (linear (third rgb))))))

(describe "snow visibility"
  (it "keeps every blizzard phase at least twice as dense as every snow phase"
    (dolist (scene '(:winter :christmas))
      (dolist (size '((60 18) (80 24) (200 50)))
        (destructuring-bind (width height) size
         (dolist (calm '(nil t))
          (let ((world (make-world :scene scene :width width :height height :calm-p calm)))
            (cl-asciiquarium::world-change-weather world :snow)
            (let* ((snow (find :snow-sheet (cl-asciiquarium::world-%creatures world) :key #'cl-asciiquarium::creature-kind))
                   (maximum (loop for frame across (cl-asciiquarium::creature-%frames snow) maximize (count #\. frame))))
              (cl-asciiquarium::world-change-weather world :blizzard)
              (let* ((blizzard (find :snow-sheet (cl-asciiquarium::world-%creatures world) :key #'cl-asciiquarium::creature-kind))
                     (minimum (loop for frame across (cl-asciiquarium::creature-%frames blizzard) minimize (count #\. frame))))
                (expect (>= minimum (* 2 maximum)) :to-be-truthy)))))))))
  (it "halves particle density and speed in calm mode"
    (dolist (weather '(:snow :blizzard))
      (let ((normal (make-world :scene :winter :width 80 :height 24))
            (calm (make-world :scene :winter :width 80 :height 24 :calm-p t)))
        (cl-asciiquarium::world-change-weather normal weather)
        (cl-asciiquarium::world-change-weather calm weather)
        (let* ((ordinary (find :snow-sheet (cl-asciiquarium::world-%creatures normal) :key #'cl-asciiquarium::creature-kind))
               (quiet (find :snow-sheet (cl-asciiquarium::world-%creatures calm) :key #'cl-asciiquarium::creature-kind))
               (ordinary-frames (cl-asciiquarium::creature-%frames ordinary))
               (quiet-frames (cl-asciiquarium::creature-%frames quiet))
               (ordinary-count (loop for frame across ordinary-frames sum (count #\. frame)))
               (quiet-count (loop for frame across quiet-frames sum (count #\. frame))))
          (expect (cl-asciiquarium::creature-frame-period quiet) :to-be
                  (* 2 (cl-asciiquarium::creature-frame-period ordinary)))
          (expect (* quiet-count (length ordinary-frames) 2) :to-be
                  (* ordinary-count (length quiet-frames)))))))
  (it "keeps particles dim and behind focal objects and actors across scenes"
    (dolist (scene '(:winter :christmas))
      (dolist (size '((60 18) (80 24)))
        (destructuring-bind (width height) size
          (loop for seed from 1 to 3 do
            (dolist (weather '(:snow :blizzard))
              (with-seeded-random-state (seed)
                (let* ((world (make-world :scene scene :width width :height height))
                       (screen (make-screen width height))
                       (focal (if (eq scene :winter) '(:fisher :cabin) '(:xmas-tree :christmas-lights)))
                       (actors (if (eq scene :winter)
                                   '(:fox :hare :snowman :winter-skater-a :winter-skater-b :winter-crow-a :winter-crow-b :winter-hole-fish :winter-ice-fish)
                                   '(:hat-child :christmas-child :sleigh :present :snowman :house))))
                  (cl-asciiquarium::world-change-weather world weather)
                  (dotimes (index 6)
                    (setf (cl-asciiquarium::world-tick world) (+ 275 (* 550 index)))
                    (funcall (if (eq scene :winter) #'cl-asciiquarium::advance-winter
                                 #'cl-asciiquarium::advance-christmas) world)
                    (let* ((all (cl-asciiquarium::world-%creatures world))
                           (particles (visibility-mask world '(:snow-sheet) screen width height))
                           (focus (visibility-mask world focal screen width height))
                           (others (visibility-mask world actors screen width height)))
                      (draw-world screen world)
                      (let ((full (visibility-cells screen width height)))
                        (cl-asciiquarium::%set-world-creatures world
                          (remove :snow-sheet all :key #'cl-asciiquarium::creature-kind))
                        (draw-world screen world)
                        (let ((without (visibility-cells screen width height)))
                          (cl-asciiquarium::%set-world-creatures world all)
                          (let ((count (count #\Space particles :test-not #'char=))
                                (focal-total 0) (focal-hidden 0) (actor-total 0) (actor-hidden 0))
                            (loop for a in full for b in without for f in focus for c in others do
                              (when (and (char/= f #\Space) (char= f b))
                                (incf focal-total) (unless (char= a b) (incf focal-hidden)))
                              (when (and (char/= c #\Space) (char= c b))
                                (incf actor-total) (unless (char= a b) (incf actor-hidden))))
                            (expect (<= (* count 100) (* width (1- height) (if (eq weather :snow) 3 6))) :to-be-truthy)
                            (expect focal-hidden :to-be 0)
                            (expect (<= (* actor-hidden 100) actor-total) :to-be-truthy))))))
                    (let* ((cl-asciiquarium::*scene-palette* scene)
                           (theme (cl-asciiquarium::world-theme world))
                           (sheet (find :snow-sheet (cl-asciiquarium::world-%creatures world)
                                        :key #'cl-asciiquarium::creature-kind))
                           (role (second (assoc #\s (getf (cl-asciiquarium::creature-data sheet) :roles))))
                           (particle (cl-asciiquarium::rgb-color role theme))
                           (primary (cl-asciiquarium::rgb-color (if (eq scene :winter) :focal :tree) theme)))
                      (expect (< (visibility-luminance particle) (visibility-luminance primary)) :to-be-truthy)))))))))))

(describe "snow weather contracts"
  (it "moves actual snow downward and blizzard right at their specified intervals"
    (dolist (weather '(:snow :blizzard))
      (let* ((world (make-world :scene :winter :width 80 :height 24))
             (screen (make-screen 80 24))
             (period (if (eq weather :snow) 3 2)))
        (cl-asciiquarium::world-change-weather world weather)
        (setf (cl-asciiquarium::world-weather-at world) 10000)
        (let ((before (visibility-mask world '(:snow-sheet) screen 80 24)))
          (dotimes (tick (1- period))
            (world-advance world)
            (expect (visibility-mask world '(:snow-sheet) screen 80 24) :to-equal before))
          (world-advance world)
          (let ((after (visibility-mask world '(:snow-sheet) screen 80 24))
                (moved 0))
            (loop for y from 2 to 5 do
              (loop for x from 20 to 70 do
                (let* ((source (+ (if (eq weather :blizzard) (1- x) x)
                                  (* 80 (if (eq weather :snow) (1- y) y))))
                       (target (+ x (* 80 y))))
                  (expect (nth target after) :to-be (nth source before))
                  (when (char/= (nth source before) #\Space) (incf moved)))))
            (expect (plusp moved) :to-be-truthy))))))
  (it "uses the sheet role below the focal luminance in every theme"
    (dolist (scene '(:winter :christmas))
      (dolist (theme '(:coral :abyss :moonlight))
        (let* ((cl-asciiquarium::*color-mode* :truecolor)
               (world (make-world :scene scene :width 80 :height 24 :theme theme :daycycle-p nil)))
          (cl-asciiquarium::world-change-weather world :snow)
          (let* ((sheet (find :snow-sheet (cl-asciiquarium::world-%creatures world)
                              :key #'cl-asciiquarium::creature-kind))
                 (role (second (assoc #\s (getf (cl-asciiquarium::creature-data sheet) :roles))))
                 (cl-asciiquarium::*scene-palette* scene)
                 (particle (cl-asciiquarium::rgb-color role theme))
                 (focal (cl-asciiquarium::rgb-color (if (eq scene :winter) :focal :tree) theme)))
            (expect role :to-be (if (eq scene :winter) :snowdim :far))
            (expect (cdr (assoc #\s (cl-asciiquarium::creature-%role-styles sheet)))
                    :to-equal (cl-asciiquarium::color-style role :theme theme))
            (expect (< (visibility-luminance particle) (visibility-luminance focal)) :to-be-truthy))))))
  (it "keeps every particle frame out of tree house and cabin rectangles"
    (dolist (scene '(:winter :christmas))
      (dolist (weather '(:snow :blizzard))
       (dolist (size '((60 18) (80 24)))
        (destructuring-bind (width height) size
        (let* ((world (make-world :scene scene :width width :height height))
               (rectangles (if (eq scene :winter)
                               (if (= width 60) '((2 17 1 7)) '((2 17 3 9)))
                               (if (= width 60) '((39 49 1 10) (0 29 5 8) (11 13 5 8))
                                   '((53 63 2 11) (0 43 8 11))))))
          (cl-asciiquarium::world-change-weather world weather)
          (let* ((sheet (find :snow-sheet (cl-asciiquarium::world-%creatures world)
                              :key #'cl-asciiquarium::creature-kind))
                 (total 0))
            (loop for frame across (cl-asciiquarium::creature-%frames sheet) do
              (incf total (count #\. frame))
              (let ((rows (uiop:split-string frame :separator '(#\Newline))))
                (dolist (rectangle rectangles)
                  (destructuring-bind (left right top bottom) rectangle
                    (expect (loop for y from top to bottom sum
                              (loop for x from left to right
                                    count (char/= #\Space (char (nth y rows) x)))) :to-be 0)))))
            (expect (plusp total) :to-be-truthy))))))))
  (it "keeps blizzard fill at or below fifty percent at every story midpoint"
    (dolist (scene '(:winter :christmas))
      (dolist (size '((60 18) (80 24) (200 50)))
        (destructuring-bind (width height) size
          (loop for seed from 1 to 3 do
            (with-seeded-random-state (seed)
              (let ((world (make-world :scene scene :width width :height height))
                    (screen (make-screen width height)))
                (cl-asciiquarium::world-change-weather world :blizzard)
                (setf (cl-asciiquarium::world-weather-at world) 10000)
                (dotimes (index 6)
                  (dotimes (tick (if (zerop index) 275 550)) (world-advance world))
                  (draw-world screen world)
                  (let ((painted (count #\Space (visibility-cells screen width height) :test-not #'char=)))
                    (unless (<= (* 100 painted) (* 50 width (1- height)))
                      (error "Blizzard fill failure: ~S ~S seed ~D scene ~D fill ~,2F%%"
                             scene size seed (1+ index) (* 100.0 (/ painted (* width (1- height))))))))))))))))
