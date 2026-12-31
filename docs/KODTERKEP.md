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

### scripts/deep_frog.gd (1316 sor, DeepFrog < RailEnemy)
Mélységi béka: a barlang nagy termében tanyázó, csontsovány, dülledt szemű lény, félig béka, félig hal.
_by 123, life 128, skin 132, _init 143, _ready 148, settle 153, begin 162, is_alive 184, is_over 189, hit 193, shove 217, pry 233, _go 241, _draw 251, _physics_process 255, _watch 274, _act 303, _hunger 450, _on_path 457, _force 468, _look_on 531, _keep_away 546, _steer 552, now_moving 586, _move 590, _sink 635, _convulse 660, _quake 672, _smooth 680, _spring 685, _pose 691, _straighten 710, _wanted_heading 727, _bend_spine 742, _muscle_bend 824, _place_bones 860, _look_at_prey 952, _tongue 978, _frame_at 1011, _hold 1020, _turn 1027, _set_moved 1032, _arms 1039, _legs 1172, _limb 1229, _axes 1273, _build 1281, _spear_node 1309

### scripts/deep_spear.gd (139 sor, DeepSpear < Node2D)
A mélységi békák lándzsája a vízben.
shaft 33, launch 64, tip 76, _physics_process 80, _show 124, _draw 130, _exit_tree 136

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

### scripts/outdoor_room.gd (500 sor, OutdoorRoom < LevelRoom)
Szabadtéri pálya: füves talaj ösvénnyel, dombok, erdő, növényzet.
_prepare 40, _paint 55, _grain 60, _earth_color 65, _turf 80, _bulge 85, _ground_height 95, floor_height 100, _floor 105, _bank 113, _trail 122, _round 127, _trail_gap 139, _ground_material 153, _trail_stones 188, _meadow 204, _peaks 233, _woods 248, _card 316, _shadows 325, _grass 333, _far_grass 348, _tuft 366, _sow 371, _flowers 386, _shrubs 424, _bushes 468, _mushrooms 477, _pebbles 488

### scripts/player_controller.gd (363 sor, PlayerController < CharacterBody2D)
Futás, ugrás, úszás, guggolás, leugrás a platformról, elrugaszkodás a faltól és duplakoppos Dash.
Jelek: pushed_off_wall, struck
_ready 74, set_move_left 83, set_move_right 89, set_move_down 96, request_jump 100, lead 107, calm_down 114, strike 123, soreness 135, is_led 139, is_dashing 143, is_crouching 147, is_swimming 151, is_wet 156, _depth 161, _bottom_near 165, _swim 171, wall_side 204, _touch_wall 209, _push_off_wall 217, _platform_below 228, _drop_through 236, _finish_drop 246, _set_crouch 265, _register_tap 276, _physics_process 289

### scripts/player_hud.gd (313 sor, PlayerHUD < CanvasLayer)
Jelek: move_left_changed, move_right_changed, move_down_changed, move_changed, jump_requested, attack_held_changed, attack_requested, aim_changed, slot_selected, heal_requested, act_requested
_enter_tree 45, _exit_tree 51, _ready 55, _notification 91, settings 111, _on_orientation_changed 115, _release_held_buttons 121, _update_safe_layout 128, _apply_safe_layout 143, offer 181, show_sign 189, show_touch 194, show_all 202, set_peaceful 209, say 218, bind_heal_bag 222, bind_shield_controller 238, set_health 257, set_resource 261, _set_bar_value 265, weapon 270, next_weapon 274, _on_charges_changed 280, _on_heal_applied 288, _on_heal_denied 292, _on_shield_started 296, _on_shield_tick 304, _on_shield_ended 310

### scripts/player_rig.gd (235 sor, PlayerRig < Node2D)
Csak látvány: fej, test, karok, lábak rugós utánlengéssel.
_ready 37, _physics_process 44, _animate_torso 78, _targets 112, _draw 132, _arm 148, _leg 153, _wool 158, _neck 174, _head 181, _draw_dust 207, _dot 217, _limb 222

