(in-package #:cl-asciiquarium/test)

(describe "seasonal status output"
  (it "preserves seeded text and masks for each scene"
    (dolist (case '((:christmas " ◆ CHRISTMAS   dusk · blizzard · story 3/6 · creatures 5 · snow 3/3 · ● playing " "BABAAAAAAAAABppnnnnpmpnnnnnnnnpmpnnnnnpnnnpmpnnnnnnnnnpnpmpnnnnpnnnpmplpnnnnnnnp")
                    (:winter " ◆ WINTER   dusk · blizzard · story 3/6 · creatures 6 · snow 3/3 · ● playing    " "BABAAAAAABppnnnnpmpnnnnnnnnpmpnnnnnpnnnpmpnnnnnnnnnpnpmpnnnnpnnnpmplpnnnnnnnpppp")
                    (:sakura " ◆ SAKURA   dusk · storm · story 3/6 · creatures 4 · ● playing                  " "BABAAAAAABppnnnnpmpnnnnnpmpnnnnnpnnnpmpnnnnnnnnnpnpmplpnnnnnnnpppppppppppppppppp")))
      (with-seeded-random-state (42)
        (let* ((scene (first case))
               (world (make-world :scene scene :width 80 :height 24)))
          (dotimes (tick 1375) (world-advance world))
          (multiple-value-bind (art mask roles)
              (funcall (cl-asciiquarium::scene-definition-status
                        (cl-asciiquarium::scene-definition-for scene)) world)
            (expect art :to-equal (second case))
            (expect mask :to-equal (third case))
            (let ((cl-asciiquarium::*scene-palette* scene))
              (expect roles :to-equal
                      (cl-asciiquarium::%resolve-roles (world-theme world)
                                                     cl-asciiquarium::+status-bar-roles+)))))))))

