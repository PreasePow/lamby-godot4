# Kódtérkép

A `tools/terkep.py` írja, kézzel ne szerkeszd. A függvények neve után a sorszám áll: elég azt a részt megnyitni.
A fájlok szerepe részletesebben: [DOKUMENTACIO.md](DOKUMENTACIO.md).

### scripts/body_space.gd (151 sor, BodySpace < RefCounted)
Mennyi hely van a figura körül.
_init 35, sense 41, _foresee 73, _height 92, _wall 100, _is_one_way 113, is_tight 121, duck 131, rubbing 141, ahead 149

### scripts/clock_hands.gd (26 sor, ClockHands < Node3D)
Az óratorony mutatói: a játékvilág idejét mutatják.
build 10, _process 20

### scripts/contact_shadow.gd (20 sor, ContactShadow < MeshInstance3D)
Egy mozgó figura árnyéka a földön.
under 7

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

### scripts/follow_camera.gd (146 sor, FollowCamera < Camera2D)
A játékost követő kamera.
_ready 41, snap 49, look_at_point 66, let_go 74, closeness 79, _physics_process 83, _goal 112, _turn 119, _inside 127, _damp 140

### scripts/forest_things.gd (197 sor, ForestThings < RefCounted)
Az erdő tárgyai: sziklatömbök, letörések, kidőlt fák gyökértányérral, tuskók, holt fa, farakás.
boulder 15, crag 58, trunk 84, uprooted 103, stump 148, snag 163, woodpile 183

### scripts/heal_bag.gd (31 sor, HealBag < Node)
Jelek: charges_changed, heal_applied, heal_denied
_ready 16, use_charge 20

### scripts/hen_house.gd (85 sor, HenHouse < RefCounted)
A tyúkól rendje: reggel egyenként, sorban jönnek ki a rámpán, este ugyanígy mennek be.
_init 24, at 41, length 48, join 53, may_enter 60, may_leave 66, night 72, seen_enough 83

### scripts/hill_walk.gd (74 sor, HillWalk < RefCounted)
Futás egy ösvényen a játék síkjából a mélybe (vagy onnan vissza): hol tart, milyen gyorsan, és merre néz.
_init 17, step 45, _length 54, at 59, heading 65, left 72

### scripts/house_kinds.gd (489 sor, HouseKinds < RefCounted)
Házak összerakva részekből: alap, törzs, favázminta, ablakok, padlás, kiegészítő (torony, szárny, erkély...).
design 24, reach 59, smoke_spot 66, height 73, build 77, _drain 98, door_at 121, _timber 133, _pane 174, _openings 187, _door 216, _attic 221, _extra 249, _canopy 290, _shed 304, _ivy 320, _plinth 334, _long 385, _ground_floor 450, _tower 469

### scripts/idle_fidgets.gd (90 sor, IdleFidgets < RefCounted)
Mit csinál Lamby, ha egy ideje nem irányítják: játszik a fülével, megnézi a lábát, vagy elábrándozik.
update 24, _begin 42, weight 50, any_weight 54, ear_pull 59, hand 64, bow 70, look 75, roll 82, eyes_closed 87

### scripts/landscape.gd (205 sor, Landscape < RefCounted)
Térbeli talaj a pálya járható vonalából.
_init 23, rough 31, lip 36, strip 41, front 80, _sew 118, field 139, rim 168, height_at 200

### scripts/languages.gd (240 sor, Languages < RefCounted)
A játék nyelvei.
prepare 215, guess 228, choose 232

### scripts/level_room.gd (293 sor, LevelRoom < Node2D)
Egy pálya: a területe, a talaja, a platformjai (síkban) és a látványa (térben).
_ready 56, prepare 61, _with_line 80, _build 93, floor_height 98, set_raytracing 103, ground 108, platform 118, _solid 124, door_point 136, _smoke 145, sign_post 169, _notification 177, put 194, _piece 230, _flat 241, glass_look 248, scatter 256

