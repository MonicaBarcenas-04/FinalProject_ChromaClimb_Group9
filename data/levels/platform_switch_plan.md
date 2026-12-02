# Platform Switching Plan

Coordinates are platform centers in world pixels. Floor 2 values were recorded from its unchanged data before this implementation. Floor 2 beat length is 3.2 s; warning lead is 1.0 s.

## Floor 2 Baseline (39 Route Platforms)

| ID | Center (x, y) | Color at beat 0 | Changes color | Phase sequence |
|---|---:|---|:---:|---|
| route_3 | (800.0, 888) | red | no | red |
| route_5 | (1120.0, 760) | red | no | red |
| route_7 | (800.0, 632) | red | no | red |
| route_9 | (1120.0, 504) | yellow | no | yellow |
| route_11 | (800.0, 376) | yellow | no | yellow -> yellow -> yellow |
| route_13 | (1120.0, 248) | yellow | yes | yellow -> yellow -> blue |
| route_15 | (960, 120) | brass | no | brass |
| route_17 | (800.0, -8) | blue | yes | blue -> blue -> red |
| route_19 | (1120.0, -136) | red | no | red -> red -> red |
| route_21 | (800.0, -264) | red | yes | red -> red -> yellow |
| route_23 | (1120.0, -392) | yellow | yes | yellow -> yellow -> blue |
| route_25 | (800.0, -520) | yellow | yes | yellow -> blue -> blue |
| route_27 | (1120.0, -648) | brass | no | brass |
| route_29 | (960, -776) | blue | yes | blue -> red -> red |
| route_31 | (800.0, -904) | red | yes | red -> red -> yellow |
| route_33 | (1120.0, -1032) | red | yes | red -> yellow -> yellow |
| route_35 | (800.0, -1160) | yellow | yes | yellow -> yellow -> blue |
| route_37 | (1120.0, -1288) | yellow | yes | yellow -> blue -> blue |
| route_39 | (800.0, -1416) | brass | no | brass |
| route_41 | (1120.0, -1544) | blue | yes | blue -> red -> red |
| route_43 | (960, -1672) | red | yes | red -> red -> yellow |
| route_45 | (800.0, -1800) | red | yes | red -> yellow -> yellow |
| route_47 | (1120.0, -1928) | yellow | yes | yellow -> yellow -> blue |
| route_49 | (800.0, -2056) | yellow | yes | yellow -> blue -> blue |
| route_51 | (1120.0, -2184) | brass | no | brass |
| route_53 | (800.0, -2312) | blue | yes | blue -> red -> red |
| route_55 | (1120.0, -2440) | red | yes | red -> red -> yellow |
| route_57 | (960, -2568) | red | yes | red -> yellow -> yellow |
| route_59 | (800.0, -2696) | yellow | yes | yellow -> yellow -> blue |
| route_61 | (1120.0, -2824) | yellow | yes | yellow -> blue -> blue |
| route_63 | (800.0, -2952) | brass | no | brass |
| route_65 | (1120.0, -3080) | blue | yes | blue -> red -> red |
| route_67 | (800.0, -3208) | red | yes | red -> red -> yellow |
| route_69 | (1120.0, -3336) | red | yes | red -> yellow -> yellow |
| route_71 | (960, -3464) | yellow | yes | yellow -> yellow -> blue |
| route_73 | (800.0, -3592) | yellow | yes | yellow -> blue -> blue |
| route_75 | (1120.0, -3720) | brass | no | brass |
| route_77 | (800.0, -3848) | blue | yes | blue -> red -> red |
| route_79 | (1120.0, -3976) | red | no | red -> red -> red |
| MainPlatform | (960, 1032) | brass | no | neutral |
| FinishPlatform | (960, -4040) | brass | no | neutral |

## Gallery of Glass (floor_3)

Phase beat: 1.4 s. Each configured color is held at least 3 s. Switchers: 5.

