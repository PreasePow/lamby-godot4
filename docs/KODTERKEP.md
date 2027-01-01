# Kódtérkép

A `tools/terkep.py` írja, kézzel ne szerkeszd. A függvények neve után a sorszám áll: elég azt a részt megnyitni.
A fájlok szerepe részletesebben: [DOKUMENTACIO.md](DOKUMENTACIO.md).

### scripts/body_space.gd (151 sor, BodySpace < RefCounted)
Mennyi hely van a figura körül.
_init 35, sense 41, _foresee 73, _height 92, _wall 100, _is_one_way 113, is_tight 121, duck 131, rubbing 141, ahead 149

### scripts/cave_bones.gd (204 sor, CaveBones < RefCounted)
A barlang csontjai: halak csontváza (mind más fajta és méret), emberi csontok, csigakövek.
_init 15, _shade 21, _rod 25, _ball 29, _long 34, _along 43, fish 50, _skull 112, human_skull 132, human 149, _cage 184, ammonite 194

### scripts/cave_chest.gd (142 sor, CaveChest < Node3D)
A láda, ami a barlang legyőzött lakói után a mennyezetről lezuhan.
build 29, _part 89, open 98, _physics_process 118

### scripts/cave_plants.gd (136 sor, CavePlants < RefCounted)
A barlang növényei: háromféle hínár (leveles óriásmoszat léghólyagokkal, fodros szalag, tollas vörösmoszat) és a falakból kinövő, begöndörödött hajtások.
_leaf 11, kelp 30, ribbon 63, feather 95, sprout 118

### scripts/cave_rubble.gd (130 sor, CaveRubble < RailEnemy)
Kőomlás a továbbvezető járat szájában.
_init 16, _ready 21, is_alive 25, build 30, hit 64, _burst 79, _fling 91, _physics_process 100, _draw 128

### scripts/cave_shape.gd (95 sor, CaveShape < RefCounted)
Egy barlang alakja a játék síkjában: járatokból és termekből összeolvasztott üreg, benne sziklatömbökkel.
_init 13, _within 34, corner 42, at 47, away 56, clear 62, reach 71, piece 79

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

### scripts/deep_frog.gd (1330 sor, DeepFrog < RailEnemy)
Mélységi béka: a barlang nagy termében tanyázó, csontsovány, dülledt szemű lény, félig béka, félig hal.
_by 125, life 130, skin 134, _init 145, _ready 150, settle 155, begin 164, is_alive 186, is_over 191, hit 195, shove 219, pry 235, _go 243, _draw 253, _physics_process 257, _breathe 277, _watch 288, _act 317, _hunger 464, _on_path 471, _force 482, _look_on 545, _keep_away 560, _steer 566, now_moving 600, _move 604, _sink 649, _convulse 674, _quake 686, _smooth 694, _spring 699, _pose 705, _straighten 724, _wanted_heading 741, _bend_spine 756, _muscle_bend 838, _place_bones 874, _look_at_prey 966, _tongue 992, _frame_at 1025, _hold 1034, _turn 1041, _set_moved 1046, _arms 1053, _legs 1186, _limb 1243, _axes 1287, _build 1295, _spear_node 1323

### scripts/deep_spear.gd (139 sor, DeepSpear < Node2D)
A mélységi békák lándzsája a vízben.
shaft 33, launch 64, tip 76, _physics_process 80, _show 124, _draw 130, _exit_tree 136

### scripts/dive_sense.gd (80 sor, DiveSense < RefCounted)
Ugrásfigyelő: Lamby mozgásából kiszámolja, hogy vízbe fog-e csobbanni, és ha igen, mennyi idő múlva.
watch 22, look 54

### scripts/drip_fx.gd (63 sor, DripFx < Node2D)
A vizes Lambyről lecsöpögő víz: a testéről lehulló cseppek, és a szétfröcskölő víz, amikor megrázza magát.
_ready 14, drip 20, spray 30, _physics_process 36, _draw 53

