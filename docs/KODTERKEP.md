# Kódtérkép

A `tools/terkep.py` írja, kézzel ne szerkeszd. A függvények neve után a sorszám áll: elég azt a részt megnyitni.
A fájlok szerepe részletesebben: [DOKUMENTACIO.md](DOKUMENTACIO.md).

### scripts/arena_ruins.gd (88 sor, ArenaRuins < RefCounted)
A víztemplomhoz vezető hajdani oszlopsor maradványa az óriási terem hátterében.
lights 17, build 26

### scripts/body_space.gd (151 sor, BodySpace < RefCounted)
Mennyi hely van a figura körül.
_init 35, sense 41, _foresee 73, _height 92, _wall 100, _is_one_way 113, is_tight 121, duck 131, rubbing 141, ahead 149

### scripts/burst_pod.gd (195 sor, BurstPod < RailEnemy)
Durranógubó: a tengerfenéken ülő, levegővel telt, borostyánszínű hólyag bordás bőrrel, kunkorodó tüskés levelek között.
_init 26, _ready 30, settle 34, begin 95, heart 102, is_ripe 106, is_alive 110, hit 114, burst 122, _physics_process 142, _show 160, _draw 193

### scripts/cave_bands.gd (71 sor, CaveBands < RefCounted)
Magas pályák (barlang, tó) hálóit vízszintes sávokra bontja, hogy a képernyő fölötti és alatti részüket ne kelljen kirajzolni.
split 10, _cut 17, _kept 45

### scripts/cave_bones.gd (212 sor, CaveBones < RefCounted)
A barlang csontjai: halak csontváza (mind más fajta és méret), emberi csontok, csigakövek.
_init 15, _shade 21, _rod 25, _ball 32, _long 39, _along 48, fish 55, _skull 117, human_skull 137, human 156, _cage 192, ammonite 202

### scripts/cave_chest.gd (142 sor, CaveChest < Node3D)
A láda, ami a barlang legyőzött lakói után a mennyezetről lezuhan.
build 29, _part 89, open 98, _physics_process 118

### scripts/cave_plants.gd (135 sor, CavePlants < RefCounted)
A barlang növényei: háromféle hínár (leveles óriásmoszat léghólyagokkal, fodros szalag, tollas vörösmoszat) és a falakból kinövő, begöndörödött hajtások.
_leaf 11, kelp 29, ribbon 62, feather 94, sprout 117

### scripts/cave_rubble.gd (130 sor, CaveRubble < RailEnemy)
Kőomlás a továbbvezető járat szájában.
_init 16, _ready 21, is_alive 25, build 30, hit 64, _burst 79, _fling 91, _physics_process 100, _draw 128

### scripts/cave_shape.gd (95 sor, CaveShape < RefCounted)
Egy barlang alakja a játék síkjában: járatokból és termekből összeolvasztott üreg, benne sziklatömbökkel.
_init 13, _within 34, corner 42, at 47, away 56, clear 62, reach 71, piece 79

### scripts/claw_jet.gd (69 sor, ClawJet < Node2D)
A páncélos rákszörny csattintása: az ollója olyan gyorsan csukódik, hogy habos vízlökést lő ki.
fire 18, head 39, tail 43, _show 47, _physics_process 53

### scripts/clock_hands.gd (26 sor, ClockHands < Node3D)
Az óratorony mutatói: a játékvilág idejét mutatják.
build 10, _process 20

### scripts/contact_shadow.gd (20 sor, ContactShadow < MeshInstance3D)
Egy mozgó figura árnyéka a földön.
under 7

### scripts/crab_giant.gd (2036 sor, CrabGiant < RailEnemy)
A páncélos rákszörny, az óriási terem főnöke.
_ready 168, settle 173, begin 181, is_awake 224, is_alive 228, hit 232, is_open 237, status 242, _haste 248, _cut 254, _cut_core 274, _cut_pincer 280, _wound 284, _lose 302, _run_to 331, _break_plate 339, blasted 355, _daze 369, _free_lamby 374, _do 379, _roar 418, _floor 424, _spot_of 429, claw 435, claw_tip 441, _to_body 447, _physics_process 453, _wake 558, _stalk 600, _walk 644, _shoulder 648, _raise 653, _slam 664, _squash 688, _warn 731, _brace 736, _charge 751, _reach 786, _squeeze 806, _input 830, press 838, _snap 856, _clasp 890, _scuttle 920, _rest_a_while 935, _burrow 944, _tunnel 960, _erupt 991, _land 1007, _floor_at 1019, _burst_sand 1023, _dig_spray 1032, _trickle 1039, _spawn 1047, _frenzy 1069, _pounce 1104, _throw_sand 1150, _fly_plates 1157, _leave 1175, _drop_key 1196, _sink_key 1215, _step 1230, _bubbles 1247, _foot_home 1260, _pose 1268, weary 1517, _set_moved 1521, _turned 1527, _reach_out 1533, _arms 1553, _legs 1803, _face 1865, _build 1911, _unboned 1986, _piece 1995, _shiny 2004, key_model 2013