### scripts/level_stage.gd (323 sor, LevelStage < Node3D)
A pálya térbeli színpada: kamera, fény, ég, és Lamby képe a térben.
_ready 84, show_rig 149, set_mood 158, _light_up 165, aim_at 190, set_quality 197, set_details 205, shade 214, has_shade 218, set_raytracing 222, _smooth_edges 230, _process 244, _show_inside 307, on_screen 321

### scripts/magic_burst.gd (197 sor, MagicBurst < Node2D)
Látványos varázslat: töltés, repülés, robbanás.
_ready 30, _physics_process 39, _steer 79, _enemies_within 92, _draw 99, _draw_charge 109, _draw_flight 139, _draw_blast 158, _draw_orb 180, _draw_lightning 187

### scripts/main_game.gd (32 sor, MainGame < Node2D)
_ready 18, start_shield 25, _on_heal_requested 30

### scripts/mole_man.gd (510 sor, MoleMan < ShopFolk)
A vakondember: zömök kőműves sárga sisakban, láthatósági mellényben, a bontócsákányára támaszkodva.
stand 73, play 93, _process 98, _pose 126, _aim 216, _reach 223, _bone 242, _show 251, _loft 260, _legs 273, _body 288, _vest 318, _build_head 344, _helmet 392, _arm 439, _pickaxe 486

### scripts/mountain_hut.gd (183 sor, MountainHut < RefCounted)
Menedékház, valódi hegyi házak mintájára: kőből rakott alsó szint, fölötte deszkafal, meredek tető, kis ablakok piros spalettával, terasz, és acélsodrony, ami a sziklához köti.
build 14, _ccw 89, _arch 98, _window 105, _cable 121, _yard 132, sign_text 173

### scripts/outdoor_room.gd (500 sor, OutdoorRoom < LevelRoom)
Szabadtéri pálya: füves talaj ösvénnyel, dombok, erdő, növényzet.
_prepare 40, _paint 55, _grain 60, _earth_color 65, _turf 80, _bulge 85, _ground_height 95, floor_height 100, _floor 105, _bank 113, _trail 122, _round 127, _trail_gap 139, _ground_material 153, _trail_stones 188, _meadow 204, _peaks 233, _woods 248, _card 316, _shadows 325, _grass 333, _far_grass 348, _tuft 366, _sow 371, _flowers 386, _shrubs 424, _bushes 468, _mushrooms 477, _pebbles 488

### scripts/player_controller.gd (325 sor, PlayerController < CharacterBody2D)
Futás, ugrás, úszás, guggolás, leugrás a platformról, elrugaszkodás a faltól és duplakoppos Dash.
Jelek: pushed_off_wall
_ready 66, set_move_left 75, set_move_right 81, set_move_down 88, request_jump 92, lead 99, calm_down 106, is_led 114, is_dashing 118, is_crouching 122, is_swimming 126, is_wet 131, _depth 136, _bottom_near 140, _swim 146, wall_side 174, _touch_wall 179, _push_off_wall 187, _platform_below 198, _drop_through 206, _finish_drop 216, _set_crouch 235, _register_tap 246, _physics_process 259

### scripts/player_hud.gd (306 sor, PlayerHUD < CanvasLayer)
Jelek: move_left_changed, move_right_changed, move_down_changed, move_changed, jump_requested, attack_held_changed, attack_requested, aim_changed, slot_selected, heal_requested, act_requested
_enter_tree 45, _exit_tree 51, _ready 55, _notification 91, settings 111, _on_orientation_changed 115, _release_held_buttons 121, _update_safe_layout 128, _apply_safe_layout 143, offer 181, show_sign 189, show_touch 194, set_peaceful 202, say 211, bind_heal_bag 215, bind_shield_controller 231, set_health 250, set_resource 254, _set_bar_value 258, weapon 263, next_weapon 267, _on_charges_changed 273, _on_heal_applied 281, _on_heal_denied 285, _on_shield_started 289, _on_shield_tick 297, _on_shield_ended 303

### scripts/player_rig.gd (235 sor, PlayerRig < Node2D)
Csak látvány: fej, test, karok, lábak rugós utánlengéssel.
_ready 37, _physics_process 44, _animate_torso 78, _targets 112, _draw 132, _arm 148, _leg 153, _wool 158, _neck 174, _head 181, _draw_dust 207, _dot 217, _limb 222

