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
  (defparameter +scene-definitions+
  (list
   (make-scene-definition :name :aquarium :weather '(:clear :rain :storm)
                          :palettes nil :ascii '+ascii-substitutions+
                          :weather-sheet 'make-weather-sheet :lightning t :gulls t
                          :background 'populate-background :draw 'populate-background
                          :status 'hud-sprite :guest 'world-spawn-random-guest)
   (make-scene-definition :name :christmas :public-kinds '(:xmas-tree :sleigh :present :hat-child :snowman :house) :weather '(:clear :snow :blizzard)
                          :palettes (make-ground-palettes
                                     '(:bg (14 38 41) :hudbg (20 53 56) :fg (234 244 240) :muted (143 179 173) :ambient (40 80 78) :far (29 61 62) :tree (65 176 110) :gold (255 209 102) :red (255 107 91) :window (201 180 130))
                                     '(:bg (8 21 33) :hudbg (15 35 51) :fg (211 227 238) :muted (127 152 171) :ambient (30 58 82) :far (21 43 63) :tree (47 158 108) :gold (242 184 75) :red (232 100 92) :window (188 154 94))
                                     '(:bg (10 13 24) :hudbg (18 24 48) :fg (220 226 239) :muted (128 137 166) :ambient (40 49 82) :far (27 34 64) :tree (63 163 108) :gold (255 209 102) :red (229 83 75) :window (184 149 90)))
                          :ascii '+ascii-substitutions+ :weather-sheet 'make-scene-weather-sheet
                          :background 'populate-scene-background :draw 'scene-no-advance
                          :status 'hud-sprite :guest 'scene-no-guest :state :snow)
   (make-scene-definition :name :winter :public-kinds '(:frozen-lake :fisher :snowman :fox :hare :cabin) :weather '(:clear :snow :blizzard)
                          :palettes (make-ground-palettes
                                     '(:bg (15 34 48) :hudbg (24 50 69) :icebg (24 50 69) :fg (242 247 250) :snow (242 247 250) :muted (143 170 187) :drift (143 170 187) :snowdim (69 97 116) :far (46 71 91) :accent (207 240 250) :ice (207 240 250) :waterhi (207 240 250) :water (47 163 214) :focal (255 209 102) :fish (255 209 102) :live (255 209 102) :ember (168 132 80) :aurora (47 163 214))
                                     '(:bg (11 20 32) :hudbg (20 33 47) :icebg (20 33 47) :fg (220 230 240) :snow (220 230 240) :muted (122 143 162) :drift (122 143 162) :snowdim (60 80 98) :far (42 59 80) :accent (167 220 240) :ice (167 220 240) :waterhi (167 220 240) :water (62 156 201) :focal (242 184 75) :fish (242 184 75) :live (242 184 75) :ember (154 106 58) :aurora (62 156 201))
                                     '(:bg (10 13 24) :hudbg (19 26 48) :icebg (19 26 48) :fg (220 226 239) :snow (220 226 239) :muted (112 122 154) :drift (112 122 154) :snowdim (50 58 87) :far (34 42 69) :accent (198 212 238) :ice (198 212 238) :waterhi (198 212 238) :water (91 125 192) :focal (232 217 168) :fish (232 217 168) :live (232 217 168) :ember (138 122 80) :aurora (91 125 192)))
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