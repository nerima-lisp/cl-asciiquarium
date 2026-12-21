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

