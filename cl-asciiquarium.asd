;;; This form comes FIRST, before any defsystem. ASDF binds *package* to
;;; ASDF-USER only for a file it loads itself; read any other way -- a REPL
;;; `load`, an editor evaluating the buffer, flake.nix parsing :version --
;;; the file is read in whatever package happens to be current, and an
;;; unqualified `defsystem` then fails to read at all. See
;;; PACKAGE_STANDARD.org "asd の書き方".
(in-package #:asdf-user)

(defsystem "cl-asciiquarium"
  :description "An original ASCII-art aquarium screensaver for the terminal."
  :long-description "Swimming fish, a shark, rising bubbles, swaying seaweed,
and periodic special guests (a ship that drops an anchor, a line of ducks, a
leaping dolphin, a segmented sea monster) rendered live in a terminal via
cl-tty-kit. Pause, adjust the live fish count, spawn a shark or guest on
demand, or run monochrome. Every sprite is original art authored for this
repository. SBCL only."
  :author "takeokunn <bararararatty@gmail.com>"
  :maintainer "takeokunn <bararararatty@gmail.com>"
  :license "MIT"
  :version "0.3.1"
  :homepage "https://github.com/nerima-lisp/cl-asciiquarium"
  :bug-tracker "https://github.com/nerima-lisp/cl-asciiquarium/issues"
  :source-control (:git "https://github.com/nerima-lisp/cl-asciiquarium.git")
  :depends-on ("cl-concurrent-kit" ; bounded concurrency toolkit
               "cl-tty-kit"    ; screens, sprites, entities, tick loop, raw mode, input decoding
               "cl-cli")       ; --width/--height/--seed/--fps command-line parsing
  :pathname "src"
  :serial t
  :components ((:file "package")
               (:file "conditions")
               (:file "scene")
               (:file "geometry")
               (:file "creature")
               (:file "creature-cache")
               (:file "palette")
               (:file "world")
               (:file "scene-ambient")
               (:file "vertical-line")
               (:file "art-fish-data")
               (:file "art-fish")
               (:file "art-school")
               (:file "art-brood-data")
               (:file "art-brood")
               (:file "art-shark-data")
               (:file "art-shark")
               (:file "art-decor-data")
               (:file "art-decor")
               (:file "art-zukan")
               (:file "art-guests-data")
               (:file "art-guests")
               (:file "art-vent-data")
               (:file "art-vent")
               (:file "art-submarine-data")
               (:file "art-submarine")
               (:file "art-treasure-data")
               (:file "art-treasure")
               (:file "art-octopus-data")
               (:file "art-octopus")
               (:file "bubble-data")
               (:file "bubble")
               (:file "art-food-data")
               (:file "art-food")
               (:file "spawn")
               (:file "collision")
               (:file "update")
               (:file "update-school")
               (:file "update-brood")
               (:file "update-shark")
               (:file "update-fish")
               (:file "update-anchor")
               (:file "update-vent")
               (:file "update-submarine")
               (:file "update-treasure")
               (:file "update-octopus")
               (:file "art-gull-data")
               (:file "art-gull")
               (:file "update-gull")
               (:file "art-fisher-data")
               (:file "art-fisher")
               (:file "update-fisher")
               (:file "art-weather-data")
               (:file "art-weather")
               (:file "update-weather")
               (:file "scene-snow")
               (:file "scene-winter-data")
               (:file "scene-winter")
               (:file "scene-christmas-data")
               (:file "scene-christmas")
               (:file "art-sky")
               (:file "update-food")
               (:file "input")
               (:file "render-state")
               (:file "render")
               (:file "app-zukan")
               (:file "app-snapshot")
               (:file "app")
               (:file "cli")
               (:file "scene-sakura"))
  ;; Delivers the `asciiquarium` executable via `(asdf:operate 'asdf:program-op
  ;; "cl-asciiquarium")` / `nix build`, both driven from these three keys --
  ;; see cl-weave.asd, which this follows, and flake.nix's `executable` block.
  :build-operation "program-op"
  :build-pathname "asciiquarium"
  :entry-point "cl-asciiquarium:image-entry-point"
  ;; Mandatory. Without it `asdf:test-system "cl-asciiquarium"` succeeds while
  ;; running zero tests. See PACKAGE_STANDARD.org.
  :in-order-to ((test-op (test-op "cl-asciiquarium/test"))))

;;; The test system is `cl-asciiquarium/test` (singular, slash-separated) with
;;; :pathname "t". It is NOT `cl-asciiquarium-test`.
(defsystem "cl-asciiquarium/test"
  :description "Test system for cl-asciiquarium."
  :author "takeokunn <bararararatty@gmail.com>"
  :maintainer "takeokunn <bararararatty@gmail.com>"
  :license "MIT"
  :version "0.3.1"
  :homepage "https://github.com/nerima-lisp/cl-asciiquarium"
  :bug-tracker "https://github.com/nerima-lisp/cl-asciiquarium/issues"
  :source-control (:git "https://github.com/nerima-lisp/cl-asciiquarium.git")
  ;; cl-weave is the org's test framework everywhere. Do not introduce FiveAM,
  ;; parachute, rove or prove.
  ;;
  ;; Test-only: cl-tty-kit for DECODE-INPUT (t/input-test.lisp builds
  ;; KEY-EVENTs from a plain string; see t/package.lisp). It is already the
  ;; main system's own dependency, at the same layer, so this stays within
  ;; DEPENDENCY_POLICY.org's test-only-dependency limit.
  :depends-on ("cl-asciiquarium" "cl-weave" "cl-tty-kit")
  :pathname "t"
  :serial t
  :components ((:file "package")
               (:file "helpers-world")
               (:file "ambient-test")
               (:file "signature-test")
               (:file "density-test")
               (:file "visibility-test")
               (:file "ascii-substitution-test")
               (:file "scene-test")
               (:file "scene-color-test")
               (:file "sakura-test")
               (:file "winter-test")
               (:file "christmas-test")
               (:file "conditions-test")
               (:file "geometry-test")
               (:file "palette-test")
               (:file "creature-test")
               (:file "art-fish-test")
               (:file "world-test")
               (:file "world-resize-test")
               (:file "input-test")
               (:file "collision-test")
               (:file "food-test")
               (:file "shark-test")
               (:file "school-test")
               (:file "brood-test")
               (:file "fish-behavior-test")
               (:file "spawn-test")
               (:file "render-test")
               (:file "layout-test")
               (:file "cli-test")
               (:file "app-test")
               (:file "anchor-test")
               (:file "vent-test")
               (:file "submarine-test")
               (:file "treasure-test")
               (:file "octopus-test")
               (:file "p4-integration-test")
               (:file "p3-integration-test")
               (:file "gull-test")
               (:file "fisher-test")
               (:file "weather-test")
               (:file "sky-test")
               (:file "zukan-test")
               (:file "snapshot-test")
               (:file "schedule-test")
               (:file "shared-prototype-test")
               (:file "christmas-boundary-test")
               (:file "status-test")
               (:file "sakura-boundary-test")
               (:file "winter-boundary-test"))
  :perform (test-op (op system)
             (declare (ignore op system))
             (unless (uiop:symbol-call :cl-asciiquarium/test :run-tests)
               (error "cl-asciiquarium self test suite failed."))))