### scripts/crablet.gd (245 sor, Crablet < RailEnemy)
A páncélos rákszörny kicsinye: kirepül az anyja alól, oldalazva Lambyhez rohan, ráugrik, belecsípődik és rágja.
_init 39, _ready 43, hatch 47, is_alive 75, clings 79, hit 83, burst 98, leave 106, flee 113, fling 118, _go 124, _physics_process 129, _pose 213, _bend 239, _draw 243

### scripts/creature_voice.gd (40 sor, CreatureVoice < RefCounted)
A víz alatti lények hangjai.
busy 17, play 21

### scripts/dash_fx.gd (115 sor, DashFx < Node2D)
Dash látványa: utóképek, fénycsík, lökéshullám és por.
setup 26, update 34, _capture 72, _kick_dust 83, _draw 89

### scripts/day_clock.gd (81 sor, DayClock < Node)
A játékvilág órája: múlik az idő, és ezzel változik a fény, az ég és a pára.
_enter_tree 12, _process 16, running_hour 21, night 26, _dusk 31, _sun_power 35, _moon_power 39, mood_now 44

### scripts/deep_frog.gd (1379 sor, DeepFrog < RailEnemy)
Mélységi béka: a barlang nagy termében tanyázó, csontsovány, dülledt szemű lény, félig béka, félig hal.
_by 143, life 148, skin 152, _init 163, _ready 168, settle 173, _own_traits 183, begin 193, is_alive 216, is_over 221, hit 225, shove 249, pry 265, _go 273, _draw 283, _physics_process 287, _breathe 307, _watch 318, _act 347, _hunger 494, _on_path 501, _force 512, _look_on 575, _keep_away 590, _steer 596, now_moving 630, _move 634, _sink 679, _convulse 704, _quake 716, _smooth 724, _spring 729, _pose 735, _wall 754, _off_wall 758, _straighten 763, _wanted_heading 780, _bend_spine 795, _muscle_bend 877, _place_bones 913, _look_at_prey 1005, _tongue 1031, _frame_at 1064, _hold 1073, _turn 1080, _set_moved 1085, _arms 1092, _legs 1226, _limb 1284, _axes 1328, _build 1336, _spear_node 1371

### scripts/deep_spear.gd (139 sor, DeepSpear < Node2D)
A mélységi békák lándzsája a vízben.
shaft 33, launch 64, tip 76, _physics_process 80, _show 124, _draw 130, _exit_tree 136

### scripts/dive_sense.gd (80 sor, DiveSense < RefCounted)
Ugrásfigyelő: Lamby mozgásából kiszámolja, hogy vízbe fog-e csobbanni, és ha igen, mennyi idő múlva.
watch 22, look 54

### scripts/drip_fx.gd (63 sor, DripFx < Node2D)
A vizes Lambyről lecsöpögő víz: a testéről lehulló cseppek, és a szétfröcskölő víz, amikor megrázza magát.
_ready 14, drip 20, spray 30, _physics_process 36, _draw 53

### scripts/farm_yard.gd (222 sor, FarmYard < RefCounted)
A házak mögötti élet: tyúkól, pajta, veteményes, szélmalom.
coop 15, barn 80, haystack 118, garden 128, mill 168, mill_sails 209

### scripts/fish_shoal.gd (132 sor, FishShoal < Node3D)
Apró halak raja: néha átúszik a képen, egymáshoz igazodva, és szétrebben Lamby és a békák elől.
build 18, begin 51, _physics_process 56, _appear 119

### scripts/follow_camera.gd (182 sor, FollowCamera < Camera2D)
A játékost követő kamera.
_ready 51, snap 59, look_at_point 78, jolt 87, let_go 91, closeness 96, _physics_process 100, _goal 136, _mind_company 143, _turn 155, _inside 163, _damp 176

### scripts/forest_things.gd (215 sor, ForestThings < RefCounted)
Az erdő tárgyai: sziklatömbök, letörések, kidőlt fák gyökértányérral, tuskók, holt fa, farakás.
boulder 15, crag 58, trunk 84, shelf 106, uprooted 121, stump 166, snag 181, woodpile 201

### scripts/glow_mushroom.gd (66 sor, GlowMushroom < Node3D)
Egy leszedhető gombacsokor kalapjai; a szárak csonkja a falon marad.
build 15, _ready 32, pick 36, _process 48

### scripts/heal_bag.gd (53 sor, HealBag < Node)
Jelek: charges_changed, heal_applied, heal_denied
_ready 20, refill 25, wait 38, use_charge 42

