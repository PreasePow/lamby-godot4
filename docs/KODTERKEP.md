# Kódtérkép

A `tools/terkep.py` írja, kézzel ne szerkeszd. A függvények neve után a sorszám áll: elég azt a részt megnyitni.
A fájlok szerepe részletesebben: [DOKUMENTACIO.md](DOKUMENTACIO.md).

### scripts/body_space.gd (151 sor, BodySpace < RefCounted)
Mennyi hely van a figura körül.
_init 35, sense 41, _foresee 73, _height 92, _wall 100, _is_one_way 113, is_tight 121, duck 131, rubbing 141, ahead 149

### scripts/clock_hands.gd (26 sor, ClockHands < Node3D)
Az óratorony mutatói: a játékvilág idejét mutatják.
build 10, _process 20

### scripts/dash_fx.gd (110 sor, DashFx < Node2D)
Dash látványa: utóképek, fénycsík, lökéshullám és por.
setup 25, update 33, _capture 67, _kick_dust 78, _draw 84

### scripts/day_clock.gd (81 sor, DayClock < Node)
A játékvilág órája: múlik az idő, és ezzel változik a fény, az ég és a pára.
_enter_tree 12, _process 16, running_hour 21, night 26, _dusk 31, _sun_power 35, _moon_power 39, mood_now 44

### scripts/drip_fx.gd (63 sor, DripFx < Node2D)
A vizes Lambyről lecsöpögő víz: a testéről lehulló cseppek, és a szétfröcskölő víz, amikor megrázza magát.
_ready 14, drip 20, spray 30, _physics_process 36, _draw 53

### scripts/farm_yard.gd (215 sor, FarmYard < RefCounted)
A házak mögötti élet: tyúkól, pajta, veteményes, szélmalom.
coop 15, barn 80, haystack 118, garden 128, mill 161, mill_sails 202

### scripts/follow_camera.gd (144 sor, FollowCamera < Camera2D)
A játékost követő kamera.
_ready 41, snap 49, look_at_point 66, let_go 72, closeness 77, _physics_process 81, _goal 110, _turn 117, _inside 125, _damp 138

### scripts/heal_bag.gd (31 sor, HealBag < Node)
Jelek: charges_changed, heal_applied, heal_denied
_ready 16, use_charge 20

### scripts/hen_house.gd (85 sor, HenHouse < RefCounted)
A tyúkól rendje: reggel egyenként, sorban jönnek ki a rámpán, este ugyanígy mennek be.
_init 24, at 41, length 48, join 53, may_enter 60, may_leave 66, night 72, seen_enough 83

### scripts/house_kinds.gd (486 sor, HouseKinds < RefCounted)
Házak összerakva részekből: alap, törzs, favázminta, ablakok, padlás, kiegészítő (torony, szárny, erkély...).
design 24, reach 59, smoke_spot 66, height 73, build 77, _drain 98, door_at 121, _timber 133, _pane 174, _openings 187, _door 216, _attic 221, _extra 249, _canopy 290, _shed 304, _ivy 320, _plinth 334, _long 385, _ground_floor 447, _tower 466

### scripts/idle_fidgets.gd (90 sor, IdleFidgets < RefCounted)
Mit csinál Lamby, ha egy ideje nem irányítják: játszik a fülével, megnézi a lábát, vagy elábrándozik.
update 24, _begin 42, weight 50, any_weight 54, ear_pull 59, hand 64, bow 70, look 75, roll 82, eyes_closed 87

### scripts/landscape.gd (205 sor, Landscape < RefCounted)
Térbeli talaj a pálya járható vonalából.
_init 23, rough 31, lip 36, strip 41, front 80, _sew 118, field 139, rim 168, height_at 200

### scripts/languages.gd (174 sor, Languages < RefCounted)
A játék nyelvei.
prepare 149, guess 162, choose 166