### scripts/farm_yard.gd (215 sor, FarmYard < RefCounted)
A házak mögötti élet: tyúkól, pajta, veteményes, szélmalom.
coop 15, barn 80, haystack 118, garden 128, mill 161, mill_sails 202

### scripts/fish_shoal.gd (132 sor, FishShoal < Node3D)
Apró halak raja: néha átúszik a képen, egymáshoz igazodva, és szétrebben Lamby és a békák elől.
build 18, begin 51, _physics_process 56, _appear 119

### scripts/follow_camera.gd (157 sor, FollowCamera < Camera2D)
A játékost követő kamera.
_ready 44, snap 52, look_at_point 69, jolt 78, let_go 82, closeness 87, _physics_process 91, _goal 123, _turn 130, _inside 138, _damp 151

### scripts/forest_things.gd (197 sor, ForestThings < RefCounted)
Az erdő tárgyai: sziklatömbök, letörések, kidőlt fák gyökértányérral, tuskók, holt fa, farakás.
boulder 15, crag 58, trunk 84, uprooted 103, stump 148, snag 163, woodpile 183

### scripts/glow_mushroom.gd (62 sor, GlowMushroom < Node3D)
Egy leszedhető gombacsokor kalapjai; a szárak csonkja a falon marad.
build 15, _ready 28, pick 32, _process 44

### scripts/heal_bag.gd (46 sor, HealBag < Node)
Jelek: charges_changed, heal_applied, heal_denied
_ready 20, refill 25, use_charge 35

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

### scripts/landscape.gd (216 sor, Landscape < RefCounted)
Térbeli talaj a pálya járható vonalából.
_init 23, rough 31, lip 36, strip 41, front 80, _sew 118, field 139, rim 169, height_at 211

### scripts/languages.gd (258 sor, Languages < RefCounted)
A játék nyelvei.
prepare 233, guess 246, choose 250

### scripts/level_room.gd (299 sor, LevelRoom < Node2D)
Egy pálya: a területe, a talaja, a platformjai (síkban) és a látványa (térben).
_ready 62, prepare 67, _with_line 86, _build 99, floor_height 104, set_raytracing 109, ground 114, platform 124, _solid 130, door_point 142, _smoke 151, sign_post 175, _notification 183, put 200, _piece 236, _flat 247, glass_look 254, scatter 262

### scripts/level_stage.gd (327 sor, LevelStage < Node3D)
A pálya térbeli színpada: kamera, fény, ég, és Lamby képe a térben.
_ready 86, show_rig 151, set_mood 160, _light_up 167, aim_at 192, set_quality 199, set_details 207, shade 216, has_shade 220, set_raytracing 224, _smooth_edges 232, _process 246, _show_inside 311, on_screen 325

### scripts/magic_burst.gd (203 sor, MagicBurst < Node2D)
Látványos varázslat: töltés, repülés, robbanás.
_ready 30, _physics_process 39, _steer 85, _enemies_within 98, _draw 105, _draw_charge 115, _draw_flight 145, _draw_blast 164, _draw_orb 186, _draw_lightning 193

### scripts/main_game.gd (32 sor, MainGame < Node2D)
_ready 18, start_shield 25, _on_heal_requested 30

### scripts/mole_man.gd (510 sor, MoleMan < ShopFolk)
A vakondember: zömök kőműves sárga sisakban, láthatósági mellényben, a bontócsákányára támaszkodva.
stand 73, play 93, _process 98, _pose 126, _aim 216, _reach 223, _bone 242, _show 251, _loft 260, _legs 273, _body 288, _vest 318, _build_head 344, _helmet 392, _arm 439, _pickaxe 486

### scripts/mountain_hut.gd (183 sor, MountainHut < RefCounted)
Menedékház, valódi hegyi házak mintájára: kőből rakott alsó szint, fölötte deszkafal, meredek tető, kis ablakok piros spalettával, terasz, és acélsodrony, ami a sziklához köti.
build 14, _ccw 89, _arch 98, _window 105, _cable 121, _yard 132, sign_text 173