### scripts/hen_house.gd (85 sor, HenHouse < RefCounted)
A tyúkól rendje: reggel egyenként, sorban jönnek ki a rámpán, este ugyanígy mennek be.
_init 24, at 41, length 48, join 53, may_enter 60, may_leave 66, night 72, seen_enough 83

### scripts/hill_walk.gd (74 sor, HillWalk < RefCounted)
Futás egy ösvényen a játék síkjából a mélybe (vagy onnan vissza): hol tart, milyen gyorsan, és merre néz.
_init 17, step 45, _length 54, at 59, heading 65, left 72

### scripts/house_kinds.gd (775 sor, HouseKinds < RefCounted)
Házak összerakva részekből: alap, törzs, favázminta, ablakok, padlás, kiegészítő (torony, szárny, erkély...).
design 24, reach 59, smoke_spot 66, height 73, build 77, _drain 99, door_at 127, _line_up 140, _arrange 171, _under_roof 240, _attic_fit 250, _stick 305, _free_top 335, _timber 343, _pane 397, _openings 409, _door 418, _attic 423, _extra 449, _canopy 506, _shed 520, _ivy 536, _plinth 550, _long 609, _ground_floor 682, _tower 721, _skylight 766

### scripts/idle_fidgets.gd (90 sor, IdleFidgets < RefCounted)
Mit csinál Lamby, ha egy ideje nem irányítják: játszik a fülével, megnézi a lábát, vagy elábrándozik.
update 24, _begin 42, weight 50, any_weight 54, ear_pull 59, hand 64, bow 70, look 75, roll 82, eyes_closed 87

### scripts/lamby_bag.gd (121 sor, LambyBag < Node3D)
Lamby hátizsákja: bőr zsák csapott fedéllel, középen széles szíjjal és csattal, oldalzsebekkel, elöl két vállpánttal.
build 21, carry 45, rod 54, _part 58, _pillow 67, _wrap 78, _band 96

### scripts/landscape.gd (220 sor, Landscape < RefCounted)
Térbeli talaj a pálya járható vonalából.
_init 25, rough 33, lip 38, strip 43, front 82, _sew 120, field 141, rim 173, height_at 215

### scripts/languages.gd (270 sor, Languages < RefCounted)
A játék nyelvei.
prepare 245, guess 258, choose 262

### scripts/level_room.gd (383 sor, LevelRoom < Node2D)
Egy pálya: a területe, a talaja, a platformjai (síkban) és a látványa (térben).
_ready 70, prepare 75, _with_line 94, _build 107, floor_height 112, set_raytracing 117, ground 122, platform 132, _solid 138, door_point 150, _smoke 159, sign_post 184, _notification 192, _reach 210, _unseen 217, put 225, _piece 261, _flat 272, glass_look 279, scatter 287, _cells 317, _many 353, _stand 366, foe 376, company 381

### scripts/level_stage.gd (370 sor, LevelStage < Node3D)
A pálya térbeli színpada: kamera, fény, ég, és Lamby képe a térben.
set_hdr 61, _ready 96, show_rig 170, set_mood 179, _light_up 186, aim_at 211, set_quality 218, set_lines 225, _fit_lines 230, set_sharpen 244, set_details 250, shade 259, has_shade 263, set_raytracing 267, _smooth_edges 275, _process 289, _show_inside 354, on_screen 368

### scripts/machine_care.gd (230 sor, MachineCare < Node)
Játék közben figyeli a gépet, és a térbeli kép felbontását ahhoz igazítja, amennyit a videókártya épp bír: ha késik a kép, kicsit kisebben rajzol, ha van tartalék, visszanő.
_init 47, _ready 51, builders 59, free_memory 65, manage 70, new_place 80, lines 90, _climbs 95, set_ladder 102, _show 112, _forget 116, _notification 124, _process 129, goal 170, judge 178, _go 211, _feel_heat 221

### scripts/magic_burst.gd (203 sor, MagicBurst < Node2D)
Látványos varázslat: töltés, repülés, robbanás.
_ready 30, _physics_process 39, _steer 85, _enemies_within 98, _draw 105, _draw_charge 115, _draw_flight 145, _draw_blast 164, _draw_orb 186, _draw_lightning 193

### scripts/main_game.gd (32 sor, MainGame < Node2D)
_ready 18, start_shield 25, _on_heal_requested 30

### scripts/mole_man.gd (510 sor, MoleMan < ShopFolk)
A vakondember: zömök kőműves sárga sisakban, láthatósági mellényben, a bontócsákányára támaszkodva.
stand 73, play 93, _process 98, _pose 126, _aim 216, _reach 223, _bone 242, _show 251, _loft 260, _legs 273, _body 288, _vest 318, _build_head 344, _helmet 392, _arm 439, _pickaxe 486

### scripts/mountain_hut.gd (186 sor, MountainHut < RefCounted)
Menedékház, valódi hegyi házak mintájára: kőből rakott alsó szint, fölötte deszkafal, meredek tető, kis ablakok piros spalettával, terasz, és acélsodrony, ami a sziklához köti.
build 14, _ccw 89, _arch 98, _window 105, _cable 121, _yard 132, sign_text 176

