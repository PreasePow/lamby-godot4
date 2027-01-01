# Kódtérkép

A `tools/terkep.py` írja, kézzel ne szerkeszd. A függvények neve után a sorszám áll: elég azt a részt megnyitni.
A fájlok szerepe részletesebben: [DOKUMENTACIO.md](DOKUMENTACIO.md).

### scripts/body_space.gd (151 sor, BodySpace < RefCounted)
Mennyi hely van a figura körül.
_init 35, sense 41, _foresee 73, _height 92, _wall 100, _is_one_way 113, is_tight 121, duck 131, rubbing 141, ahead 149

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

### scripts/clock_hands.gd (26 sor, ClockHands < Node3D)
Az óratorony mutatói: a játékvilág idejét mutatják.
build 10, _process 20

### scripts/contact_shadow.gd (20 sor, ContactShadow < MeshInstance3D)
Egy mozgó figura árnyéka a földön.
under 7

### scripts/creature_voice.gd (40 sor, CreatureVoice < RefCounted)
A víz alatti lények hangjai.
busy 17, play 21

### scripts/dash_fx.gd (115 sor, DashFx < Node2D)
Dash látványa: utóképek, fénycsík, lökéshullám és por.
setup 26, update 34, _capture 72, _kick_dust 83, _draw 89

### scripts/day_clock.gd (81 sor, DayClock < Node)
A játékvilág órája: múlik az idő, és ezzel változik a fény, az ég és a pára.
_enter_tree 12, _process 16, running_hour 21, night 26, _dusk 31, _sun_power 35, _moon_power 39, mood_now 44

### scripts/deep_frog.gd (1337 sor, DeepFrog < RailEnemy)
Mélységi béka: a barlang nagy termében tanyázó, csontsovány, dülledt szemű lény, félig béka, félig hal.
_by 128, life 133, skin 137, _init 148, _ready 153, settle 158, begin 167, is_alive 189, is_over 194, hit 198, shove 222, pry 238, _go 246, _draw 256, _physics_process 260, _breathe 280, _watch 291, _act 320, _hunger 467, _on_path 474, _force 485, _look_on 548, _keep_away 563, _steer 569, now_moving 603, _move 607, _sink 652, _convulse 677, _quake 689, _smooth 697, _spring 702, _pose 708, _straighten 727, _wanted_heading 744, _bend_spine 759, _muscle_bend 841, _place_bones 877, _look_at_prey 969, _tongue 995, _frame_at 1028, _hold 1037, _turn 1044, _set_moved 1049, _arms 1056, _legs 1189, _limb 1246, _axes 1290, _build 1298, _spear_node 1329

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

### scripts/follow_camera.gd (157 sor, FollowCamera < Camera2D)
A játékost követő kamera.
_ready 44, snap 52, look_at_point 69, jolt 78, let_go 82, closeness 87, _physics_process 91, _goal 123, _turn 130, _inside 138, _damp 151

### scripts/forest_things.gd (215 sor, ForestThings < RefCounted)
Az erdő tárgyai: sziklatömbök, letörések, kidőlt fák gyökértányérral, tuskók, holt fa, farakás.
boulder 15, crag 58, trunk 84, shelf 106, uprooted 121, stump 166, snag 181, woodpile 201

### scripts/glow_mushroom.gd (62 sor, GlowMushroom < Node3D)
Egy leszedhető gombacsokor kalapjai; a szárak csonkja a falon marad.
build 15, _ready 28, pick 32, _process 44

### scripts/heal_bag.gd (48 sor, HealBag < Node)
Jelek: charges_changed, heal_applied, heal_denied
_ready 20, refill 25, use_charge 37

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

### scripts/landscape.gd (220 sor, Landscape < RefCounted)
Térbeli talaj a pálya járható vonalából.
_init 25, rough 33, lip 38, strip 43, front 82, _sew 120, field 141, rim 173, height_at 215

### scripts/languages.gd (258 sor, Languages < RefCounted)
A játék nyelvei.
prepare 233, guess 246, choose 250

### scripts/level_room.gd (371 sor, LevelRoom < Node2D)
Egy pálya: a területe, a talaja, a platformjai (síkban) és a látványa (térben).
_ready 68, prepare 73, _with_line 92, _build 105, floor_height 110, set_raytracing 115, ground 120, platform 130, _solid 136, door_point 148, _smoke 157, sign_post 182, _notification 190, _reach 208, _unseen 215, put 223, _piece 259, _flat 270, glass_look 277, scatter 285, _cells 315, _many 351, _stand 364

