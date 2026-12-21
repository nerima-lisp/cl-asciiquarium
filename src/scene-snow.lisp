(in-package #:cl-asciiquarium)

(defparameter +snow-sheet-roles+ '((#\s :fg)))

(defun snow-sheet-cell (weather frame row column)
  (ecase weather
    (:snow
     (when (zerop (mod (+ (* 3 column) (* 5 (- row frame))) 37))
       (values #\* #\s)))
    (:blizzard
     (when (< (mod (+ column (* 31 row) (- frame)) 352) 32)
       (values #\* #\s)))))

(defun make-snow-weather-sheet (world)
  (let ((weather (world-weather world)))
    (when (member weather '(:snow :blizzard))
      (%make-cached-decor
       world :snow-sheet (list :snow-sheet weather (world-width world) (world-height world))
       (lambda ()
         (%weather-frames (1- (world-height world)) (world-width world)
                          (lambda (frame row column)
                            (snow-sheet-cell weather frame row column))))
       +snow-sheet-roles+ :z 2 :frame-period 1))))

(register-creature-restyler :snow-sheet #'restyle-decor)

(setf (scene-definition-weather-sheet (scene-definition-for :winter)) 'make-snow-weather-sheet
      (scene-definition-weather-sheet (scene-definition-for :christmas)) 'make-snow-weather-sheet)

(defun snow-cover-frames (world &optional rows)
  (let* ((width (world-width world))
         (height (1- (world-height world)))
         (horizon (floor height 3))
         (shore (floor (* height 3) 4))
         (rows (or rows (list (max 0 (- horizon 2)) (max 0 (1- horizon)) shore (1- height)))))
    (loop for level from 0 to 3
          collect (let ((grid (make-array (list height width) :initial-element #\Space)))
                    (dotimes (x width)
                      (dolist (row rows)
                        (let ((y (if (consp row) (first row) row)))
                          (when (and (or (atom row) (<= (second row) x (third row)))
                                     (< (mod (+ (* 7 x) (* 11 y)) 19) level))
                            (setf (aref grid y x) #\*)))))
                    (%grid-text grid)))))
(defun snow-controller (world)
  (find :snow-controller (world-%creatures world) :key #'creature-kind))

(defun populate-snow-background (world) (populate-scene-background world) (let ((controller (snow-controller world))) (if controller (%set-creature-frames controller (snow-cover-frames world)) (setf controller (make-creature :world world :kind :snow-controller :frames (snow-cover-frames world) :x 0 :y 0 :z 1 :policy :none :style (world-style world :white) :data (list :weather (world-weather world) :duration 0)))) (setf (creature-frame-index controller) (world-snow-level world)) (unless (snow-controller world) (%add-world-creature world controller))))

(defun reset-snow-clock (world weather)
  (let ((controller (snow-controller world)))
    (when controller
      (setf (getf (creature-data controller) :weather) weather
            (getf (creature-data controller) :duration) 0))))
(defun advance-snow (world)
  (let* ((controller (snow-controller world))
         (data (creature-data controller))
         (weather (world-weather world))
         (duration (if (eq weather (getf data :weather))
                       (1+ (getf data :duration))
                       1))
         (interval (ecase weather (:clear 200) (:snow 150) (:blizzard 75))))
    (setf (getf data :weather) weather
          (getf data :duration) (if (= duration interval) 0 duration))
    (when (= duration interval)
      (let ((old-level (world-snow-level world)))
        (setf (world-snow-level world)
              (if (eq weather :clear) (max 0 (1- old-level)) (min 3 (1+ old-level))))
        (unless (= old-level (world-snow-level world))
          (progn (setf (creature-frame-index controller) (world-snow-level world)) (incf (world-render-change-count world)) (world-refresh-hud world))))))
  world)

(setf (scene-definition-background (scene-definition-for :christmas)) 'populate-snow-background
      (scene-definition-draw (scene-definition-for :christmas)) 'advance-snow)