### scripts/outdoor_room.gd (576 sor, OutdoorRoom < LevelRoom)
Szabadtéri pálya: füves talaj ösvénnyel, dombok, erdő, növényzet.
_prepare 47, _paint 62, _grain 67, _earth_color 72, _turf 87, _bulge 92, _ground_height 102, floor_height 107, _floor 112, _bank 120, _trail 129, _round 134, _trail_gap 146, _ground_material 160, _trail_stones 195, _meadow 211, _peaks 243, _woods 258, _plant 328, _tree_hull 348, _card 357, _shadows 366, _grass 374, _far_grass 389, _again 411, _near_and_far 418, _tuft 430, _sow 435, _flowers 450, _shrubs 493, _bushes 539, _mushrooms 548, _pebbles 562

### scripts/place_music.gd (43 sor, PlaceMusic < AudioStreamPlayer)
A szabadtéri pályák zenéje.
_init 17, go_to 23, _process 35

### scripts/player_controller.gd (476 sor, PlayerController < CharacterBody2D)
Futás, ugrás, úszás, guggolás, leugrás a platformról, elrugaszkodás a faltól és duplakoppos Dash.
Jelek: pushed_off_wall, struck, drained
_ready 93, set_move_left 106, set_move_right 112, set_move_down 119, request_jump 123, lead 130, calm_down 137, calm_down_softly 146, strike 153, hold 165, release 171, is_held 175, can_be_held 179, drain 184, soreness 190, is_led 196, is_dashing 200, is_crouching 204, is_swimming 208, is_wet 213, is_under 218, half_height 223, wish 228, _depth 233, _swim 239, wall_side 278, _touch_wall 283, _push_off_wall 291, _platform_below 302, _sieve 310, _drop_through 315, _finish_drop 325, _set_crouch 344, _curl 356, _register_tap 371, _physics_process 384

### scripts/player_health.gd (33 sor, PlayerHealth < Node)
Lamby életereje.
Jelek: changed, emptied
hurt 24, heal 29

### scripts/player_hud.gd (420 sor, PlayerHUD < CanvasLayer)
Jelek: move_left_changed, move_right_changed, move_down_changed, move_changed, jump_requested, attack_held_changed, attack_requested, aim_changed, slot_selected, heal_requested, act_requested
_enter_tree 57, _exit_tree 63, _ready 67, _notification 119, _needs_settings_button 142, settings 146, _on_orientation_changed 150, _release_held_buttons 156, _update_safe_layout 163, _apply_safe_layout 178, offer 216, show_sign 224, show_touch 229, show_all 238, set_peaceful 245, set_foe 254, say 259, bind_heal_bag 263, bind_shield_controller 279, set_health 298, set_shield 302, carry_flask 308, _add_bag 313, toggle_bag 337, set_things 346, set_countdown 351, set_shield_filling 360, _set_bar_value 368, weapon 373, next_weapon 377, _on_charges_changed 383, _on_heal_applied 395, _on_heal_denied 399, _on_shield_started 403, _on_shield_tick 411, _on_shield_ended 417

### scripts/player_rig.gd (235 sor, PlayerRig < Node2D)
Csak látvány: fej, test, karok, lábak rugós utánlengéssel.
_ready 37, _physics_process 44, _animate_torso 78, _targets 112, _draw 132, _arm 148, _leg 153, _wool 158, _neck 174, _head 181, _draw_dust 207, _dot 217, _limb 222

### scripts/player_rig_3d.gd (2257 sor, PlayerRig3D < Node2D)
3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
_ready 285, set_quality 347, _fit_resolution 353, select_slot 367, preview_aim 372, hold_attack 380, _led 392, _charging 396, _hold_spell 402, _aim_at 417, reach_out 424, is_fighting 431, attack 436, _build 461, _mesh_node 518, _process 529, leave_canvas 539, is_swimming 543, picture 547, view_rid 551, rest 556, stand_in 562, light_inside 576, shown_at 584, shown_depth 589, side 594, head_at 599, _glide 603, _physics_process 608, _feel_water 800, _wear_mask 850, _pose_mask 885, _mask_hold 899, _bank 904, _feel_wet 923, _shiver 970, _feel_slope 977, _touch_wall 993, _on_pushed_off_wall 1008, _wall_point 1016, _hand_on_wall 1027, _fit_space 1036, _swing_ears 1062, _ear_hold_point 1122, _peek_angle 1135, _limit_swing 1141, _animate_dash 1151, _live 1164, _advance_action 1207, _redraw_trail 1233, _blade_room 1241, _carry_sabre 1255, _scabbard_place 1271, _sabre_hand 1284, _arc 1299, _place_sabre 1305, _hang_sheath 1359, _gather_body 1375, _push_ears 1398, _wall_grip 1435, _held_basis 1442, _slash_hits 1447, _slash_span 1474, _blade_at 1479, _action_hand 1487, _slash_hand 1505, _slash_angle 1524, _slash_weight 1542, _on_screen 1556, _elevation 1562, _draw_trail 1566, _build_sabre 1601, _blade_mesh 1619, _scabbard_mesh 1641, _box 1672, _targets 1683, _trailing 1777, _creep_step 1790, _creep_weight 1803, _stride 1807, _pose 1831, _swing_scarf 1913, _float_speed 2006, _turn_scarf 2019, _place_in_space 2038, _scarf_rods 2043, _pose_scarf 2057, _draw_scarf 2086, _scarf_strip 2099, _strip_rows 2132, _limb_basis 2154, _joint 2161, _bend 2169, _limb 2177, _limb_mesh 2186, _between 2221, _capsule 2228, _paint 2240, _outline 2251