### scripts/player_rig_3d.gd (1861 sor, PlayerRig3D < Node2D)
3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
_ready 228, set_quality 290, _fit_resolution 296, select_slot 310, preview_aim 315, hold_attack 323, _led 335, _charging 339, _hold_spell 345, _aim_at 360, attack 367, _build 392, _mesh_node 422, _process 433, leave_canvas 443, is_swimming 447, picture 451, view_rid 455, rest 460, stand_in 466, light_inside 480, shown_at 488, shown_depth 493, side 498, _glide 502, _physics_process 507, _feel_water 666, _feel_wet 679, _shiver 723, _feel_slope 730, _touch_wall 746, _on_pushed_off_wall 761, _wall_point 769, _hand_on_wall 780, _fit_space 789, _swing_ears 815, _ear_hold_point 875, _peek_angle 888, _limit_swing 894, _animate_dash 904, _live 917, _advance_action 960, _blade_room 986, _carry_sabre 1000, _scabbard_place 1016, _sabre_hand 1027, _arc 1042, _place_sabre 1048, _hang_sheath 1102, _gather_body 1115, _push_ears 1138, _wall_grip 1175, _held_basis 1182, _slash_hits 1187, _slash_span 1206, _blade_at 1211, _action_hand 1219, _slash_hand 1233, _slash_angle 1252, _slash_weight 1270, _on_screen 1284, _elevation 1290, _draw_trail 1294, _build_sabre 1329, _blade_mesh 1347, _scabbard_mesh 1369, _box 1396, _targets 1407, _creep_step 1492, _creep_weight 1505, _stride 1509, _pose 1533, _swing_scarf 1605, _place_in_space 1687, _scarf_rods 1692, _pose_scarf 1705, _draw_scarf 1716, _limb_basis 1764, _joint 1771, _bend 1779, _limb 1787, _limb_mesh 1796, _between 1825, _capsule 1832, _paint 1844, _outline 1855

### scripts/rail_enemy.gd (81 sor, RailEnemy < Node2D)
Próbacélpont: sínen jár oda-vissza, reagál a találatra, majd visszatér.
_ready 23, is_alive 28, hit 32, _physics_process 41, _draw 57

### scripts/rain_gutter.gd (114 sor, RainGutter < RefCounted)
Ereszcsatorna: félkör alakú bádogvályú az eresz alatt, tölcsér, falhoz bilincselt ejtőcső, a végén könyök, alatta kőlap.
gable 15, trough 29, pipe 64, _rounded 103

### scripts/rain_view.gd (179 sor, RainView < Node3D)
Az eső látványa és hangja: dőlt csíkokban hulló cseppek, és becsapódások a földön.
_ready 42, _show 79, follow 87, muffle 133, _splash 143, _run 150, _pour 155, _trickle 167

### scripts/roof_water.gd (99 sor, RoofWater < RefCounted)
Az esővíz útja a házakon: lefut a tetőn, az ejtőcső végén kiömlik, és a földön elfolyik.
_init 22, roof 27, pour 35, _quad 77, is_empty 85, mesh 89

### scripts/room_world.gd (577 sor, RoomWorld < Node2D)
A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
Jelek: loaded
_ready 75, _load_all 89, tune 99, _tune 112, _cover 121, _uncover 132, _build_all 144, _look 180, probe 186, _exit_tree 195, enter 208, _place 231, _physics_process 241, _mind_signs 285, _mind_folk 304, _end_talk 320, _talk_on 329, act 343, _near_exit 374, _outside 382, _cross 387, _climb 412, _come_down 421, _start_walk 433, _follow_path 440, _end_walk 468, steer 476, _go_in 482, _on_left 504, _go_out 511, _settle 534, _process 544