### scripts/level_room.gd (272 sor, LevelRoom < Node2D)
Egy pálya: a területe, a talaja, a platformjai (síkban) és a látványa (térben).
_ready 51, prepare 56, _with_line 75, _build 88, floor_height 93, set_raytracing 98, ground 103, platform 113, _solid 119, door_point 131, _smoke 140, sign_post 164, _notification 172, put 186, _piece 222, glass_look 233, scatter 241

### scripts/level_stage.gd (314 sor, LevelStage < Node3D)
A pálya térbeli színpada: kamera, fény, ég, és Lamby képe a térben.
_ready 75, show_rig 139, set_mood 148, _light_up 155, aim_at 180, set_quality 187, set_details 195, shade 206, has_shade 214, set_raytracing 218, _smooth_edges 226, _process 240, _show_inside 298, on_screen 312

### scripts/magic_burst.gd (197 sor, MagicBurst < Node2D)
Látványos varázslat: töltés, repülés, robbanás.
_ready 30, _physics_process 39, _steer 79, _enemies_within 92, _draw 99, _draw_charge 109, _draw_flight 139, _draw_blast 158, _draw_orb 180, _draw_lightning 187

### scripts/main_game.gd (32 sor, MainGame < Node2D)
_ready 18, start_shield 25, _on_heal_requested 30

### scripts/mountain_hut.gd (179 sor, MountainHut < RefCounted)
Menedékház, valódi hegyi házak mintájára: kőből rakott alsó szint, fölötte deszkafal, meredek tető, kis ablakok piros spalettával, terasz, és acélsodrony, ami a sziklához köti.
build 14, _ccw 85, _arch 94, _window 101, _cable 117, _yard 128, sign_text 169

### scripts/outdoor_room.gd (501 sor, OutdoorRoom < LevelRoom)
Szabadtéri pálya: füves talaj ösvénnyel, dombok, erdő, növényzet.
_prepare 40, _paint 55, _grain 60, _earth_color 65, _turf 80, _bulge 85, _ground_height 95, floor_height 100, _floor 105, _bank 113, _trail 122, _round 127, _trail_gap 139, _ground_material 153, _trail_stones 188, _meadow 204, _peaks 233, _woods 248, _card 316, _shadows 325, _grass 334, _far_grass 349, _tuft 367, _sow 372, _flowers 387, _shrubs 425, _bushes 469, _mushrooms 478, _pebbles 489

### scripts/player_controller.gd (309 sor, PlayerController < CharacterBody2D)
Futás, ugrás, úszás, guggolás, leugrás a platformról, elrugaszkodás a faltól és duplakoppos Dash.
Jelek: pushed_off_wall
_ready 66, set_move_left 75, set_move_right 81, set_move_down 88, request_jump 92, lead 99, is_led 105, is_dashing 109, is_crouching 113, is_swimming 117, is_wet 122, _depth 127, _bottom_near 131, _swim 137, wall_side 165, _touch_wall 170, _push_off_wall 178, _platform_below 189, _drop_through 197, _finish_drop 207, _set_crouch 222, _register_tap 233, _physics_process 246

### scripts/player_hud.gd (286 sor, PlayerHUD < CanvasLayer)
Jelek: move_left_changed, move_right_changed, move_down_changed, move_changed, jump_requested, attack_held_changed, attack_requested, aim_changed, slot_selected, heal_requested, act_requested
_enter_tree 44, _exit_tree 50, _ready 54, _notification 88, settings 108, _on_orientation_changed 112, _release_held_buttons 118, _update_safe_layout 125, _apply_safe_layout 140, offer 178, set_peaceful 186, say 195, bind_heal_bag 199, bind_shield_controller 215, set_health 234, set_resource 238, _set_bar_value 242, next_weapon 247, _on_charges_changed 253, _on_heal_applied 261, _on_heal_denied 265, _on_shield_started 269, _on_shield_tick 277, _on_shield_ended 283

### scripts/player_rig.gd (235 sor, PlayerRig < Node2D)
Csak látvány: fej, test, karok, lábak rugós utánlengéssel.
_ready 37, _physics_process 44, _animate_torso 78, _targets 112, _draw 132, _arm 148, _leg 153, _wool 158, _neck 174, _head 181, _draw_dust 207, _dot 217, _limb 222