### scripts/player_shield.gd (28 sor, PlayerShield < Node)
Lamby pajzsa: az életcsík folytatása, annyi, mint három osztás az életen.
Jelek: changed
charge 19, absorb 24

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

### scripts/room_world.gd (804 sor, RoomWorld < Node2D)
A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
Jelek: loaded
_ready 97, _on_struck 124, _on_drained 129, _fall 135, mend 159, _on_heal_requested 164, _recover 171, _load_all 190, tune 200, _tune 213, _cover 222, _uncover 233, _build_all 245, _build_more 284, _look 294, probe 301, _exit_tree 310, enter 323, _place 354, _physics_process 364, _mind_signs 425, _mind_folk 444, _mind_finds 461, _end_talk 476, _talk_on 485, act 499, _near_exit 537, _outside 545, _cross 550, _surface 578, _on_scene 590, _bars 615, _climb 635, _come_down 644, _start_walk 656, _follow_path 663, _end_walk 692, steer 700, _go_in 707, _on_left 729, _go_out 736, _settle 759, _process 769

### scripts/rooms/arena_room.gd (109 sor, ArenaRoom < CaveRoom)
Az óriási terem a barlang végén: itt él a páncélos rákszörny (CrabGiant), nála van a víztemplom kulcsa.
_plan 18, _has_well 46, _place_lights 50, _landmarks 57, _obstacles 76, _frogs 80, _siege 88, _notification 94, foe 99, blasted 103, company 107

### scripts/rooms/cave_room.gd (1462 sor, CaveRoom < LevelRoom)
Víz alatti barlang a falu alatt; a tó fenekéről vezet ide az út, és a falu kútjának az aljánál ér véget.
Jelek: jolt, scene
_plan 107, _build 115, _landmarks 153, _obstacles 157, _cave_look 161, floor_height 169, murk 174, out_of_weeds 187, in_hall 207, in_den 212, light_at 217, _has_well 233, _lit 237, _collect_walls 242, _place_lights 261, _depth 286, _wall_tone 303, _rock 307, _lip 354, _rock_at 380, _rock_tone 384, _flattest 389, _plain_rock 404, _front_tone 432, _things 439, _crystals 504, _collar 519, _crystal 537, _facet 558, _set_shards 569, _glow 605, _dripstone 610, _drip 684, _spike 696, _bones 716, _wall_z 750, _fossil 770, _weeds 818, _village 860, _floor_bits 940, _bucket 972, _own_look 983, _frogs 989, _lurkers 1012, _plant_light 1052, blasted 1059, sip 1064, shred 1070, _notification 1074, _blockage 1090, _fish 1099, free_spot 1109, blow 1118, check_cleared 1129, _stage_drop 1152, puff 1196, _wisp 1202, cloud 1224, may_attack 1236, _siege 1253, _lift 1305, gave_up 1314, watch_place 1321, slam 1339, _physics_process 1348, _draw_wisp 1368, _draw 1374, _spears 1415, player 1424, stage_of 1429, throw_spear 1433, loose_spear 1441

### scripts/rooms/dig_room.gd (781 sor < OutdoorRoom)
Dombtető az erdő fölött.
_build 38, _cut 74, _batter 79, _foot 84, _floor 88, _brow 100, _ground_height 105, _bank 117, _trail_gap 122, _tuft 128, _earth_color 134, _layer 151, _terrain 159, _section 207, _valley 226, _plants 262, _lone_trees 288, _shape_stone 312, _stone_reach 327, stone_left 336, _block 347, _stone 358, _cracks 391, _stone_tone 412, _rubble 422, _on_wall 444, _wall_details 449, _outcrop 491, _block_of 536, _shoring 544, _lantern 591, _works 608, _fence 645, _trestle 661, _board 676, _barrow 700, _things 736, _shovel 753, _mole 766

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