### scripts/rooms/dig_room.gd (713 sor < OutdoorRoom)
Dombtető az erdő fölött.
_build 36, _cut 72, _batter 77, _foot 82, _floor 86, _brow 98, _ground_height 103, _bank 115, _trail_gap 120, _tuft 126, _earth_color 132, _layer 149, _terrain 157, _section 200, _valley 219, _plants 255, _lone_trees 281, _shape_stone 305, _stone_reach 320, stone_left 329, _block 340, _stone 351, _cracks 381, _stone_tone 402, _rubble 412, _on_wall 434, _wall_details 439, _shoring 476, _lantern 523, _works 540, _fence 577, _trestle 593, _board 608, _barrow 632, _things 668, _shovel 685, _mole 698

### scripts/rooms/forest_deep_room.gd (134 sor < WoodlandRoom)
Az erdő sűrűje, a második szoba: hatalmas öreg fenyők, köd, mohás sziklák, és egy patak, amin kőhíd visz át.
_build 9, _bend 57, _ground_height 62, _brook 68, floor_height 132

### scripts/rooms/forest_edge_room.gd (61 sor < WoodlandRoom)
Az erdő széle, a falu felől az első szoba: világos, füves, tuskókkal, farakással és egy fiatalossal.
_build 5

### scripts/rooms/forest_room.gd (87 sor < WoodlandRoom)
Fenyves a falu és a tó között, a harmadik szoba.
_build 10, _ground_height 60, _old_pine 66

### scripts/rooms/forest_shore_room.gd (49 sor < WoodlandRoom)
A tó felőli erdőszél, a negyedik szoba: ritkuló fák, nagy sziklák, a végén kinyílik az ég a hegyek fölött.
_build 5

### scripts/rooms/lake_room.gd (566 sor < OutdoorRoom)
Tavas pálya: part az erdő szélén, hosszú tó úszó rönkökkel, alatta egy lefelé vezető akna, a túlsó oldalon egy hatalmas hegy, félúton menedékházzal.
_build 30, _cliff 73, _slope_at 88, _paint 95, _turf 113, _rock_color 117, _terrain 132, _bulge 173, _mountain 193, _ground_height 234, _far_lands 245, _forest 254, _ledge_flowers 266, _far_shore 280, _edging 342, _growth 362, _shaft_ledges 438, _logs 454, _perches 478, _perch_tufts 500, _water 509, set_raytracing 548, _water_part 553

### scripts/rooms/shop_room.gd (1002 sor, ShopRoom < LevelRoom)
A bolt belseje.
Jelek: left
_build 101, _own_look 129, arrive 138, steer 164, offer 169, act 179, speech 193, _near 197, view 205, foot 210, shown_heading 217, stand 222, glance 227, light_on_figure 234, step 245, _free_way 292, _follow_path 306, _is_free 321, _height 329, _map 334, _cell 344, _walk_to 356, _is_clear 371, _aim 381, _process 393, _play 414, _beat_now 421, _smith_works 430, _light 449, _people 475, _shell 505, _workshop 605, _horseshoe 719, _counter 728, _goods 764, _shelf_thing 793, _bottle 819, _jar 827, _pot 835, _cheese 843, _scales 855, _box_crate 872, _sack 895, _pumpkin 904, _floor_things 915, _lamp 955, _rug 972, _diamond 1000

### scripts/rooms/town_room.gd (412 sor < OutdoorRoom)
Lamby városa: békés kisváros óratoronnyal, bolttal és gyakorlótérrel, körülötte alacsony kőfal.
_build 29, _plan 68, _level 117, _slope 122, _ground_height 130, _is_free 142, _is_taken 153, _houses 164, _yards 252, _shop_front 321, _city_gate 336, _street 364

### scripts/sabre_guard.gd (166 sor, SabreGuard < RefCounted)
A szablya szilárd tárgyként viselkedik: a penge kikerüli a figura testét, a puha füleket pedig eltolja az útjából.
clear 27, add 34, settle 43, clear_ear 92, ear_free 126, _ear_rods 130, _mirror 139, _ear_depth 144, clear_point 161

### scripts/screen_iris.gd (60 sor, ScreenIris < CanvasLayer)
Az egész képernyőt eltakaró fekete, amin egy kör alakú nyílás szűkül vagy tágul.
_ready 14, close 25, open 30, is_closed 35, is_open 39, aim 44, _process 56