### scripts/player_rig_3d.gd (1998 sor, PlayerRig3D < Node2D)
3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
_ready 249, set_quality 311, _fit_resolution 317, select_slot 331, preview_aim 336, hold_attack 344, _led 356, _charging 360, _hold_spell 366, _aim_at 381, reach_out 388, attack 395, _build 420, _mesh_node 450, _process 461, leave_canvas 471, is_swimming 475, picture 479, view_rid 483, rest 488, stand_in 494, light_inside 508, shown_at 516, shown_depth 521, side 526, _glide 530, _physics_process 535, _feel_water 722, _bank 771, _feel_wet 790, _shiver 834, _feel_slope 841, _touch_wall 857, _on_pushed_off_wall 872, _wall_point 880, _hand_on_wall 891, _fit_space 900, _swing_ears 926, _ear_hold_point 986, _peek_angle 999, _limit_swing 1005, _animate_dash 1015, _live 1028, _advance_action 1071, _blade_room 1097, _carry_sabre 1111, _scabbard_place 1127, _sabre_hand 1139, _arc 1154, _place_sabre 1160, _hang_sheath 1214, _gather_body 1230, _push_ears 1253, _wall_grip 1290, _held_basis 1297, _slash_hits 1302, _slash_span 1329, _blade_at 1334, _action_hand 1342, _slash_hand 1360, _slash_angle 1379, _slash_weight 1397, _on_screen 1411, _elevation 1417, _draw_trail 1421, _build_sabre 1456, _blade_mesh 1474, _scabbard_mesh 1496, _box 1523, _targets 1534, _trailing 1613, _creep_step 1626, _creep_weight 1639, _stride 1643, _pose 1667, _swing_scarf 1741, _place_in_space 1824, _scarf_rods 1829, _pose_scarf 1842, _draw_scarf 1853, _limb_basis 1901, _joint 1908, _bend 1916, _limb 1924, _limb_mesh 1933, _between 1962, _capsule 1969, _paint 1981, _outline 1992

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

### scripts/room_world.gd (676 sor, RoomWorld < Node2D)
A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
Jelek: loaded
_ready 79, _load_all 93, tune 103, _tune 116, _cover 125, _uncover 136, _build_all 148, _look 184, probe 190, _exit_tree 199, enter 212, _place 239, _physics_process 249, _mind_signs 302, _mind_folk 321, _mind_finds 338, _end_talk 353, _talk_on 362, act 376, _near_exit 414, _outside 422, _cross 427, _surface 455, _on_scene 467, _bars 488, _climb 508, _come_down 517, _start_walk 529, _follow_path 536, _end_walk 564, steer 572, _go_in 579, _on_left 601, _go_out 608, _settle 631, _process 641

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

### scripts/rooms/lake_room.gd (688 sor < OutdoorRoom)
Tavas pálya: part az erdő szélén, hosszú, nagyon mély tó úszó rönkökkel (felülről nem látszik az alja), a túlsó oldalon egy hatalmas hegy, félúton menedékházzal.
_build 45, _cliff 94, _slope_at 109, _paint 116, _turf 137, _rock_color 141, _terrain 156, _bulge 175, _mountain 193, _ground_height 234, _bank 246, _far_lands 250, _forest 259, _ledge_flowers 271, _far_shore 285, _edging 347, _growth 368, _bed 444, _cave 452, _deep_ledges 531, _logs 557, _perches 581, _perch_tufts 603, _water 612, set_raytracing 670, _water_part 675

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

### scripts/swim_motion.gd (220 sor, SwimMotion < RefCounted)
Lamby úszómozdulatai: mit csinál a törzse, a karja és a lába a víz alatt.
advance 44, pulling 66, _step 73, _hump 78, _mix 82, lean 87, trunk 92, shift 102, head_shift 106, stretch 111, nod 116, drift 121, _ripple 130, _flutter 138, _leg 145, _tuck 165, foot 170, point 180, hand 189, scarf 204, _along 210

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

### scripts/water_fx.gd (151 sor, WaterFx < Node2D)
Buborékok a víz alatt, csobbanás és gyűrűk a felszínen, és ezek hangja.
_ready 21, _physics_process 26, blade 85, trail 95, pull 102, count_up 108, _paddle 114, _splash 125, _draw 131

### scripts/water_sound.gd (59 sor, WaterSound < Node)
A víz hangjai: zúgás, amíg a feje a víz alatt van, csobbanás beugráskor, zubogás kiugráskor, karcsapás.
_ready 18, enter 27, leave 32, stroke 36, dive 41, _play 55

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
