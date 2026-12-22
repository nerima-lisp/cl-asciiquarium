(in-package #:cl-asciiquarium)

(progn
  (progn
  (defstruct scene-definition public-kinds name weather palettes ascii weather-sheet lightning gulls background draw status guest state)
  (defvar *scene-palette* :aquarium)
  (defun make-ground-palette (roles)
  (let* ((bg (getf roles :bg))
         (fg (getf roles :fg))
         (muted (getf roles :muted))
         (frame (or (getf roles :frame) (getf roles :hudbg)))
         (accent (or (getf roles :accent) (getf roles :gold)))
         (live (or (getf roles :live) (getf roles :gold)))
         (water (or (getf roles :water) muted)))
    (append roles
            (list :frame frame :hudbg frame :accent accent :live live
                  :waterline water :waterhi (or (getf roles :ice) fg)
                  :ambient (or (getf roles :ambient) bg)
                  :sand muted :sandhi fg :castle muted :castlehi fg
                  :window (or (getf roles :window) (getf roles :ember) accent)
                  :bubble fg :rock muted :rockhi fg :weed muted :weed-alt accent))))
  (defun make-ground-palettes (day dusk night)
    (loop for theme in '(:coral :abyss :moonlight)
          for colors in (list day dusk night)
          collect (cons theme (make-ground-palette colors))))
  (defun scene-palette-color (scene theme role)
    (getf (cdr (assoc theme (scene-definition-palettes (scene-definition-for scene)))) role)))
  (defparameter +scene-role-colors+
    '(:mountain (193 165 239) :cloud (145 201 244) :forest (37 222 121)
      :roof (255 107 80) :wall (242 189 130) :window (255 211 106)
      :person (255 157 69) :sakura (255 100 165) :water (0 168 198)
      :particle (83 103 121) :ground (182 217 239) :bridge (244 124 102)
      :moon (255 240 170)))
  (defparameter +land-backgrounds+ '((20 40 56) (33 27 50) (12 18 38)))
  (defun make-land-palettes (day dusk night aliases)
    (apply #'make-ground-palettes
           (loop for (muted accent) in (list day dusk night)
                 for bg in +land-backgrounds+
                 collect (let ((roles (list* :bg bg :hudbg '(37 53 71) :fg '(221 234 244)
                                             :muted muted :accent accent
                                             (loop for (role color) on +scene-role-colors+ by #'cddr
                                                   unless (member role '(:sakura :bridge))
                                                     nconc (list role color)))))
                           (append roles
                                   (loop for (alias role) on aliases by #'cddr
                                         nconc (list alias (getf roles role))))))))
  (defparameter +scene-definitions+
  (list
   (make-scene-definition :name :aquarium :weather '(:clear :rain :storm)
                          :palettes nil :ascii '+ascii-substitutions+
                          :weather-sheet 'make-weather-sheet :lightning t :gulls t
                          :background 'populate-background :draw 'populate-background
                          :status 'hud-sprite :guest 'world-spawn-random-guest)
   (make-scene-definition :name :christmas :public-kinds '(:xmas-tree :sleigh :present :hat-child :snowman :house) :weather '(:clear :snow :blizzard)
                          :palettes (make-land-palettes
                                     '((143 179 173) (255 209 102))
                                     '((127 152 171) (242 184 75))
                                     '((128 137 166) (255 209 102))
                                     '(:tree :forest :red :roof :gold :window :live :window :far :particle))
                          :ascii '+ascii-substitutions+ :weather-sheet 'make-scene-weather-sheet
                          :background 'populate-scene-background :draw 'scene-no-advance
                          :status 'hud-sprite :guest 'scene-no-guest :state :snow)
   (make-scene-definition :name :winter :public-kinds '(:frozen-lake :fisher :snowman :fox :hare :cabin) :weather '(:clear :snow :blizzard)
                          :palettes (make-land-palettes
                                     '((143 170 187) (207 240 250))
                                     '((122 143 162) (167 220 240))
                                     '((112 122 154) (198 212 238))
                                     '(:far :particle :snowdim :particle :focal :window :live :window
                                       :ice :water :waterhi :water))
                          :ascii '+ascii-substitutions+ :weather-sheet 'make-scene-weather-sheet
                          :background 'populate-scene-background :draw 'scene-no-advance
                          :status 'hud-sprite :guest 'scene-no-guest :state :snow)
   (make-scene-definition :name :sakura :public-kinds '(:sakura-tree :petal-curtain :petal-raft :duck-family :koi :lantern) :weather '(:clear :rain :storm)
                          :palettes (make-ground-palettes
                                     '(:bg (19 32 42) :hudbg (27 44 56) :fg (238 242 244) :muted (127 151 160) :water (79 163 184) :petal (244 198 214) :accent (255 127 174) :live (255 194 102) :grass (111 148 121) :wood (176 100 94))
                                     '(:bg (26 22 38) :hudbg (37 31 53) :fg (236 226 236) :muted (140 129 158) :water (116 128 186) :petal (230 178 198) :accent (247 138 171) :live (255 170 92) :grass (108 125 116) :wood (163 92 102))
                                     '(:bg (10 12 22) :hudbg (19 24 48) :fg (220 226 239) :muted (95 104 138) :water (77 98 146) :petal (199 161 187) :accent (255 158 196) :live (255 178 79) :grass (63 89 83) :wood (122 70 82)))
                          :ascii '+ascii-substitutions+ :weather-sheet 'make-weather-sheet :lightning t
                          :background 'populate-scene-background :draw 'scene-no-advance
                          :status 'hud-sprite :guest 'scene-no-guest)))
  (defun scene-definition-for (name)
    (or (find name +scene-definitions+ :key #'scene-definition-name)
        (error 'asciiquarium-invalid-argument :value name
               :expected "a scene keyword: aquarium, christmas, winter, or sakura")))
  (defun parse-scene (name)
    (scene-definition-name (scene-definition-for name)))
  (defconstant +story-scene-ticks+ 550)
  (defconstant +story-cycle-ticks+ 3300)
  (defun story-scene-number (elapsed)
    (1+ (floor (mod elapsed +story-cycle-ticks+) +story-scene-ticks+)))
  (defun story-scene-theme (elapsed)
    (nth (floor (1- (story-scene-number elapsed)) 2)
         '(:coral :abyss :moonlight)))
  (defun story-next-daypart-tick (elapsed)
    (* (1+ (floor elapsed 1100)) 1100))
  (progn (defun scene-initial-theme (theme daycycle-p) (if daycycle-p :coral theme)) (defun scene-no-advance (world) world)))