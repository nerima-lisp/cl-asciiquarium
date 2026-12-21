(in-package #:cl-asciiquarium)

(defstruct (ambient (:constructor %make-ambient))
  kind layer path speed period phase scenes role frames x y amplitude small-p)

(defun make-ambient (&key kind layer path (speed 1) period (phase 0)
                          (scenes '(1 2 3 4 5 6)) role frames
                          (x 0) (y 0) (amplitude 1) small-p)
  (unless (and (keywordp kind) (uiop:string-prefix-p "AMBIENT-" (symbol-name kind))
               (member layer '(:far :middle :near))
               (member path '(:one-way :round-trip :sine :arc :frames))
               (realp speed) (integerp period) (plusp period)
               (integerp phase) (every (lambda (scene) (member scene '(1 2 3 4 5 6))) scenes)
               (member role '(:muted :far :snowdim)) (consp frames)
               (every #'stringp frames) (realp x) (realp y)
               (realp amplitude) (not (minusp amplitude)))
    (error "Invalid ambient declaration: ~S" kind))
  (%make-ambient :kind kind :layer layer :path path :speed speed :period period
                 :phase phase :scenes scenes :role role :frames frames
                 :x x :y y :amplitude amplitude :small-p small-p))

(defvar *scene-ambient* nil)

(defun ambient-position (ambient tick width height)
  (let* ((period (ambient-period ambient))
         (phase (mod (+ tick (ambient-phase ambient)) period))
         (fraction (/ phase period))
         (distance (* (ambient-speed ambient) period 1/20))
         (wave (sin (* 2 pi fraction)))
         (triangle (- 1 (abs (- (* 2 fraction) 1))))
         (x (ambient-x ambient))
         (y (ambient-y ambient)))
    (multiple-value-bind (dx dy)
        (ecase (ambient-path ambient)
          (:one-way (values (* distance fraction) 0))
          (:round-trip (values (* distance triangle) 0))
          (:sine (values (* distance triangle) (* (ambient-amplitude ambient) wave)))
          (:arc (values (* distance fraction) (* (- (ambient-amplitude ambient)) 4 fraction (- 1 fraction))))
          (:frames (values 0 0)))
      (values (max 0 (min (1- width) (round (+ x dx))))
              (max 0 (min (- height 2) (round (+ y dy))))))))

(defun ambient-declarations (world)
  (let ((declarations (cdr (assoc (world-scene world) *scene-ambient*))))
    (if (or (< (world-width world) 80) (< (world-height world) 24))
        (remove-if-not #'ambient-small-p declarations)
        declarations)))

(defun populate-ambient (world)
  (dolist (declaration (ambient-declarations world))
    (multiple-value-bind (x y) (ambient-position declaration (world-story-elapsed world)
                                                (world-width world) (world-height world))
      (%add-world-creature
       world (make-creature :world world :kind (ambient-kind declaration)
                            :frames (ambient-frames declaration) :x x :y y
                            :z (ecase (ambient-layer declaration) (:far 1) (:middle 2) (:near 3))
                            :policy :none :style (world-style world (ambient-role declaration))
                            :data (list :ambient declaration))))))

(defun advance-ambient (world)
  (dolist (creature (world-%creatures world))
    (let ((ambient (getf (creature-data creature) :ambient)))
      (when ambient
        (multiple-value-bind (x y) (ambient-position ambient (world-story-elapsed world)
                                                    (world-width world) (world-height world))
          (setf (entity-x (creature-entity creature)) x
                (entity-y (creature-entity creature)) y))))))