### scripts/player_rig_3d.gd (1825 sor, PlayerRig3D < Node2D)
3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
_ready 217, set_quality 279, _fit_resolution 285, select_slot 299, preview_aim 304, hold_attack 312, _led 324, _charging 328, _hold_spell 334, _aim_at 349, attack 356, _build 381, _mesh_node 411, _process 422, leave_canvas 432, is_swimming 436, picture 440, view_rid 444, rest 449, stand_in 455, light_inside 466, shown_at 474, _glide 478, _physics_process 483, _feel_water 640, _feel_wet 653, _shiver 688, _feel_slope 694, _touch_wall 710, _on_pushed_off_wall 725, _wall_point 733, _hand_on_wall 744, _fit_space 753, _swing_ears 779, _ear_hold_point 839, _peek_angle 852, _limit_swing 858, _animate_dash 868, _live 881, _advance_action 924, _blade_room 950, _carry_sabre 964, _scabbard_place 980, _sabre_hand 991, _arc 1006, _place_sabre 1012, _hang_sheath 1066, _gather_body 1079, _push_ears 1102, _wall_grip 1139, _held_basis 1146, _slash_hits 1151, _slash_span 1170, _blade_at 1175, _action_hand 1183, _slash_hand 1197, _slash_angle 1216, _slash_weight 1234, _on_screen 1248, _elevation 1254, _draw_trail 1258, _build_sabre 1293, _blade_mesh 1311, _scabbard_mesh 1333, _box 1360, _targets 1371, _creep_step 1456, _creep_weight 1469, _stride 1473, _pose 1497, _swing_scarf 1569, _place_in_space 1651, _scarf_rods 1656, _pose_scarf 1669, _draw_scarf 1680, _limb_basis 1728, _joint 1735, _bend 1743, _limb 1751, _limb_mesh 1760, _between 1789, _capsule 1796, _paint 1808, _outline 1819

### scripts/rail_enemy.gd (81 sor, RailEnemy < Node2D)
Próbacélpont: sínen jár oda-vissza, reagál a találatra, majd visszatér.
_ready 23, is_alive 28, hit 32, _physics_process 41, _draw 57

### scripts/rain_gutter.gd (111 sor, RainGutter < RefCounted)
Ereszcsatorna: félkör alakú bádogvályú az eresz alatt, tölcsér, falhoz bilincselt ejtőcső, a végén könyök, alatta kőlap.
gable 14, trough 26, pipe 61, _rounded 100

### scripts/rain_view.gd (179 sor, RainView < Node3D)
Az eső látványa és hangja: dőlt csíkokban hulló cseppek, és becsapódások a földön.
_ready 42, _show 79, follow 87, muffle 133, _splash 143, _run 150, _pour 155, _trickle 167

### scripts/roof_water.gd (99 sor, RoofWater < RefCounted)
Az esővíz útja a házakon: lefut a tetőn, az ejtőcső végén kiömlik, és a földön elfolyik.
_init 22, roof 27, pour 35, _quad 77, is_empty 85, mesh 89

### scripts/room_world.gd (423 sor, RoomWorld < Node2D)
A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
Jelek: loaded
_ready 58, _load_all 72, tune 82, _tune 95, _cover 104, _uncover 115, _build_all 127, _look 163, probe 169, _exit_tree 178, enter 191, _place 211, _physics_process 219, _mind_signs 258, act 277, _near_exit 298, _outside 306, _cross 311, steer 331, _go_in 337, _on_left 359, _go_out 366, _settle 389, _process 399

### scripts/rooms/forest_room.gd (166 sor < OutdoorRoom)
Fenyves a város és a tó között.
_build 8, _ground_height 49, _sunray 54, _steps 69, _undergrowth 122