### scripts/rooms/lake_room.gd (880 sor < OutdoorRoom)
Tavas pálya: part az erdő szélén, hosszú, nagyon mély tó úszó rönkökkel (felülről nem látszik az alja), a túlsó oldalon egy hatalmas hegy, félúton menedékházzal.
_build 50, _cliff 101, _slope_at 116, _paint 123, _turf 148, _rock_color 152, _terrain 167, _bulge 186, _crag 196, _mountain 208, _ground_height 249, _bank 261, _far_lands 265, _forest 274, _ledge_flowers 286, _far_shore 300, _distant_tuft 367, _edging 385, _silt 398, _growth 409, _stalk 495, _bed 506, _cave 514, _soil_face 628, _deep_ledges 684, _logs 711, _log 731, _hoop 748, _perches 759, _icicles 784, _perch_tufts 795, _water 804, set_raytracing 862, _water_part 867

### scripts/rooms/shop_room.gd (1013 sor, ShopRoom < LevelRoom)
A bolt belseje.
Jelek: left
_build 101, _own_look 129, arrive 138, steer 164, offer 169, act 179, speech 193, _near 197, view 205, foot 210, shown_heading 217, stand 222, glance 227, light_on_figure 234, step 245, _free_way 292, _follow_path 306, _is_free 321, _height 329, _map 334, _cell 344, _walk_to 356, _is_clear 371, _aim 381, _process 393, _play 414, _beat_now 421, _smith_works 430, _light 449, _people 475, _shell 505, _workshop 605, _horseshoe 719, _counter 728, _goods 764, _shelf_thing 793, _bottle 819, _jar 827, _pot 835, _cheese 843, _scales 855, _box_crate 872, _sack 895, _pumpkin 904, _floor_things 915, _lamp 966, _rug 983, _diamond 1011

### scripts/rooms/town_room.gd (475 sor < OutdoorRoom)
Lamby városa: békés kisváros óratoronnyal, bolttal és gyakorlótérrel, körülötte alacsony kőfal.
put 36, _trim 43, _build 69, _plan 108, _level 157, _slope 162, _ground_height 170, _is_free 182, _is_taken 193, _houses 204, _yards 303, _shop_front 372, _city_gate 387, _street 415

### scripts/sabre_guard.gd (166 sor, SabreGuard < RefCounted)
A szablya szilárd tárgyként viselkedik: a penge kikerüli a figura testét, a puha füleket pedig eltolja az útjából.
clear 27, add 34, settle 43, clear_ear 92, ear_free 126, _ear_rods 130, _mirror 139, _ear_depth 144, clear_point 161

### scripts/sand_bed.gd (86 sor, SandBed < MeshInstance3D)
Az óriási terem homokja.
build 20, begin 60, dent 69, _physics_process 79

### scripts/sand_spray.gd (93 sor, SandSpray < MultiMeshInstance3D)
A fölvert homok: csomók, amiket a rák lába és teste kihány, és iszapfelhők, amik utána még sokáig állnak a vízben.
_init 13, begin 32, lit 37, fling 42, haze 51, _physics_process 58

### scripts/screen_iris.gd (60 sor, ScreenIris < CanvasLayer)
Az egész képernyőt eltakaró fekete, amin egy kör alakú nyílás szűkül vagy tágul.
_ready 14, close 25, open 30, is_closed 35, is_open 39, aim 44, _process 56

### scripts/shade_map.gd (118 sor, ShadeMap < SubViewport)
A pálya álló dolgainak árnyéktérképe: egy kép a nap felől nézve, a távolságokkal (shade_caster.gdshader).
look 31, _init 38, _ready 55, set_detail 60, refresh 67, follow 72, _aim 92, _row 116

### scripts/shake_spray.gd (70 sor, ShakeSpray < MultiMeshInstance3D)
Bent, a szobában: a vizes Lambyről szétrepülő cseppek, amikor megrázza magát.
_init 15, burst 38, _process 45

### scripts/sharp_view.gd (91 sor, SharpView < CanvasLayer)
Éles nagyítás: amíg be van kapcsolva, a pálya térbeli képe egy kisebb, külön nézetbe készül, és a shaders/sharp_view.gdshader nagyítja a kijelzőre.
_init 21, build 27, set_up 49, _choose 66, active 73, spent 78, measure 86

### scripts/shield_timer_controller.gd (91 sor, ShieldTimerController < Node)
Jelek: shield_started, shield_tick, shield_ended
start_shield 30, cancel_shield 66, _process 72, _end_shield 87

### scripts/shop_folk.gd (292 sor, ShopFolk < Node3D)
A bolt két embere: az eladónő és a férje, a dagi kovács.
_init 38, crown 44, _process 48, swing 71, _part 81, _turned 90, _apron 106, _rod 124, _patch 129, _face_eyes 136, be_seller 148, be_smith 204, _build_arm 261