### scripts/outdoor_room.gd (508 sor, OutdoorRoom < LevelRoom)
Szabadtéri pálya: füves talaj ösvénnyel, dombok, erdő, növényzet.
_prepare 42, _paint 57, _grain 62, _earth_color 67, _turf 82, _bulge 87, _ground_height 97, floor_height 102, _floor 107, _bank 115, _trail 124, _round 129, _trail_gap 141, _ground_material 155, _trail_stones 190, _meadow 206, _peaks 235, _woods 250, _card 318, _shadows 327, _grass 335, _far_grass 350, _tuft 368, _sow 373, _flowers 388, _shrubs 428, _bushes 474, _mushrooms 483, _pebbles 494

### scripts/player_controller.gd (380 sor, PlayerController < CharacterBody2D)
Futás, ugrás, úszás, guggolás, leugrás a platformról, elrugaszkodás a faltól és duplakoppos Dash.
Jelek: pushed_off_wall, struck
_ready 74, set_move_left 83, set_move_right 89, set_move_down 96, request_jump 100, lead 107, calm_down 114, strike 123, soreness 135, is_led 139, is_dashing 143, is_crouching 147, is_swimming 151, is_wet 156, is_under 161, half_height 166, wish 171, _depth 176, _swim 182, wall_side 217, _touch_wall 222, _push_off_wall 230, _platform_below 241, _sieve 249, _drop_through 254, _finish_drop 264, _set_crouch 283, _register_tap 294, _physics_process 307

### scripts/player_health.gd (33 sor, PlayerHealth < Node)
Lamby életereje.
Jelek: changed, emptied
hurt 24, heal 29

### scripts/player_hud.gd (314 sor, PlayerHUD < CanvasLayer)
Jelek: move_left_changed, move_right_changed, move_down_changed, move_changed, jump_requested, attack_held_changed, attack_requested, aim_changed, slot_selected, heal_requested, act_requested
_enter_tree 45, _exit_tree 51, _ready 55, _notification 91, settings 111, _on_orientation_changed 115, _release_held_buttons 121, _update_safe_layout 128, _apply_safe_layout 143, offer 181, show_sign 189, show_touch 194, show_all 202, set_peaceful 209, say 218, bind_heal_bag 222, bind_shield_controller 238, set_health 257, set_shield 261, _set_bar_value 265, weapon 270, next_weapon 274, _on_charges_changed 280, _on_heal_applied 289, _on_heal_denied 293, _on_shield_started 297, _on_shield_tick 305, _on_shield_ended 311

### scripts/player_rig.gd (235 sor, PlayerRig < Node2D)
Csak látvány: fej, test, karok, lábak rugós utánlengéssel.
_ready 37, _physics_process 44, _animate_torso 78, _targets 112, _draw 132, _arm 148, _leg 153, _wool 158, _neck 174, _head 181, _draw_dust 207, _dot 217, _limb 222

### scripts/player_rig_3d.gd (2204 sor, PlayerRig3D < Node2D)
3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
_ready 273, set_quality 335, _fit_resolution 341, select_slot 355, preview_aim 360, hold_attack 368, _led 380, _charging 384, _hold_spell 390, _aim_at 405, reach_out 412, is_fighting 419, attack 424, _build 449, _mesh_node 504, _process 515, leave_canvas 525, is_swimming 529, picture 533, view_rid 537, rest 542, stand_in 548, light_inside 562, shown_at 570, shown_depth 575, side 580, _glide 584, _physics_process 589, _feel_water 777, _wear_mask 827, _pose_mask 862, _mask_hold 876, _bank 881, _feel_wet 900, _shiver 947, _feel_slope 954, _touch_wall 970, _on_pushed_off_wall 985, _wall_point 993, _hand_on_wall 1004, _fit_space 1013, _swing_ears 1039, _ear_hold_point 1099, _peek_angle 1112, _limit_swing 1118, _animate_dash 1128, _live 1141, _advance_action 1184, _blade_room 1210, _carry_sabre 1224, _scabbard_place 1240, _sabre_hand 1252, _arc 1267, _place_sabre 1273, _hang_sheath 1327, _gather_body 1343, _push_ears 1366, _wall_grip 1403, _held_basis 1410, _slash_hits 1415, _slash_span 1442, _blade_at 1447, _action_hand 1455, _slash_hand 1473, _slash_angle 1492, _slash_weight 1510, _on_screen 1524, _elevation 1530, _draw_trail 1534, _build_sabre 1569, _blade_mesh 1587, _scabbard_mesh 1609, _box 1637, _targets 1648, _trailing 1732, _creep_step 1745, _creep_weight 1758, _stride 1762, _pose 1786, _swing_scarf 1866, _float_speed 1959, _turn_scarf 1972, _place_in_space 1991, _scarf_rods 1996, _pose_scarf 2009, _draw_scarf 2038, _scarf_strip 2051, _strip_rows 2084, _limb_basis 2106, _joint 2113, _bend 2121, _limb 2129, _limb_mesh 2138, _between 2168, _capsule 2175, _paint 2187, _outline 2198