### scripts/rooms/lake_room.gd (559 sor < OutdoorRoom)
Tavas pálya: part az erdő szélén, hosszú tó úszó rönkökkel, alatta egy lefelé vezető akna, a túlsó oldalon egy hatalmas hegy, félúton menedékházzal.
_build 30, _cliff 73, _slope_at 88, _paint 95, _turf 113, _rock_color 117, _terrain 132, _bulge 173, _mountain 193, _ground_height 234, _far_lands 245, _forest 254, _ledge_flowers 266, _far_shore 280, _edging 342, _growth 362, _shaft_ledges 431, _logs 447, _perches 471, _perch_tufts 493, _water 502, set_raytracing 541, _water_part 546

### scripts/rooms/shop_room.gd (996 sor, ShopRoom < LevelRoom)
A bolt belseje.
Jelek: left
_build 100, _own_look 128, arrive 137, steer 162, offer 167, act 177, speech 191, _near 195, view 203, foot 208, shown_heading 215, stand 220, glance 225, light_on_figure 232, step 243, _free_way 286, _follow_path 300, _is_free 315, _height 323, _map 328, _cell 338, _walk_to 350, _is_clear 365, _aim 375, _process 387, _play 408, _beat_now 415, _smith_works 424, _light 443, _people 469, _shell 499, _workshop 599, _horseshoe 713, _counter 722, _goods 758, _shelf_thing 787, _bottle 813, _jar 821, _pot 829, _cheese 837, _scales 849, _box_crate 866, _sack 889, _pumpkin 898, _floor_things 909, _lamp 949, _rug 966, _diamond 994

### scripts/rooms/town_room.gd (412 sor < OutdoorRoom)
Lamby városa: békés kisváros óratoronnyal, bolttal és gyakorlótérrel, körülötte alacsony kőfal.
_build 29, _plan 68, _level 117, _slope 122, _ground_height 130, _is_free 142, _is_taken 153, _houses 164, _yards 252, _shop_front 321, _city_gate 336, _street 364

### scripts/sabre_guard.gd (166 sor, SabreGuard < RefCounted)
A szablya szilárd tárgyként viselkedik: a penge kikerüli a figura testét, a puha füleket pedig eltolja az útjából.
clear 27, add 34, settle 43, clear_ear 92, ear_free 126, _ear_rods 130, _mirror 139, _ear_depth 144, clear_point 161

### scripts/screen_iris.gd (60 sor, ScreenIris < CanvasLayer)
Az egész képernyőt eltakaró fekete, amin egy kör alakú nyílás szűkül vagy tágul.
_ready 14, close 25, open 30, is_closed 35, is_open 39, aim 44, _process 56

### scripts/shield_timer_controller.gd (91 sor, ShieldTimerController < Node)
Jelek: shield_started, shield_tick, shield_ended
start_shield 30, cancel_shield 66, _process 72, _end_shield 87

### scripts/shop_folk.gd (282 sor, ShopFolk < Node3D)
A bolt két embere: az eladónő és a férje, a dagi kovács.
_init 36, crown 42, _process 46, swing 69, _part 78, _turned 87, _apron 103, _rod 121, _face_eyes 126, be_seller 138, be_smith 194, _build_arm 251

### scripts/solid_mesh.gd (617 sor, SolidMesh < RefCounted)
Térbeli formákat gyűjt egyetlen hálóba: dobozt, csövet, sziklát, talajt.
sway 61, tri 68, _on_surface 91, cell 104, flutter 109, card 115, quad 131, face 137, beam 145, done 152, box 167, prism 182, tube 204, ball 231, rock 249, ledge 274, shrub 311, bloom 372, spruce 408, tuft 443, pane 465, shine 487, _corner 496, count 506, points 511, puff 516, mesh 522, slices 530, front 553, _picked 567, _surface 589, _arrays 601

### scripts/spruce_card.gd (101 sor, SpruceCard < RefCounted)
Távoli fenyők: fánként egy keskeny lap, rajta a részletes fa képe.
forest 27, _make 54, _card 79, _hull 96

