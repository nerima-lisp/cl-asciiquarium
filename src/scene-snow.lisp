(in-package #:cl-asciiquarium)

(defparameter +snow-sheet-roles+ '((#\s :far)))

(defun snow-sheet-cell (weather frame row column)
  (ecase weather
    (:snow
     (when (zerop (mod (+ column (* 23 (- row frame))) 64))
       (values #\. #\s)))
    (:blizzard
     (when (< (mod (+ column (* 23 row) (- frame)) 40) 2)
       (values #\. #\s)))))

(defun snow-masked-p (world row column)
  (let ((width (world-width world)) (height (world-height world)))
    (ecase (world-scene world)
      (:christmas
       (or (and (<= (floor (* 53 width) 80) column (+ (floor (* 53 width) 80) 10))
                (<= (floor (* 2 (1- height)) 23) row (+ (floor (* 2 (1- height)) 23) 9)))
           (and (< width 80)
                (<= (floor (* width 11) 60) column (+ (floor (* width 11) 60) 2))
                (<= (floor (* (1- height) 5) 17) row (+ (floor (* (1- height) 5) 17) 3)))
           (loop for x in (if (< width 80) '(0 19) '(0 14 28))
                 thereis (and (<= (floor (* x width) 80) column (+ (floor (* x width) 80) 15))
                              (<= (floor (* 8 (1- height)) 23) row (+ (floor (* 8 (1- height)) 23) 3))))))
      (:winter
       (or (and (<= 2 column 17) (<= (max 0 (- (floor height 3) 5)) row (+ (floor height 3) 1)))
           (and (= row (floor height 2)) (= column (floor (* width 3) 5))))))))

(defun snow-weather-frames (world weather)
  (let ((frames nil) (masks nil)
        (height (1- (world-height world))) (width (world-width world))
        (period (if (eq weather :snow) 64 40)))
    (let* ((phases (* period (if (world-calm-p world) 2 1)))
           (base-height (if (eq weather :snow) phases height))
           (base-width (if (eq weather :snow) width phases))
           (base (make-array (list base-height base-width) :initial-element #\Space)))
      (dotimes (row base-height)
        (dotimes (column base-width)
          (when (or (not (world-calm-p world))
                    (< (mod (+ column (* 23 row)) (* 2 period)) period))
            (let ((character (snow-sheet-cell weather 0 row column)))
              (when character (setf (aref base row column) character))))))
      (dotimes (phase phases)
        (let ((art (make-array (list height width) :initial-element #\Space))
              (mask (make-array (list height width) :initial-element #\Space)))
          (dotimes (row height)
            (dotimes (column width)
              (unless (snow-masked-p world row column)
                (let ((character (if (eq weather :snow)
                                     (aref base (mod (- row phase) phases) column)
                                     (aref base row (mod (- column phase) phases)))))
                  (unless (char= character #\Space)
                    (setf (aref art row column) character (aref mask row column) #\s))))))
          (push (%grid-text art) frames)
          (push (%grid-text mask) masks))))
    (values (nreverse frames) (nreverse masks))))

(defun make-snow-weather-sheet (world)
  (let ((weather (world-weather world)))
    (when (member weather '(:snow :blizzard))
      (%make-cached-decor
       world :snow-sheet (list :snow-sheet weather (world-width world) (world-height world) (world-calm-p world))
       (lambda () (snow-weather-frames world weather))
       (if (eq (world-scene world) :winter) '((#\s :snowdim)) +snow-sheet-roles+)
       :z 1 :frame-period (* (if (world-calm-p world) 2 1)
                                                (if (eq weather :snow) 3 2))))))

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

(defun snow-cover-style (world)
  (let ((*scene-palette* (world-scene world)))
    (color-style :particle :theme (world-theme world))))

(register-creature-restyler
 :snow-controller
 (lambda (world creature)
   (%set-creature-colors creature :style (snow-cover-style world))))

(defun populate-snow-background (world) (populate-scene-background world) (let ((controller (snow-controller world))) (if controller (%set-creature-frames controller (snow-cover-frames world)) (setf controller (make-creature :world world :kind :snow-controller :frames (snow-cover-frames world) :x 0 :y 0 :z 1 :policy :none :style (snow-cover-style world) :data (list :weather (world-weather world) :duration 0)))) (setf (creature-frame-index controller) (world-snow-level world)) (unless (snow-controller world) (%add-world-creature world controller))))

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