### scripts/slime.gd (259 sor, Slime < RailEnemy)
Kis, lágy slime macifülekkel: egy vízi virág hajtásán nő, és ha Lamby közel megy, vidáman utánaszökdécsel és rátapad.
_init 39, _ready 43, ball 47, _bear 62, _bubble 74, settle 88, begin 103, is_alive 112, hit 116, pop 122, wake 130, shake_off 136, climb 144, step 150, _chase 202, _show 236, _physics_process 253, _draw 257

### scripts/slime_bloom.gd (355 sor, SlimeBloom < RailEnemy)
Két vízi virág egymás mellett, mindegyiknek három hajtása van, és mindegyiken egy kis slime nő.
_init 49, _ready 53, settle 57, begin 82, is_big 93, is_alive 97, hit 102, stuck 124, may_stick 129, may_pop 134, splash 142, _physics_process 147, home_of 207, _smother 212, _draw 252, _draw_air 265, _ring 332, _tube 343, lean 351

### scripts/slime_plant.gd (148 sor, SlimePlant < RefCounted)
A slime-ok növénye PreasePow rajza szerint: két nagy, erezett levél, három hajló szár, a végükön hegyes levélgallér és apró, derengő bibék.
add 27, mesh 37, _point 51, _sheet 63, _leaf 85, _stem 107, _petal 133, _bead 142

### scripts/snare_weed.gd (449 sor, SnareWeed < RailEnemy)
Rejtőző hínár: olyan, mint a többi, amíg Lamby a közelébe nem ér.
_init 62, _ready 66, settle 70, begin 87, is_alive 106, holds 110, hit 114, _free 131, _go 137, _rest 151, _exit_tree 157, _physics_process 163, _squeeze 219, _pick_wall 242, _swing 257, _move 281, _coil 348, _show 368, _shreds 379, _draw 384, _mesh 390, _quad 444

### scripts/soft_glow.gd (22 sor, SoftGlow < MeshInstance3D)
Lágy ragyogás egy világító dolog (gomba, slime) körül.
_init 10

### scripts/solid_mesh.gd (773 sor, SolidMesh < RefCounted)
Térbeli formákat gyűjt egyetlen hálóba: dobozt, csövet, sziklát, talajt.
sway 69, tri 76, _kind 96, _on_surface 103, cell 116, flutter 121, card 127, quad 143, face 149, beam 157, done 164, box 193, prism 208, tube 230, ball 259, rock 277, ledge 302, shrub 339, bloom 399, _heart 435, spruce 456, _tiers 491, spruce_dice 496, tuft 505, pane 530, shine 552, _corner 561, count 571, box_around 576, points 586, puff 591, mesh 597, slices 606, front 644, drop 672, copy 696, _picked 723, _surface 745, _arrays 757

### scripts/spruce_card.gd (101 sor, SpruceCard < RefCounted)
Távoli fenyők: fánként egy keskeny lap, rajta a részletes fa képe.
forest 27, _make 54, _card 79, _hull 96

### scripts/spruce_tree.gd (255 sor, SpruceTree < RefCounted)
Lucfenyő, az igazi fa felépítését követve: örvökben álló, közel vízszintes ágak felkunkorodó véggel és rövid, előreálló hajtásokkal, az örvök között kisebb ágak; a felső ágak a csúcs felé törnek.
look 34, leaves 45, grown 56, trunk 70, tall 84, foot 89, stem 102, _plate 131, _plain_trunk 152, grow 160, _branch 206, _spray 231

### scripts/step_variety.gd (68 sor, StepVariety < RefCounted)
Nincs két egyforma futólépés: mindegyik kicsit máshová ér le, más magasra lendül, és más az üteme.
advance 38, _new_step 53, _passed 66

### scripts/swim_motion.gd (221 sor, SwimMotion < RefCounted)
Lamby úszómozdulatai: mit csinál a törzse, a karja és a lába a víz alatt.
advance 44, pulling 66, _step 73, _hump 78, _mix 82, lean 87, trunk 92, shift 103, head_shift 107, stretch 112, nod 117, drift 122, _ripple 131, _flutter 139, _leg 146, _tuck 166, foot 171, point 181, hand 190, scarf 205, _along 211

### scripts/thought_bubble.gd (94 sor, ThoughtBubble < Node2D)
Gondolatbuborék: Lamby arról ábrándozik, hogy simogatják a plüssét.
_ready 22, update 36, _draw 48, _pop 66, _draw_dream 71

### scripts/town_house.gd (634 sor, TownHouse < RefCounted)
A város házai: vakolt fal favázzal, meredek tető, boltíves ajtó, kis ablakok.
shell 14, pipe_side 86, chimney_span 91, chimney 104, _far_pipe 121, _verge 143, tiles 152, _wash 216, _ridge 223, door 259, window 273, flower_box 305, _far_flowers 332, balcony 344, wall_lamp 386, clock_face 397, clock_tower 401, spire 433, _shingles 468, fence 503, wall 514, post 554, gate 568, gate_leaf 583, dummy 611, sign_text 624