| ID | Center (x, y) | Switches | Phase offset (beats) | Fixed color / color sequence |
|---|---:|:---:|---:|---|
| route_3 | (960, 964) | no | 0 | brass |
| route_5 | (1152, 760) | no | 0 | green |
| route_7 | (768, 632) | no | 0 | purple |
| route_9 | (1152, 504) | no | 0 | orange |
| route_11 | (768, 376) | no | 0 | red |
| route_13 | (1152, 248) | no | 0 | blue |
| route_15 | (768, 120) | no | 0 | brass |
| route_17 | (768, -8) | yes | 0 | orange -> green -> purple |
| route_19 | (1152, -136) | no | 0 | green |
| route_21 | (768, -264) | no | 0 | purple |
| route_23 | (1152, -392) | no | 0 | orange |
| route_25 | (768, -520) | no | 0 | red |
| route_27 | (1152, -648) | no | 0 | brass |
| route_29 | (768, -776) | no | 0 | green |
| route_31 | (768, -904) | yes | 3 | orange -> green -> purple |
| route_33 | (1152, -1032) | no | 0 | green |
| route_35 | (768, -1160) | no | 0 | purple |
| route_37 | (1152, -1288) | no | 0 | orange |
| route_39 | (768, -1416) | no | 0 | brass |
| route_41 | (1152, -1544) | no | 0 | blue |
| route_43 | (768, -1672) | no | 0 | green |
| route_45 | (768, -1800) | yes | 6 | orange -> green -> purple |
| route_47 | (1152, -1928) | no | 0 | green |
| route_49 | (768, -2056) | no | 0 | purple |
| route_51 | (1152, -2184) | no | 0 | brass |
| route_53 | (768, -2312) | no | 0 | red |
| route_55 | (1152, -2440) | no | 0 | blue |
| route_57 | (768, -2568) | no | 0 | green |
| route_59 | (768, -2696) | yes | 0 | orange -> green -> purple |
| route_61 | (1152, -2824) | no | 0 | green |
| route_63 | (768, -2952) | no | 0 | brass |
| route_65 | (1152, -3080) | no | 0 | orange |
| route_67 | (768, -3208) | no | 0 | red |
| route_69 | (1152, -3336) | no | 0 | blue |
| route_71 | (768, -3464) | no | 0 | green |
| route_73 | (768, -3592) | yes | 3 | orange -> green -> purple |
| route_75 | (1152, -3720) | no | 0 | brass |
| route_77 | (768, -3848) | no | 0 | purple |
| route_79 | (1152, -3976) | no | 0 | orange |
| route_81 | (768, -4104) | no | 0 | red |
| route_83 | (1152, -4232) | no | 0 | blue |
| route_85 | (768, -4360) | no | 0 | green |
| route_87 | (768, -4488) | no | 0 | brass |
| route_89 | (1152, -4616) | no | 0 | green |
| route_91 | (768, -4744) | no | 0 | purple |
| route_93 | (1152, -4872) | no | 0 | orange |
| route_95 | (768, -5000) | no | 0 | red |
| route_97 | (1152, -5128) | no | 0 | blue |
| route_99 | (768, -5256) | no | 0 | brass |
| FinishPlatform | (960, -5320) | no | 0 | brass |

## Chime Chamber (floor_4)

Phase beat: 1.2 s. Each configured color is held at least 3 s. Switchers: 4.

| ID | Center (x, y) | Switches | Phase offset (beats) | Fixed color / color sequence |
|---|---:|:---:|---:|---|
| route_3 | (896, 888) | no | 0 | brass |
| route_5 | (1280, 760) | no | 0 | blue |
| route_7 | (832, 632) | no | 0 | red |
| route_9 | (1152, 504) | no | 0 | yellow |
| route_11 | (832, 376) | no | 0 | blue |
| route_13 | (1216, 248) | no | 0 | red |
| route_15 | (896, 120) | no | 0 | brass |
| route_17 | (896, -8) | yes | 0 | yellow -> blue -> red |
| route_19 | (1280, -136) | no | 0 | blue |
| route_21 | (832, -264) | no | 0 | red |
| route_23 | (1152, -392) | no | 0 | yellow |
| route_25 | (832, -520) | no | 0 | blue |
| route_27 | (1216, -648) | no | 0 | brass |
| route_29 | (896, -776) | no | 0 | blue |
| route_31 | (896, -904) | no | 0 | yellow |
| route_33 | (1280, -1032) | no | 0 | blue |
| route_35 | (832, -1160) | no | 0 | red |
| route_37 | (1152, -1288) | no | 0 | yellow |
| route_39 | (832, -1416) | no | 0 | brass |
| route_41 | (1216, -1544) | no | 0 | red |
| route_43 | (896, -1672) | no | 0 | blue |
| route_45 | (896, -1800) | no | 0 | yellow |
| route_47 | (1280, -1928) | no | 0 | blue |
| route_49 | (832, -2056) | no | 0 | red |
| route_51 | (1152, -2184) | no | 0 | brass |
| route_53 | (832, -2312) | no | 0 | blue |
| route_55 | (1216, -2440) | no | 0 | red |
| route_57 | (896, -2568) | no | 0 | blue |
| route_59 | (896, -2696) | yes | 3 | yellow -> blue -> red |
| route_61 | (1280, -2824) | no | 0 | blue |
| route_63 | (832, -2952) | no | 0 | brass |
| route_65 | (1152, -3080) | no | 0 | yellow |
| route_67 | (832, -3208) | no | 0 | blue |
| route_69 | (1216, -3336) | no | 0 | red |
| route_71 | (896, -3464) | no | 0 | blue |
| route_73 | (896, -3592) | yes | 6 | yellow -> blue -> red |
| route_75 | (1280, -3720) | no | 0 | brass |
| route_77 | (832, -3848) | no | 0 | red |
| route_79 | (1152, -3976) | no | 0 | yellow |
| route_81 | (832, -4104) | no | 0 | blue |
| route_83 | (1216, -4232) | no | 0 | red |
| route_85 | (896, -4360) | no | 0 | blue |
| route_87 | (896, -4488) | no | 0 | brass |
| route_89 | (1280, -4616) | no | 0 | blue |
| route_91 | (832, -4744) | no | 0 | red |
| route_93 | (1152, -4872) | no | 0 | yellow |
| route_95 | (832, -5000) | no | 0 | blue |
| route_97 | (1216, -5128) | no | 0 | red |
| route_99 | (896, -5256) | no | 0 | brass |
| route_101 | (896, -5384) | no | 0 | yellow |
| route_103 | (1280, -5512) | yes | 0 | blue -> red -> yellow |
| route_105 | (832, -5640) | no | 0 | red |
| route_107 | (1152, -5768) | no | 0 | yellow |
| route_109 | (832, -5896) | no | 0 | blue |
| FinishPlatform | (1056, -5960) | no | 0 | brass |

