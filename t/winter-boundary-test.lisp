(in-package #:cl-asciiquarium/test)

(describe "winter animal exits"
  (it "removes the hare and fox from the screen after their paths finish"
    (dolist (size '((60 18) (80 24) (200 50)))
      (destructuring-bind (width height) size
        (let ((world (make-world :scene :winter :width width :height height)))
          (dolist (case '((:hare 550) (:fox 1650)))
            (let ((animal (find (first case) (cl-asciiquarium::world-%creatures world)
                                :key #'cl-asciiquarium::creature-kind)))
              (setf (cl-asciiquarium::world-tick world) (+ (second case) 494))
              (cl-asciiquarium::advance-winter world)
              (expect (signature-visible-p animal width height) :to-be-truthy)
              (dolist (phase '(495 549))
                (setf (cl-asciiquarium::world-tick world) (+ (second case) phase))
                (cl-asciiquarium::advance-winter world)
                (expect (signature-visible-p animal width height) :to-be-falsy)))))))))

