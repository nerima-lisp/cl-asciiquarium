(in-package #:cl-asciiquarium/test)

(progn
  (defun check-scene-ascii-form (form path)
    (labels ((check-character (character)
               (when (and (>= (char-code character) 128)
                          (not (assoc character cl-asciiquarium::+ascii-substitutions+)))
                 (error "Unmapped character ~S in ~A" character path)))
             (walk (item)
               (typecase item
                 (string (map nil #'check-character item))
                 (character (check-character item))
                 (cons (walk (car item)) (walk (cdr item)))
                 (vector (map nil #'walk item)))))
      (walk form)))
  (describe "scene ASCII substitutions"
    (it "maps every non-ASCII character in seasonal scene source data"
      (let ((paths (remove-if-not (lambda (path) (uiop:string-prefix-p "scene-" (pathname-name path))) (uiop:directory-files (asdf:system-relative-pathname "cl-asciiquarium" "src/") "*.lisp"))))
        (unless paths (error "No seasonal scene source files found"))
        (dolist (path paths)
          (with-open-file (stream path :external-format :utf-8)
            (let ((*read-eval* nil) (*package* (find-package :cl-asciiquarium))
                  (end (gensym)))
              (loop for form = (read stream nil end)
                    until (eq form end)
                    do (check-scene-ascii-form form path)))))))))