### scripts/player_shield.gd (27 sor, PlayerShield < Node)
Lamby pajzsa: az életcsík folytatása, annyi, mint három osztás az életen.
Jelek: changed
charge 18, absorb 23

### scripts/rail_enemy.gd (83 sor, RailEnemy < Node2D)
Próbacélpont: sínen jár oda-vissza, reagál a találatra, majd visszatér.
_ready 25, is_alive 30, hit 34, _physics_process 43, _draw 59

### scripts/rain_gutter.gd (114 sor, RainGutter < RefCounted)
Ereszcsatorna: félkör alakú bádogvályú az eresz alatt, tölcsér, falhoz bilincselt ejtőcső, a végén könyök, alatta kőlap.
gable 15, trough 29, pipe 64, _rounded 103

### scripts/rain_view.gd (179 sor, RainView < Node3D)
Az eső látványa és hangja: dőlt csíkokban hulló cseppek, és becsapódások a földön.
_ready 42, _show 79, follow 87, muffle 133, _splash 143, _run 150, _pour 155, _trickle 167

### scripts/roof_water.gd (99 sor, RoofWater < RefCounted)
Az esővíz útja a házakon: lefut a tetőn, az ejtőcső végén kiömlik, és a földön elfolyik.
_init 22, roof 27, pour 35, _quad 77, is_empty 85, mesh 89

### scripts/room_world.gd (725 sor, RoomWorld < Node2D)
A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
Jelek: loaded
_ready 87, _on_struck 111, mend 116, _on_heal_requested 121, _load_all 127, tune 137, _tune 150, _cover 159, _uncover 170, _build_all 182, _build_more 221, _look 231, probe 238, _exit_tree 247, enter 260, _place 287, _physics_process 297, _mind_signs 351, _mind_folk 370, _mind_finds 387, _end_talk 402, _talk_on 411, act 425, _near_exit 463, _outside 471, _cross 476, _surface 504, _on_scene 516, _bars 537, _climb 557, _come_down 566, _start_walk 578, _follow_path 585, _end_walk 613, steer 621, _go_in 628, _on_left 650, _go_out 657, _settle 680, _process 690

### scripts/rooms/cave_room.gd (1142 sor, CaveRoom < LevelRoom)
Víz alatti barlang a falu alatt; a tó fenekéről vezet ide az út, és a falu kútjának az aljánál ér véget.
Jelek: jolt, scene
_build 78, _cave_look 113, floor_height 121, murk 126, out_of_weeds 139, in_hall 159, light_at 164, _lit 180, _collect_walls 185, _place_lights 204, _depth 225, _wall_tone 241, _rock 245, _front_tone 304, _things 311, _crystals 372, _crystal 388, _facet 409, _set_shards 420, _glow 456, _dripstone 461, _drip 528, _bones 540, _wall_z 574, _fossil 589, _weeds 625, _village 666, _bucket 738, _own_look 749, _frogs 755, _notification 766, _blockage 778, _fish 787, free_spot 797, blow 806, check_cleared 817, _stage_drop 839, puff 880, _wisp 886, cloud 908, may_attack 920, _siege 937, _lift 989, gave_up 998, watch_place 1005, slam 1023, _physics_process 1032, _draw_wisp 1052, _draw 1058, _spears 1095, player 1104, stage_of 1109, throw_spear 1113, loose_spear 1121