### scripts/level_stage.gd (341 sor, LevelStage < Node3D)
A pálya térbeli színpada: kamera, fény, ég, és Lamby képe a térben.
_ready 87, show_rig 152, set_mood 161, _light_up 168, aim_at 193, set_quality 200, set_lines 207, _fit_lines 212, set_details 221, shade 230, has_shade 234, set_raytracing 238, _smooth_edges 246, _process 260, _show_inside 325, on_screen 339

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

### scripts/player_hud.gd (350 sor, PlayerHUD < CanvasLayer)
Jelek: move_left_changed, move_right_changed, move_down_changed, move_changed, jump_requested, attack_held_changed, attack_requested, aim_changed, slot_selected, heal_requested, act_requested
_enter_tree 50, _exit_tree 56, _ready 60, _notification 103, _needs_settings_button 124, settings 128, _on_orientation_changed 132, _release_held_buttons 138, _update_safe_layout 145, _apply_safe_layout 160, offer 198, show_sign 206, show_touch 211, show_all 220, set_peaceful 227, say 236, bind_heal_bag 240, bind_shield_controller 256, set_health 275, set_shield 279, carry_flask 285, set_shield_filling 290, _set_bar_value 298, weapon 303, next_weapon 307, _on_charges_changed 313, _on_heal_applied 325, _on_heal_denied 329, _on_shield_started 333, _on_shield_tick 341, _on_shield_ended 347

### scripts/player_rig.gd (235 sor, PlayerRig < Node2D)
Csak látvány: fej, test, karok, lábak rugós utánlengéssel.
_ready 37, _physics_process 44, _animate_torso 78, _targets 112, _draw 132, _arm 148, _leg 153, _wool 158, _neck 174, _head 181, _draw_dust 207, _dot 217, _limb 222

### scripts/player_rig_3d.gd (2251 sor, PlayerRig3D < Node2D)
3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
_ready 284, set_quality 346, _fit_resolution 352, select_slot 366, preview_aim 371, hold_attack 379, _led 391, _charging 395, _hold_spell 401, _aim_at 416, reach_out 423, is_fighting 430, attack 435, _build 460, _mesh_node 515, _process 526, leave_canvas 536, is_swimming 540, picture 544, view_rid 548, rest 553, stand_in 559, light_inside 573, shown_at 581, shown_depth 586, side 591, head_at 596, _glide 600, _physics_process 605, _feel_water 796, _wear_mask 846, _pose_mask 881, _mask_hold 895, _bank 900, _feel_wet 919, _shiver 966, _feel_slope 973, _touch_wall 989, _on_pushed_off_wall 1004, _wall_point 1012, _hand_on_wall 1023, _fit_space 1032, _swing_ears 1058, _ear_hold_point 1118, _peek_angle 1131, _limit_swing 1137, _animate_dash 1147, _live 1160, _advance_action 1203, _redraw_trail 1229, _blade_room 1237, _carry_sabre 1251, _scabbard_place 1267, _sabre_hand 1279, _arc 1294, _place_sabre 1300, _hang_sheath 1354, _gather_body 1370, _push_ears 1393, _wall_grip 1430, _held_basis 1437, _slash_hits 1442, _slash_span 1469, _blade_at 1474, _action_hand 1482, _slash_hand 1500, _slash_angle 1519, _slash_weight 1537, _on_screen 1551, _elevation 1557, _draw_trail 1561, _build_sabre 1596, _blade_mesh 1614, _scabbard_mesh 1636, _box 1667, _targets 1678, _trailing 1772, _creep_step 1785, _creep_weight 1798, _stride 1802, _pose 1826, _swing_scarf 1908, _float_speed 2001, _turn_scarf 2014, _place_in_space 2033, _scarf_rods 2038, _pose_scarf 2051, _draw_scarf 2080, _scarf_strip 2093, _strip_rows 2126, _limb_basis 2148, _joint 2155, _bend 2163, _limb 2171, _limb_mesh 2180, _between 2215, _capsule 2222, _paint 2234, _outline 2245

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

