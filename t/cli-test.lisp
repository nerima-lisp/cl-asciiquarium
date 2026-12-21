;;;; t/cli-test.lisp
;;;;
;;;; Flag parsing only: these tests do not invoke RUN-APP without --help or
;;;; --version because RUN takes over a real terminal in raw mode.

(in-package #:cl-asciiquarium/test)

(describe "the cl-asciiquarium app spec: flag parsing round-trips"
  (it "defaults --width, --height, --seed, and --fps to unset"
    (let ((invocation (parse-argv *app* '("asciiquarium"))))
      (with-soft-assertions
        (expect (option-value invocation :width) :to-be-falsy)
        (expect (option-value invocation :height) :to-be-falsy)
        (expect (option-value invocation :seed) :to-be-falsy)
        (expect (option-value invocation :fps) :to-be-falsy))))

  (it "parses --width and --height as integers"
    (let ((invocation (parse-argv *app* '("asciiquarium" "--width" "100" "--height" "30"))))
      (with-soft-assertions
        (expect (= (option-value invocation :width) 100) :to-be-truthy)
        (expect (= (option-value invocation :height) 30) :to-be-truthy))))

  (it "parses --seed as an integer -- the flag a reproducible run depends on"
    (let ((invocation (parse-argv *app* '("asciiquarium" "--seed" "42"))))
      (expect (= (option-value invocation :seed) 42) :to-be-truthy)))

  (it "parses --fps as an integer"
    (let ((invocation (parse-argv *app* '("asciiquarium" "--fps" "30"))))
      (expect (= (option-value invocation :fps) 30) :to-be-truthy)))

  (it "parses --theme as a declared visual choice"
    (let ((invocation (parse-argv *app* '("asciiquarium" "--theme" "coral"))))
      (expect (string= (option-value invocation :theme) "coral") :to-be-truthy)))

  (it "parses --no-daycycle as a flag, unset by default"
    (expect (option-value (parse-argv *app* '("asciiquarium")) :no-daycycle) :to-be-falsy)
    (expect (option-value (parse-argv *app* '("asciiquarium" "--no-daycycle")) :no-daycycle)
            :to-be-truthy))

  (it "accepts the --fps boundary values 1 and 60"
    (with-soft-assertions
      (expect (= (option-value (parse-argv *app* '("asciiquarium" "--fps" "1")) :fps) 1)
              :to-be-truthy)
      (expect (= (option-value (parse-argv *app* '("asciiquarium" "--fps" "60")) :fps) 60)
              :to-be-truthy)))

  (it "rejects a --fps below the 1 minimum"
    (signals cli-invalid-option-value (parse-argv *app* '("asciiquarium" "--fps" "0"))))

  (it "rejects a --fps above the 60 maximum"
    (signals cli-invalid-option-value (parse-argv *app* '("asciiquarium" "--fps" "61"))))

  (it "accepts the --max-fish boundary values 1 and 40"
    (with-soft-assertions
      (expect (option-value (parse-argv *app* '("asciiquarium" "--max-fish" "1")) :max-fish)
              :to-be 1)
      (expect (option-value (parse-argv *app* '("asciiquarium" "--max-fish" "40")) :max-fish)
              :to-be 40)))

  (it-each (("0") ("41"))
      "rejects --max-fish ~A, outside 1-40"
      (value)
    (signals cli-invalid-option-value (parse-argv *app* (list "asciiquarium" "--max-fish" value))))

  (it "defaults --no-shark and --monochrome to unset"
    (let ((invocation (parse-argv *app* '("asciiquarium"))))
      (with-soft-assertions
        (expect (option-value invocation :no-shark) :to-be-falsy)
        (expect (option-value invocation :monochrome) :to-be-falsy))))

  (it "parses --no-shark and --monochrome as flags, taking no value"
    (let ((invocation (parse-argv *app* '("asciiquarium" "--no-shark" "--monochrome"))))
      (with-soft-assertions
        (expect (option-value invocation :no-shark) :to-be-truthy)
        (expect (option-value invocation :monochrome) :to-be-truthy)))))

(describe "the cl-asciiquarium app spec: --help and --version"
  (it "exits 0 on --help without invoking the aquarium handler"
    (let ((output (with-output-to-string (out)
                    (expect (zerop (run-app *app* :argv '("asciiquarium" "--help")
                                       :stdout out))
                            :to-be-truthy))))
      (expect (search "asciiquarium" output) :to-be-truthy)))

  (it "exits 0 on --version and prints the app's name and version"
    (let ((output (with-output-to-string (out)
                    (expect (zerop (run-app *app* :argv '("asciiquarium" "--version")
                                       :stdout out))
                            :to-be-truthy))))
      (expect (search "asciiquarium" output) :to-be-truthy))))

(describe "run-handler"
  (it "uses the detected terminal dimensions and default frame interval"
    (let* ((terminal-size-symbol 'cl-asciiquarium::terminal-size)
           (run-symbol 'cl-asciiquarium:run)
           (original-terminal-size (symbol-function terminal-size-symbol))
           (original-run (symbol-function run-symbol))
           (original-color-environment (symbol-function 'cl-asciiquarium::color-environment))
           (arguments nil))
      (unwind-protect
           (progn
             (setf (symbol-function terminal-size-symbol)
                   (lambda () (values 100 40))
                   (symbol-function run-symbol)
                   (lambda (&rest received) (setf arguments received))
                   (symbol-function 'cl-asciiquarium::color-environment)
                   (lambda () (values nil "xterm-256color" nil)))
             (expect (zerop (cl-asciiquarium::run-handler
                             (parse-argv *app* '("asciiquarium"))))
                     :to-be-truthy)
             (expect (equal arguments
                            '(:scene :aquarium :width 100 :height 40 :seed nil :interval 1/20
                              :shark-enabled-p t :monochrome-p nil :theme :abyss
                              :color-mode :ansi256 :ascii-p nil
                              :fish-count 18 :max-fish 30 :calm-p nil
                              :daycycle-p t))
                     :to-be-truthy))
        (setf (symbol-function terminal-size-symbol) original-terminal-size
              (symbol-function run-symbol) original-run
              (symbol-function 'cl-asciiquarium::color-environment) original-color-environment))))

  (it "passes explicit CLI options to run instead of terminal defaults"
    (let* ((terminal-size-symbol 'cl-asciiquarium::terminal-size)
           (run-symbol 'cl-asciiquarium:run)
           (original-terminal-size (symbol-function terminal-size-symbol))
           (original-run (symbol-function run-symbol))
           (original-color-environment (symbol-function 'cl-asciiquarium::color-environment))
           (arguments nil))
      (unwind-protect
           (progn
             (setf (symbol-function terminal-size-symbol)
                   (lambda () (values 100 40))
                   (symbol-function run-symbol)
                   (lambda (&rest received) (setf arguments received))
                   (symbol-function 'cl-asciiquarium::color-environment)
                   (lambda () (values nil "xterm-256color" nil)))
             (expect (zerop (cl-asciiquarium::run-handler
                             (parse-argv *app*
                                         '("asciiquarium" "--width" "90" "--height" "30"
                                           "--seed" "42" "--fps" "25" "--no-shark"
                                           "--monochrome" "--theme" "moonlight" "--ascii"
                                           "--max-fish" "10" "--calm" "--no-daycycle"))))
                     :to-be-truthy)
             (expect (equal arguments
                            '(:scene :aquarium :width 90 :height 30 :seed 42 :interval 1/25
                              :shark-enabled-p nil :monochrome-p t :theme :moonlight
                              :color-mode :mono :ascii-p t
                              :fish-count 10 :max-fish 10 :calm-p t
                              :daycycle-p nil))
                     :to-be-truthy))
        (setf (symbol-function terminal-size-symbol) original-terminal-size
              (symbol-function run-symbol) original-run
              (symbol-function 'cl-asciiquarium::color-environment) original-color-environment)))))
(describe "CLI entry points"
  (it "uses the ASDF version when available and falls back when unavailable"
    (let* ((find-system-symbol (quote asdf:find-system))
           (original-find-system (symbol-function find-system-symbol)))
      (unwind-protect
           (progn
             (expect (string= (cl-asciiquarium::asciiquarium-version)
                              (asdf:component-version
                               (asdf:find-system "cl-asciiquarium" nil)))
                     :to-be-truthy)
             (setf (symbol-function find-system-symbol)
                   (lambda (&rest ignored)
                     (declare (ignore ignored))
                     nil))
             (expect (string= (cl-asciiquarium::asciiquarium-version) "0.0.0")
                     :to-be-truthy))
        (setf (symbol-function find-system-symbol) original-find-system))))

  (it "passes the process argv to RUN-APP and quits with its result"
    (let* ((argv-symbol (quote cl-asciiquarium::current-process-argv))
           (run-app-symbol (quote cl-asciiquarium::run-app))
           (quit-symbol (quote uiop:quit))
           (original-argv (symbol-function argv-symbol))
           (original-run-app (symbol-function run-app-symbol))
           (original-quit (symbol-function quit-symbol))
           (received-argv nil)
           (exit-code nil))
      (unwind-protect
           (progn
             (setf (symbol-function argv-symbol)
                   (lambda () (quote ("asciiquarium" "--help")))
                   (symbol-function run-app-symbol)
                   (lambda (app &key argv)
                     (declare (ignore app))
                     (setf received-argv argv)
                     23)
                   (symbol-function quit-symbol)
                   (lambda (code) (setf exit-code code)))
             (cl-asciiquarium:main)
             (with-soft-assertions
               (expect (equal received-argv (quote ("asciiquarium" "--help")))
                       :to-be-truthy)
               (expect (= exit-code 23) :to-be-truthy)))
        (setf (symbol-function argv-symbol) original-argv
              (symbol-function run-app-symbol) original-run-app
              (symbol-function quit-symbol) original-quit))))

  (it "delegates the delivered-image entry point to MAIN"
    (let* ((main-symbol (quote cl-asciiquarium:main))
           (original-main (symbol-function main-symbol))
           (called nil))
      (unwind-protect
           (progn
             (setf (symbol-function main-symbol) (lambda () (setf called t)))
             (cl-asciiquarium:image-entry-point)
             (expect called :to-be-truthy))
        (setf (symbol-function main-symbol) original-main)))))