## The Apex Dial (floor_5)

Phase beat: 1.0 s. Each configured color is held at least 3 s. Switchers: 8.

| ID | Center (x, y) | Switches | Phase offset (beats) | Fixed color / color sequence |
|---|---:|:---:|---:|---|
| route_5 | (832, 760) | no | 0 | red |
| route_7 | (1216, 632) | no | 0 | blue |
| route_9 | (896, 504) | no | 0 | yellow |
| route_11 | (1216, 376) | no | 0 | orange |
| route_13 | (832, 248) | no | 0 | purple |
| route_15 | (1152, 120) | no | 0 | green |
| route_17 | (896, -8) | no | 0 | brass |
| route_19 | (1280, -136) | no | 0 | red |
| route_21 | (832, -264) | no | 0 | red |
| route_23 | (1216, -392) | no | 0 | blue |
| route_25 | (896, -520) | no | 0 | yellow |
| route_27 | (1216, -648) | yes | 0 | orange -> purple -> green |
| route_29 | (832, -776) | no | 0 | brass |
| route_31 | (1152, -904) | no | 0 | green |
| route_33 | (896, -1032) | no | 0 | blue |
| route_35 | (1280, -1160) | no | 0 | red |
| route_37 | (832, -1288) | no | 0 | red |
| route_39 | (1216, -1416) | yes | 3 | blue -> yellow -> orange |
| route_41 | (896, -1544) | no | 0 | brass |
| route_43 | (1216, -1672) | no | 0 | orange |
| route_45 | (832, -1800) | no | 0 | purple |
| route_47 | (1152, -1928) | no | 0 | green |
| route_49 | (896, -2056) | no | 0 | blue |
| route_51 | (1280, -2184) | no | 0 | red |
| route_53 | (832, -2312) | no | 0 | brass |
| route_55 | (1216, -2440) | yes | 6 | blue -> yellow -> orange |
| route_57 | (896, -2568) | no | 0 | yellow |
| route_59 | (1216, -2696) | no | 0 | orange |
| route_61 | (832, -2824) | no | 0 | purple |
| route_63 | (1152, -2952) | no | 0 | green |
| route_65 | (896, -3080) | no | 0 | brass |
| route_67 | (1280, -3208) | yes | 0 | red -> red -> blue |
| route_69 | (832, -3336) | no | 0 | red |
| route_71 | (1216, -3464) | no | 0 | blue |
| route_73 | (896, -3592) | no | 0 | yellow |
| route_75 | (1216, -3720) | no | 0 | orange |
| route_77 | (832, -3848) | no | 0 | brass |
| route_79 | (1152, -3976) | no | 0 | green |
| route_81 | (896, -4104) | yes | 3 | blue -> red -> red |
| route_83 | (1280, -4232) | no | 0 | red |
| route_85 | (832, -4360) | no | 0 | red |
| route_87 | (1216, -4488) | no | 0 | blue |
| route_89 | (896, -4616) | no | 0 | brass |
| route_91 | (1216, -4744) | yes | 6 | orange -> purple -> green |
| route_93 | (832, -4872) | no | 0 | purple |
| route_95 | (1152, -5000) | no | 0 | green |
| route_97 | (896, -5128) | no | 0 | blue |
| route_99 | (1280, -5256) | no | 0 | red |
| route_101 | (832, -5384) | no | 0 | brass |
| route_103 | (1216, -5512) | yes | 0 | blue -> yellow -> orange |
| route_105 | (896, -5640) | no | 0 | yellow |
| route_107 | (1216, -5768) | no | 0 | orange |
| route_109 | (832, -5896) | no | 0 | purple |
| route_111 | (1152, -6024) | no | 0 | green |
| route_113 | (896, -6152) | no | 0 | brass |
| route_115 | (1280, -6280) | yes | 3 | red -> red -> blue |
| route_117 | (832, -6408) | no | 0 | red |
| route_119 | (1216, -6536) | no | 0 | blue |
| FinishPlatform | (1056, -6600) | no | 0 | brass |
