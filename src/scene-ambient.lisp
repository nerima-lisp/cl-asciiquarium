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
    (dolist (declaration declarations)
      (dolist (palette (scene-definition-palettes (scene-definition-for (world-scene world))))
        (unless (getf (cdr palette) (ambient-role declaration))
          (error "Ambient ~S: color role ~S is missing from scene ~S theme ~S"
                 (ambient-kind declaration) (ambient-role declaration) (world-scene world) (car palette)))))
    (if (or (< (world-width world) 80) (< (world-height world) 24))
        (remove-if-not #'ambient-small-p declarations)
        declarations)))

(defun restyle-ambient (world creature)
  (let ((*scene-palette* (world-scene world)))
    (%set-creature-colors creature
                          :style (color-style (ambient-role (getf (creature-data creature) :ambient))
                                              :theme (world-theme world)))))

(defun populate-ambient (world)
  (%set-world-creatures world
                        (remove-if (lambda (creature) (getf (creature-data creature) :ambient))
                                   (world-%creatures world)))
  (dolist (declaration (ambient-declarations world))
    (when (member (world-story-number world) (ambient-scenes declaration))
    (register-creature-restyler (ambient-kind declaration) #'restyle-ambient)
    (multiple-value-bind (x y) (ambient-position declaration (world-story-elapsed world)
                                                (world-width world) (world-height world))
      (%add-world-creature
       world (make-creature :world world :kind (ambient-kind declaration)
                            :frames (ambient-frames declaration) :x x :y y
                            :z (ecase (ambient-layer declaration) (:far 1) (:middle 2) (:near 3))
                            :policy :none :style (let ((*scene-palette* (world-scene world)))
                                                   (color-style (ambient-role declaration) :theme (world-theme world)))
                            :data (list :ambient declaration)))))))

(defun advance-ambient (world)
  (unless (assoc (world-scene world) *scene-ambient*)
    (return-from advance-ambient nil))
  (let ((declarations (ambient-declarations world)))
    (when declarations
      (let ((wanted (remove-if-not (lambda (ambient) (member (world-story-number world) (ambient-scenes ambient)))
                                   declarations))
            (current (remove-if-not (lambda (creature) (getf (creature-data creature) :ambient))
                                    (world-%creatures world))))
        (unless (and (= (length wanted) (length current))
                     (every (lambda (ambient) (find ambient current :key (lambda (creature) (getf (creature-data creature) :ambient)))) wanted))
          (populate-ambient world)))))
  (dolist (creature (world-%creatures world))
    (let ((ambient (getf (creature-data creature) :ambient)))
      (when ambient
        (multiple-value-bind (x y) (ambient-position ambient (world-story-elapsed world)
                                                    (world-width world) (world-height world))
          (let ((frame (if (world-calm-p world) (creature-frame-index creature)
                           (mod (floor (+ (world-story-elapsed world) (ambient-phase ambient))
                                       (ambient-period ambient))
                                (length (ambient-frames ambient))))))
            (unless (and (= x (creature-x creature)) (= y (creature-y creature))
                         (= frame (creature-frame-index creature)))
              (setf (entity-x (creature-entity creature)) x
                    (entity-y (creature-entity creature)) y
                    (creature-frame-index creature) frame)
              (incf (world-render-change-count world)))))))))