### scripts/room_world.gd (787 sor, RoomWorld < Node2D)
A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
Jelek: loaded
_ready 94, _on_struck 120, _on_drained 125, _fall 131, mend 155, _on_heal_requested 160, _recover 167, _load_all 179, tune 189, _tune 202, _cover 211, _uncover 222, _build_all 234, _build_more 273, _look 283, probe 290, _exit_tree 299, enter 312, _place 342, _physics_process 352, _mind_signs 410, _mind_folk 429, _mind_finds 446, _end_talk 461, _talk_on 470, act 484, _near_exit 522, _outside 530, _cross 535, _surface 563, _on_scene 575, _bars 598, _climb 618, _come_down 627, _start_walk 639, _follow_path 646, _end_walk 675, steer 683, _go_in 690, _on_left 712, _go_out 719, _settle 742, _process 752

### scripts/rooms/cave_room.gd (1335 sor, CaveRoom < LevelRoom)
Víz alatti barlang a falu alatt; a tó fenekéről vezet ide az út, és a falu kútjának az aljánál ér véget.
Jelek: jolt, scene
_build 84, _cave_look 122, floor_height 130, murk 135, out_of_weeds 148, in_hall 168, light_at 173, _lit 189, _collect_walls 194, _place_lights 213, _depth 234, _wall_tone 250, _rock 254, _rock_at 300, _rock_tone 304, _flattest 309, _plain_rock 324, _front_tone 352, _things 359, _crystals 423, _collar 438, _crystal 456, _facet 477, _set_shards 488, _glow 524, _dripstone 529, _drip 603, _spike 615, _bones 635, _wall_z 669, _fossil 689, _weeds 737, _village 779, _floor_bits 859, _bucket 891, _own_look 902, _frogs 908, _lurkers 920, shred 949, _notification 953, _blockage 967, _fish 976, free_spot 986, blow 995, check_cleared 1006, _stage_drop 1028, puff 1069, _wisp 1075, cloud 1097, may_attack 1109, _siege 1126, _lift 1178, gave_up 1187, watch_place 1194, slam 1212, _physics_process 1221, _draw_wisp 1241, _draw 1247, _spears 1288, player 1297, stage_of 1302, throw_spear 1306, loose_spear 1314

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

### scripts/shop_folk.gd (292 sor, ShopFolk < Node3D)
A bolt két embere: az eladónő és a férje, a dagi kovács.
_init 38, crown 44, _process 48, swing 71, _part 81, _turned 90, _apron 106, _rod 124, _patch 129, _face_eyes 136, be_seller 148, be_smith 204, _build_arm 261

### scripts/slime.gd (258 sor, Slime < RailEnemy)
Kis, lágy slime macifülekkel: egy vízi virág hajtásán nő, és ha Lamby közel megy, vidáman utánaszökdécsel és rátapad.
_init 37, _ready 41, ball 45, _bear 60, _bubble 74, settle 88, begin 102, is_alive 111, hit 115, pop 121, wake 129, shake_off 135, climb 143, step 149, _chase 201, _show 235, _physics_process 252, _draw 256

### scripts/slime_bloom.gd (339 sor, SlimeBloom < RailEnemy)
Két vízi virág egymás mellett, mindegyiknek három hajtása van, és mindegyiken egy kis slime nő.
_init 41, _ready 45, settle 49, begin 71, is_big 82, is_alive 86, hit 91, stuck 113, may_stick 118, may_pop 123, splash 131, _physics_process 136, home_of 196, _smother 201, _draw 237, shoots 264, flower 274

### scripts/snare_weed.gd (431 sor, SnareWeed < RailEnemy)
Rejtőző hínár: olyan, mint a többi, amíg Lamby a közelébe nem ér.
_init 54, _ready 58, settle 62, begin 79, is_alive 98, holds 102, hit 106, _free 123, _go 129, _rest 143, _exit_tree 149, _physics_process 155, _squeeze 204, _pick_wall 224, _swing 239, _move 263, _coil 330, _show 350, _shreds 361, _draw 366, _mesh 372, _quad 426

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

### scripts/washing_line.gd (364 sor, WashingLine < Node3D)
Ruhaszárító igazi fizikával: a kötél és a ruhák pontokból állnak, amiket a gravitáció húz és a szél fúj, és a hosszuk tartja össze őket (Verlet-lépés, utána távolsági kényszerek).
build 63, _room 119, _hang 124, _point 163, _bend 169, _tie 175, poles 182, _exit_tree 192, _wait 196, _process 202, _advance 227, _topology 297, _weave 321, _show 361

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