### scripts/town_things.gd (323 sor, TownThings < RefCounted)
Az utca és az udvarok tárgyai: lámpa, kút, vödör, hordó, zöldséges láda, kaptár, virágok.
lamp 16, barrel 52, bucket 62, _same 95, well 103, _well_roof 152, crate 171, _goods 215, geranium 256, hive 273, apiary 301

### scripts/turning_part.gd (13 sor, TurningPart < MeshInstance3D)
Lassan forgó alkatrész, például a szélmalom vitorlája.
_process 9

### scripts/washing_line.gd (365 sor, WashingLine < Node3D)
Ruhaszárító igazi fizikával: a kötél és a ruhák pontokból állnak, amiket a gravitáció húz és a szél fúj, és a hosszuk tartja össze őket (Verlet-lépés, utána távolsági kényszerek).
build 63, _room 119, _hang 124, _point 163, _bend 169, _tie 175, poles 182, _exit_tree 192, _wait 196, _process 202, _advance 228, _topology 298, _weave 322, _show 362

### scripts/water_blast.gd (93 sor, WaterBlast < Node2D)
A varázslat robbanása a víz alatt: az üreg kitágul, túllendül, a víz nyomása visszaroppantja, aztán még egyet lüktet, ahogy az igazi víz alatti robbanásoknál.
burst 21, _ready 29, opening 45, _physics_process 53, _spray 78, _draw 84, _exit_tree 91

### scripts/water_bubbles.gd (77 sor, WaterBubbles < Node2D)
Buborékok a vízben: a szereplők lélegzése, a mozgásuk és a penge nyoma.
_ready 19, breathe 26, fizz 32, count 36, _physics_process 40, _redraw 58, _draw 65, _bubble 73

### scripts/water_fx.gd (157 sor, WaterFx < Node2D)
Buborékok a víz alatt, csobbanás és gyűrűk a felszínen, és ezek hangja.
_ready 21, _physics_process 27, _redraw 74, breathe 82, blade 88, trail 98, pull 105, count_up 111, _paddle 117, _splash 128, _draw 142

### scripts/water_sound.gd (93 sor, WaterSound < Node)
A víz hangjai: zúgás, amíg a feje a víz alatt van, csobbanás beugráskor, zubogás kiugráskor, karcsapás.
_ready 29, enter 46, leave 51, stroke 55, dive 60, _play_tune 76, _play 89

### scripts/water_splash.gd (63 sor, WaterSplash < BackBufferCopy)
Csobbanás a víz felszínén: gallér és korona csap föl, a nyelvei kerek cseppekre szakadnak, aztán vízoszlop szökken utánuk, a végén gyűrűk és habcsipke marad.
burst 24, _ready 32, _scale 43, _process 47, _draw 57

### scripts/water_temple.gd (342 sor, WaterTemple < Node3D)
A víztemplom homlokzata az óriási terem végében: lépcső, oszlopsor, kétszárnyú kapu, fölötte a víz jele.
build 33, _dome 175, _statue 194, _add 209, _glow 219, _doors 228, _marks 256, offer 297, unlock 304, _physics_process 317

### scripts/water_zone.gd (39 sor, WaterZone < RefCounted)
Egy tó vagy medence a pályán: hol van benne víz, és hol a felszíne.
_init 11, hollow 17, holds 25, depth 30

### scripts/weather.gd (62 sor, Weather < Node)
Az időjárás: mikor esik, mennyire vizes a talaj, és mekkora a szél.
_enter_tree 28, _process 33, wind_at 52, blow 57

### scripts/wood_sign.gd (196 sor, WoodSign < RefCounted)
Mesebeli útjelző: rönk oszlop, rajta vastag, domború deszkák kiemelkedő betűkkel, az oszlopon kötéltekercs.
build 14, _post 36, _plank 51, _letters 129, _nails 177, _winding 184

### scripts/woodland_room.gd (278 sor, WoodlandRoom < OutdoorRoom)
Az erdei szobák közös alapja: fák, aljnövényzet, páfrány, patak, sziklás letörések.
_ways 26, _earth_color 35, _ground_height 41, _take 45, _is_open 49, _trees 57, _young 67, _thicket 85, _log 100, _perch 113, _rocks 120, _stump 132, _fallen 138, _uprooted 147, _crags 158, _sunrays 180, _finish 196, _litter 221, _ferns 250

### scripts/yard_hen.gd (290 sor, YardHen < Node3D)
Kapirgáló tyúk: sétál, csipeget, néha kotkodácsol, és arrébb szalad, ha Lamby a közelébe fut.
build 44, _enter_tree 81, _settle 85, inside 104, _say 109, _process 121, _night 172, _follow 203, _idle 214, _face 218, _walk 224, _roam 237, _spread 279