### scripts/shade_map.gd (118 sor, ShadeMap < SubViewport)
A pálya álló dolgainak árnyéktérképe: egy kép a nap felől nézve, a távolságokkal (shade_caster.gdshader).
look 31, _init 38, _ready 55, set_detail 60, refresh 67, follow 72, _aim 92, _row 116

### scripts/shake_spray.gd (70 sor, ShakeSpray < MultiMeshInstance3D)
Bent, a szobában: a vizes Lambyről szétrepülő cseppek, amikor megrázza magát.
_init 15, burst 38, _process 45

### scripts/shield_timer_controller.gd (91 sor, ShieldTimerController < Node)
Jelek: shield_started, shield_tick, shield_ended
start_shield 30, cancel_shield 66, _process 72, _end_shield 87

### scripts/shop_folk.gd (284 sor, ShopFolk < Node3D)
A bolt két embere: az eladónő és a férje, a dagi kovács.
_init 38, crown 44, _process 48, swing 71, _part 80, _turned 89, _apron 105, _rod 123, _face_eyes 128, be_seller 140, be_smith 196, _build_arm 253

### scripts/solid_mesh.gd (630 sor, SolidMesh < RefCounted)
Térbeli formákat gyűjt egyetlen hálóba: dobozt, csövet, sziklát, talajt.
sway 61, tri 68, _on_surface 91, cell 104, flutter 109, card 115, quad 131, face 137, beam 145, done 152, box 167, prism 182, tube 204, ball 231, rock 249, ledge 274, shrub 311, bloom 371, _heart 407, spruce 421, tuft 456, pane 478, shine 500, _corner 509, count 519, points 524, puff 529, mesh 535, slices 543, front 566, _picked 580, _surface 602, _arrays 614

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

### scripts/town_house.gd (547 sor, TownHouse < RefCounted)
A város házai: vakolt fal favázzal, meredek tető, boltíves ajtó, kis ablakok.
shell 14, chimney_span 78, chimney 91, _verge 108, tiles 117, _wash 181, _ridge 188, door 224, window 238, flower_box 270, balcony 292, clock_face 328, clock_tower 332, spire 356, _shingles 391, fence 426, wall 437, post 467, gate 481, gate_leaf 496, dummy 524, sign_text 537

### scripts/town_things.gd (315 sor, TownThings < RefCounted)
Az utca és az udvarok tárgyai: lámpa, kút, vödör, hordó, zöldséges láda, kaptár, virágok.
lamp 16, barrel 52, bucket 62, _same 95, well 103, _well_roof 152, crate 171, _goods 215, geranium 248, hive 265, apiary 293

### scripts/turning_part.gd (13 sor, TurningPart < MeshInstance3D)
Lassan forgó alkatrész, például a szélmalom vitorlája.
_process 9

### scripts/washing_line.gd (364 sor, WashingLine < Node3D)
Ruhaszárító igazi fizikával: a kötél és a ruhák pontokból állnak, amiket a gravitáció húz és a szél fúj, és a hosszuk tartja össze őket (Verlet-lépés, utána távolsági kényszerek).
build 63, _room 119, _hang 124, _point 163, _bend 169, _tie 175, poles 182, _exit_tree 192, _wait 196, _process 202, _advance 227, _topology 297, _weave 321, _show 361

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

### scripts/woodland_room.gd (243 sor, WoodlandRoom < OutdoorRoom)
Az erdei szobák közös alapja: fák, aljnövényzet, páfrány, patak, sziklás letörések.
_ways 26, _earth_color 35, _ground_height 41, _take 45, _is_open 49, _trees 57, _young 67, _thicket 85, _log 100, _perch 113, _rocks 120, _stump 132, _fallen 138, _uprooted 145, _crags 154, _sunrays 176, _finish 192, _ferns 215

### scripts/yard_hen.gd (270 sor, YardHen < Node3D)
Kapirgáló tyúk: sétál, csipeget, néha kotkodácsol, és arrébb szalad, ha Lamby a közelébe fut.
build 44, _enter_tree 81, _settle 85, inside 104, _say 109, _process 121, _night 169, _follow 200, _idle 211, _face 215, _walk 221, _roam 234