### scripts/spruce_tree.gd (233 sor, SpruceTree < RefCounted)
Lucfenyő, az igazi fa felépítését követve: örvökben álló, közel vízszintes ágak felkunkorodó véggel és rövid, előreálló hajtásokkal, az örvök között kisebb ágak; a felső ágak a csúcs felé törnek.
look 25, leaves 36, trunk 53, tall 67, foot 72, stem 85, _plate 112, _plain_trunk 130, grow 138, _branch 184, _spray 209

### scripts/step_variety.gd (68 sor, StepVariety < RefCounted)
Nincs két egyforma futólépés: mindegyik kicsit máshová ér le, más magasra lendül, és más az üteme.
advance 38, _new_step 53, _passed 66

### scripts/thought_bubble.gd (94 sor, ThoughtBubble < Node2D)
Gondolatbuborék: Lamby arról ábrándozik, hogy simogatják a plüssét.
_ready 22, update 36, _draw 48, _pop 66, _draw_dream 71

### scripts/town_house.gd (545 sor, TownHouse < RefCounted)
A város házai: vakolt fal favázzal, meredek tető, boltíves ajtó, kis ablakok.
shell 14, chimney_span 76, chimney 89, _verge 106, tiles 115, _wash 178, _ridge 185, door 222, window 236, flower_box 268, balcony 290, clock_face 326, clock_tower 330, spire 354, _shingles 389, fence 424, wall 435, post 465, gate 479, gate_leaf 494, dummy 522, sign_text 535

### scripts/town_things.gd (315 sor, TownThings < RefCounted)
Az utca és az udvarok tárgyai: lámpa, kút, vödör, hordó, zöldséges láda, kaptár, virágok.
lamp 16, barrel 52, bucket 62, _same 95, well 103, _well_roof 152, crate 171, _goods 215, geranium 248, hive 265, apiary 293

### scripts/turning_part.gd (13 sor, TurningPart < MeshInstance3D)
Lassan forgó alkatrész, például a szélmalom vitorlája.
_process 9

### scripts/washing_line.gd (357 sor, WashingLine < Node3D)
Ruhaszárító igazi fizikával: a kötél és a ruhák pontokból állnak, amiket a gravitáció húz és a szél fúj, és a hosszuk tartja össze őket (Verlet-lépés, utána távolsági kényszerek).
build 63, _room 112, _hang 117, _point 156, _bend 162, _tie 168, poles 175, _exit_tree 185, _wait 189, _process 195, _advance 220, _topology 290, _weave 314, _show 354

### scripts/water_fx.gd (103 sor, WaterFx < Node2D)
Buborékok a víz alatt, csobbanás és gyűrűk a felszínen, és ezek hangja.
_ready 16, _physics_process 20, _paddle 72, _splash 86, _draw 92

### scripts/water_sound.gd (59 sor, WaterSound < Node)
A víz hangjai: zúgás, amíg a feje a víz alatt van, csobbanás beugráskor, zubogás kiugráskor, karcsapás.
_ready 18, enter 27, leave 32, stroke 36, dive 41, _play 55

### scripts/water_zone.gd (22 sor, WaterZone < RefCounted)
Egy tó vagy medence a pályán: hol van benne víz, és hol a felszíne.
_init 9, depth 15

### scripts/weather.gd (62 sor, Weather < Node)
Az időjárás: mikor esik, mennyire vizes a talaj, és mekkora a szél.
_enter_tree 28, _process 33, wind_at 52, blow 57

### scripts/wood_sign.gd (196 sor, WoodSign < RefCounted)
Mesebeli útjelző: rönk oszlop, rajta vastag, domború deszkák kiemelkedő betűkkel, az oszlopon kötéltekercs.
build 14, _post 36, _plank 51, _letters 129, _nails 177, _winding 184

### scripts/yard_hen.gd (269 sor, YardHen < Node3D)
Kapirgáló tyúk: sétál, csipeget, néha kotkodácsol, és arrébb szalad, ha Lamby a közelébe fut.
build 44, _enter_tree 80, _settle 84, inside 103, _say 108, _process 120, _night 168, _follow 199, _idle 210, _face 214, _walk 220, _roam 233