### scripts/rooms/dig_room.gd (773 sor < OutdoorRoom)
Dombtető az erdő fölött.
_build 38, _cut 74, _batter 79, _foot 84, _floor 88, _brow 100, _ground_height 105, _bank 117, _trail_gap 122, _tuft 128, _earth_color 134, _layer 151, _terrain 159, _section 202, _valley 221, _plants 257, _lone_trees 283, _shape_stone 307, _stone_reach 322, stone_left 331, _block 342, _stone 353, _cracks 383, _stone_tone 404, _rubble 414, _on_wall 436, _wall_details 441, _outcrop 483, _block_of 528, _shoring 536, _lantern 583, _works 600, _fence 637, _trestle 653, _board 668, _barrow 692, _things 728, _shovel 745, _mole 758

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

### scripts/rooms/lake_room.gd (700 sor < OutdoorRoom)
Tavas pálya: part az erdő szélén, hosszú, nagyon mély tó úszó rönkökkel (felülről nem látszik az alja), a túlsó oldalon egy hatalmas hegy, félúton menedékházzal.
_build 45, _cliff 95, _slope_at 110, _paint 117, _turf 142, _rock_color 146, _terrain 161, _bulge 180, _crag 190, _mountain 202, _ground_height 243, _bank 255, _far_lands 259, _forest 268, _ledge_flowers 280, _far_shore 294, _edging 356, _silt 369, _growth 380, _bed 456, _cave 464, _deep_ledges 543, _logs 569, _perches 593, _perch_tufts 615, _water 624, set_raytracing 682, _water_part 687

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

### scripts/swim_motion.gd (221 sor, SwimMotion < RefCounted)
Lamby úszómozdulatai: mit csinál a törzse, a karja és a lába a víz alatt.
advance 44, pulling 66, _step 73, _hump 78, _mix 82, lean 87, trunk 92, shift 103, head_shift 107, stretch 112, nod 117, drift 122, _ripple 131, _flutter 139, _leg 146, _tuck 166, foot 171, point 181, hand 190, scarf 205, _along 211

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

### scripts/water_blast.gd (93 sor, WaterBlast < Node2D)
A varázslat robbanása a víz alatt: az üreg kitágul, túllendül, a víz nyomása visszaroppantja, aztán még egyet lüktet, ahogy az igazi víz alatti robbanásoknál.
burst 21, _ready 29, opening 45, _physics_process 53, _spray 78, _draw 84, _exit_tree 91

### scripts/water_bubbles.gd (68 sor, WaterBubbles < Node2D)
Buborékok a vízben: a szereplők lélegzése, a mozgásuk és a penge nyoma.
_ready 17, breathe 24, fizz 30, count 34, _physics_process 38, _draw 56, _bubble 64

### scripts/water_fx.gd (148 sor, WaterFx < Node2D)
Buborékok a víz alatt, csobbanás és gyűrűk a felszínen, és ezek hangja.
_ready 19, _physics_process 25, breathe 73, blade 79, trail 89, pull 96, count_up 102, _paddle 108, _splash 119, _draw 133

### scripts/water_sound.gd (89 sor, WaterSound < Node)
A víz hangjai: zúgás, amíg a feje a víz alatt van, csobbanás beugráskor, zubogás kiugráskor, karcsapás.
_ready 26, enter 43, leave 48, stroke 52, dive 57, _play_tune 73, _play 85

### scripts/water_splash.gd (63 sor, WaterSplash < BackBufferCopy)
Csobbanás a víz felszínén: gallér és korona csap föl, a nyelvei kerek cseppekre szakadnak, aztán vízoszlop szökken utánuk, a végén gyűrűk és habcsipke marad.
burst 24, _ready 32, _scale 43, _process 47, _draw 57

### scripts/water_zone.gd (39 sor, WaterZone < RefCounted)
Egy tó vagy medence a pályán: hol van benne víz, és hol a felszíne.
_init 11, hollow 17, holds 25, depth 30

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
