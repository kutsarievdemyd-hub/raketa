// 18 світів × 20 островів. Рядок: English|Українська|розкладка|головні фігури
// G велетень, V село, D двобій, R кільце, S вежа з фігур, F літає, A армія, T трійка
const W=(id,en,uk,o,rows)=>({id,en,uk,...o,rows:rows.trim().split('\n').map(r=>{const [e,u,l,h]=r.trim().split('|');return{en:e,uk:u,l,h:h.split(',')}})});
export const WORLDS=[
W('meadow','Meadow Kingdom','Лугове королівство',{sky:['#4f9df0','#a8dcff','#fff0d2'],pal:[['#7ccf4e','#8b8fa8','#767a96','#a5df62'],['#9ad24a','#a08468','#8a6f56','#ffe27a'],['#58b868','#8f9a9a','#75807f','#c8f08a'],['#e0b84a','#97745a','#7d5e48','#f5dc7a']],fluid:'#6fdcff',decor:'tree_single_A,tree_single_B,trees_B_small,rock_single_A,rock_single_E,tree_single_B,flower_red,barrel',col:'blue'},`
Windmill Hill|Млинова гора|G|windmill,home_A,sack
Shepherd's Rest|Пастуша стоянка|V|home_A,well,fence,shiba
Cozy Hamlet|Затишний хутір|V|home_A,home_B,well,market
Fox Hollow|Лисяча галявина|G|fox,log,stump
Lumberjack Bluff|Скеля лісорубів|V|lumbermill,resource_lumber,home_A,resource_lumber
River Mill|Річковий млин|G|watermill,home_B,rowboat
Market Day|Базарний день|V|market,market,tent,wheelbarrow,pumpkin
Stag Crown|Оленяча корона|R|stag,deer
Bell Chapel|Дзвінкий храм|G|church,home_A,gravestone
Archer's Perch|Гніздо лучників|V|archeryrange,target,target,tower_A
Iron Forge|Залізна кузня|G|blacksmith,resource_stone,barrel
Barrel Tavern|Таверна-бочка|G|tavern,keg_decorated,table_long_decorated_A
Balloon Festival|Свято повітряних куль|T|balloon,balloon,balloon,market
Knight Barracks|Лицарська казарма|A|barracks,mini_male_a
Goblin Siege|Облога гоблінів|D|tower_catapult,orc_brute,goblin,goblin
Rainbow Farm|Веселкова ферма|G|rainbow,windmill,tractor,cat
Giant Bee Garden|Сад велетенської бджоли|F|bee,flower_red,flower_red,flower_red,home_B
King's Citadel|Королівська цитадель|G|castle,tower_A,tower_B,church
Sword of Legends|Меч легенд|G|greatsword,greekcolumn,monarch
Crown of the World|Корона світу|R|castle,balloon`),
W('desert','Golden Desert','Золота пустеля',{sky:['#ffb45a','#ffe0a0','#fff6df'],pal:[['#f2cf86','#c98a4e','#b0743c','#ffe6ae'],['#eeb06a','#b8603a','#9c4c2e','#ffd08a'],['#f5dfae','#a88a68','#8f7354','#fff2cc'],['#e59a5a','#8c4a3a','#743a30','#ffc27a']],fluid:'#3fd8d0',decor:'cactus,cactus,rock_single_B,rock_single_C,bone_A,vase,oasispalm,rock_small',col:'yellow'},`
Cactus Flats|Кактусова рівнина|R|cactus,rock_tall
Lost Caravan|Загублений караван|V|tent,crates_stacked,barrel_small_stack,tent
Palm Oasis|Пальмовий оазис|R|oasispalm,oasispalm
Bone Dunes|Кістяні дюни|G|bonesarch,skull,cactus
Potter's Rock|Скеля гончарів|R|vase,vase
Sandstone Bazaar|Пісковий базар|V|market,market,tent,vase,coin_stack_medium
Obelisk Row|Алея обелісків|T|obelisk,obelisk,obelisk,vase
Nomad Tower|Вежа кочівників|G|tower_B,tent,campfire
Crab Mirage|Міраж краба|G|crab,oasispalm,starfish
Buried Wreck|Корабель у піску|G|ship,chest,skeleton
Little Pyramid|Мала піраміда|G|pyramid,oasispalm,vase
Dune Racers|Перегони в дюнах|V|race_car,race_car_future,kart_a,kart_c,kart_e
Raptor Canyon|Каньйон рапторів|A|rock_crystalsLargeA,raptor
Guardian Sphinx|Сфінкс-охоронець|G|sphinx,obelisk,vase
Twin Pharaohs|Два фараони|D|anubis,anubis,coin_stack_large
Three Pyramids|Три піраміди|T|pyramid,pyramid,pyramid,oasispalm
Mummy Parade|Парад мумій|A|sphinx,skeleton
Anubis Judgment|Суд Анубіса|G|anubis,goldpile,obelisk,torch_lit
Sultan's Balloons|Кулі султана|T|balloon,balloon,balloon,goldpile
Eye of the Pharaoh|Око фараона|S|pyramid,eyeball,anubis`),
W('jungle','Dino Jungle','Джунглі динозаврів',{sky:['#2f8f7a','#9fe0a8','#f5f0b8'],pal:[['#3f9f4a','#6b5a48','#57483a','#7ad05a'],['#5fae3a','#7a7a66','#646452','#a8d850'],['#2f8a5a','#5a4a44','#483a36','#58c88a'],['#8ab83a','#8a6a4a','#70543a','#d0e06a']],fluid:'#4fe0b0',decor:'jungletree,oasispalm,bush_large,bush,rock_single_D,waterplant_A,waterplant_C,mushroom_red',col:'green'},`
Frog Pond|Жаб'яче болото|G|frog,waterlily_A,waterplant_B
Moai Watch|Варта моаї|T|moai,moai,moai,bush_large
Explorer Camp|Табір дослідників|V|tent,campfire,crates_stacked,tent
Raptor Nest|Гніздо рапторів|A|jungletree,raptor
Totem Circle|Коло тотемів|R|totem,moai
Bamboo Village|Бамбукове село|V|home_A,home_B,totem,well
Snapping Plants|Кусючі рослини|T|venus,venus,venus,frog
Mossy Ruins|Мохові руїни|V|brokencolumn,arch,brokencolumn,column_broken
Triceratops Hill|Гора трицератопса|G|triceratops,jungletree
Goblin Treehouse|Гоблінський дім|G|jungletree,goblin,goblin,barrel
Gorilla Temple|Храм єті джунглів|G|yeti,totem,banana
Banana Republic|Бананова республіка|R|banana,frog
Stone Face Stack|Вежа кам'яних облич|S|moai,moai,moai
Dino Duel|Двобій динозаврів|D|trex,triceratops,bone_A
Mayan Sun Temple|Храм сонця мая|G|mayan,torch_lit,totem
Hunter Pack|Зграя мисливців|A|trex,raptor
Snake Orchid|Зміїна орхідея|G|venus,raptor,crystal_rock
Rex on the Throne|Рекс на троні|S|mayan,trex
Jurassic City|Юрське місто|D|trex,skyscraper_a,car_taxi,car_police
Primal God|Первісний бог|R|mayan,trex`),
W('pirate','Pirate Lagoon','Піратська лагуна',{sky:['#2fa8e8','#9be8f5','#fff3cf'],pal:[['#ffe2a0','#b98a5c','#9c7049','#6cc24a'],['#6cc24a','#a88460','#8c6c4c','#ffe6ae'],['#f7efd8','#8a8f9c','#737885','#8ad86a'],['#ffd0a0','#a0584a','#86483e','#ffe9c0']],fluid:'#2fd6e6',decor:'oasispalm,oasispalm,barrel_small_stack,rock_single_E,starfish,coin_stack_small,barrel,rock_single_C',col:'red'},`
Castaway Shore|Берег потерпілих|V|rowboat,tent,campfire
Barrel Beach|Пляж бочок|R|barrel_small_stack,barrel
Crab Cove|Крабова бухта|A|crab,crab
Lonely Lighthouse|Самотній маяк|G|lighthouse,rowboat,home_A
Shell Bay|Мушлева затока|R|shell,starfish
Smuggler Docks|Порт контрабандистів|V|tavern,crates_stacked,rowboat,barrel_small_stack
Cannon Point|Гарматний мис|R|cannon,cannon
Buried Chest|Закопана скриня|G|chest,coin_stack_large,Skeleton_Minion
Skeleton Crew|Команда скелетів|A|ship,Skeleton_Rogue
Parrot Rock|Скеля папуги|G|blob_bird,oasispalm,coin_stack_medium
Shipwreck Reef|Риф розбитих кораблів|T|ship,rowboat,anchorp,crab
Captain's Rum House|Ромовий дім капітана|G|tavern,pirate,keg
Broadside Battle|Бій бортами|D|ship,ship,cannon
Fort Redbeard|Форт Рудобородого|V|tower_catapult,barracks,tower_A,cannon
Golden Anchor|Золотий якір|G|anchorp,goldpile,chest_gold
Skull Rock|Скеля-череп|G|skull,torch_lit,pirate
Pirate King|Король піратів|G|pirate,goldpile,cannon
Crab Colossus|Колосальний краб|S|ship,crab
Tentacle Trap|Пастка кракена|R|ship,tentacle
The Dutchman|Летючий голландець|F|ship,skeleton_crew,skull,lantern_standing`),
W('frost','Frost Peaks','Крижані вершини',{sky:['#5aa8e8','#c8ecff','#ffffff'],pal:[['#f4fbff','#8fb8dc','#789fc6','#d5eeff'],['#dff2ff','#6f8fc0','#5d7aa8','#a8e4ff'],['#ffffff','#8a8fa8','#747992','#cfe0f5'],['#cfeaf0','#5a8a9a','#4a7484','#8ff0f0']],fluid:'#8fe8ff',decor:'snowpine,snowpine,icespikes,rock_single_B,snowpine,rock_single_D,snowman',col:'blue'},`
Snowman Meadow|Галявина сніговиків|A|snowman,snowman
Igloo Village|Село іглу|V|igloo,igloo,igloo,campfire
Pine Slope|Соснова гірка|R|snowpine,snowpine
Husky Camp|Табір хаскі|A|igloo,husky
Ice Spike Field|Поле крижаних шипів|R|icespikes,icespikes
Frozen Fisher|Крижаний рибалка|G|fish,igloo,rowboat
Wolf Ridge|Вовчий хребет|A|wolf,wolf
Ski Lodge|Лижний будинок|V|home_B,tavern,home_A,snowman
Frozen Ship|Замерзлий корабель|G|ship,icespikes,skeleton
Reindeer Star|Різдвяний олень|G|deer,xmastree,gift
Santa's Workshop|Майстерня Санти|V|home_B,gift,xmastree,trainloco
Ice Slime|Крижаний слимак|G|blob_yeti,icespikes
Great Xmas Tree|Велика ялинка|R|xmastree,gift
Yeti Home|Дім єті|G|yeti,igloo,bone_A
Snowman Giant|Сніговик-велет|G|snowman,home_A,home_B
Snowball War|Сніжкова війна|D|snowman,blob_yeti,snowman,igloo
Ice Castle|Крижаний замок|G|castle,icespikes,tower_A
Frost Dragon|Крижаний дракон|G|wyvern,icespikes,chest_gold
Yeti Stack|Вежа єті|S|igloo,yeti,blob_yeti
Heart of Winter|Серце зими|R|crystalbig,icespikes`),
W('sakura','Sakura Empire','Імперія сакури',{sky:['#ff9ec4','#ffd6e6','#fff3e2'],pal:[['#8fd07a','#8d8a94','#77747e','#ffc1de'],['#ffc4dc','#7a6a78','#655664','#ffe4ef'],['#a8c86a','#a07a68','#866455','#ffb0d4'],['#e8e0d0','#6e7a88','#5b6673','#f59cc4']],fluid:'#8fe4ff',decor:'sakura,sakura,stonelamp,bonsai,rock_single_A,sakura,rock_single_C,stonelamp',col:'red'},`
Petal Garden|Сад пелюсток|R|sakura,stonelamp
Bonsai Terrace|Тераса бонсаїв|R|bonsai,bonsai
Lantern Path|Стежка ліхтарів|A|torii,stonelamp
Shiba Shrine|Храм шиби|G|shiba,torii,stonelamp
Tea House|Чайний дім|V|home_B,bonsai,home_A,drum
Red Gate|Червона брама|G|torii,sakura,stonelamp
Fan Dancer|Віяла танцю|T|fan,fan,fan,sakura
Sushi Bar|Суші-бар|T|sushi,sushi,sushi,fan
Koi Lake|Озеро коропів|G|fish,sakura,rowboat
Thousand Gates|Тисяча брам|R|torii,torii
Drum Festival|Свято барабанів|T|drum,drum,drum,balloon
Pagoda Peak|Пагода на вершині|G|pagoda,sakura,torii
Ninja Hideout|Схованка ніндзя|A|pagoda,blob_ninja
Three Pagodas|Три пагоди|T|pagoda,pagoda,pagoda,sakura
Katana Grave|Кладовище катан|R|katana,katana
Ninja Master|Майстер ніндзя|G|ninja_brute,torii,drum
Great Sakura|Велика сакура|G|sakura,pagoda,home_A
Kaiju Attack|Напад кайдзю|D|dino,pagoda,home_B,torii
Fallen Katana|Катана небес|S|pagoda,katana
Emperor's Heaven|Небо імператора|R|pagoda,torii`),
W('inferno','Inferno','Пекло',{sky:['#1b0f2e','#7a1f3c','#ff8a3c'],pal:[['#4a3540','#3a2a36','#2f222e','#ff6a1c'],['#5a2d2a','#3d2424','#2f1c1d','#ffb03a'],['#6a5a5c','#4a3f44','#3b3237','#ff4a2a'],['#3a3048','#2d2538','#231c2c','#ff7a1f']],fluid:'#ff8420',glow:1,decor:'lavatree,rock_single_D,rock_single_B,bone_B,torch_lit,lavatree,rubble_half,post_skull',col:'red'},`
Ember Fields|Поля жарин|R|lavatree,torch_lit
Ash Camp|Попелястий табір|V|tent,campfire,weaponrack,skeleton
Bone Bridge|Кістяна арка|G|bonesarch,skull,torch_lit
Imp Playground|Майданчик чортенят|A|campfire,imp
Black Forge|Чорна кузня|G|forge,sword,axe
Skull Hopper|Стрибучий череп|G|skull_hopper,bone_C,lavatree
Ruined Keep|Зруйнована фортеця|V|building_destroyed,tower_A,column_broken,building_destroyed
Lava Mine|Лавова шахта|G|mine,crystal_rock,resource_stone
Bat Cavern|Печера кажанів|F|bat,rubble_large,post_skull
Demon Gate|Брама демонів|G|demongate,torch_lit,imp
Orc Warband|Орда орків|A|orc_brute,blob_orc
Axe of Ruin|Сокира руїни|G|axe,skull,lavatree
Twin Demons|Демони-близнюки|D|demon,demon_blue,torch_lit
Horned King|Рогатий король|G|slime_horned,throne,goldpile
Hellhound Den|Лігво пекельних псів|A|demongate,wolf
Dragon Hatchery|Ясла драконів|A|goldpile,dragon_whelp
Demon Lord|Володар демонів|G|demon,demongate,throne
Volcano Dragon|Дракон вулкана|G|dragon,chest_gold,Skeleton_Warrior
Dragon War|Війна драконів|D|dragon,wyvern,goldpile
Throne of Fire|Вогняний трон|S|throne,dragon`),
W('candy','Candy Land','Цукеркова країна',{sky:['#ff9ed2','#ffd3ec','#fff4d6'],pal:[['#ffb8dc','#b8733f','#9c5e32','#fff2fa'],['#a8f0d8','#d98ac0','#c270a8','#e6fff6'],['#fff0c0','#ff9a8a','#e88274','#ffe08a'],['#7a4430','#f0d0a8','#d8b48a','#ffb0d0']],fluid:'#6b3420',decor:'candycane,lollipop,gumtree,gumtree,lollipop,cupcake,cookie',col:'red'},`
Lollipop Woods|Льодяниковий ліс|R|lollipop,lollipop
Cane Hill|Гора тростинок|R|candycane,candycane
Gum Orchard|Жуйковий сад|R|gumtree,gumtree
Cookie Plains|Печивна рівнина|T|cookie,cookie,cookie,lollipop
Gingerbread Row|Пряникова вулиця|V|gingerhouse,gingerhouse,gingerhouse,candycane
Chocolate Cliffs|Шоколадні скелі|T|chocobar,chocobar,chocobar,cookie
Pink Slime|Рожевий слимак|G|slime_pink,cupcake,lollipop
Cupcake Hill|Гора кексів|T|cupcake,cupcake,cupcake,gumtree
Donut Ring|Кільце пончиків|R|donut,donut
Ice Cream Peak|Вершина морозива|G|ice_cream,lollipop,cookie
Honey Bee|Медова бджілка|F|bee,cupcake,gumtree
Birthday Party|День народження|G|cake,gift,lollipop
Slime Disco|Танці слимаків|A|cake,slime_drop
Candy Train|Цукерковий потяг|G|trainloco,candycane,gift
Sundae Tower|Вежа десертів|S|cake,donut,cupcake,ice_cream
Carousel of Sugar|Солодка карусель|G|carousel,lollipop,candycane
Candy Rainbow|Цукеркова веселка|G|rainbow,ice_cream,gingerhouse
Frosted Castle|Глазурований замок|S|cake,castle
Sugar Dragon|Цукровий дракон|G|dragon_whelp,cake,ice_cream
Queen of Sweets|Королева солодощів|R|cake,ice_cream`),
W('haunted','Haunted Hollow','Проклята долина',{sky:['#0d1030','#2b2a63','#7a5fa8'],night:1,pal:[['#4b6e63','#4a4468','#3b365a','#6a9a7a'],['#5a5a48','#3d3a4a','#2f2d3b','#8a8a5a'],['#4a3d5c','#38304a','#2b253a','#8a6ab8'],['#6b5a3a','#4a3f3a','#3a312e','#d08a3a']],fluid:'#6dff8a',glow:1,decor:'tree_dead_large,tree_dead_medium,gravestone,grave_B,pumpkin_orange_jackolantern,lantern_standing,tree_pine_orange_medium,gravemarker_A',col:'green'},`
Old Graveyard|Старе кладовище|A|crypt,grave_A
Pumpkin Patch|Гарбузове поле|R|pumpkin_orange,pumpkin_yellow_jackolantern
Dead Woods|Мертвий ліс|R|tree_dead_large_decorated,tree_dead_medium
Candle Shrine|Капличка свічок|R|shrine_candles,candle_triple
Bone Yard|Двір кісток|G|ribcage,skull,bone_A
Autumn Village|Осіннє село|V|home_A,home_B,pumpkin_orange,tree_pine_yellow_large
Silent Crypt|Тихий склеп|G|crypt,fence,grave_A_destroyed
Bat Belfry|Вежа кажанів|F|bat,church,gravestone
Zombie Street|Вулиця зомбі|A|building_destroyed,zombie
Coffin Dance|Танець трун|R|coffin_decorated,Skeleton_Minion
Witch Hut|Хатина відьми|G|blob_wizard,fairyhouse,skull_candle
Jack Giant|Велетенський Джек|G|pumpkin_orange_jackolantern,lantern_standing,pumpkin_yellow_small
Ghost Chapel|Каплиця привидів|F|ghost,church,grave_B
Necromancer|Некромант|A|Skeleton_Mage,Skeleton_Minion
Skull Tower|Вежа черепів|S|skull,skull,skull,skull_candle
Ghost Duel|Двобій привидів|D|ghost,ghost_skull,candle_triple
Skeleton Legion|Легіон скелетів|A|Skeleton_Warrior,Skeleton_Rogue
Haunted Castle|Проклятий замок|G|castle,arch_gate,ghost,tree_dead_large
Reaper's Skull|Череп жнеця|G|skull,arch_gate,Skeleton_Mage,candle_triple
Pumpkin King|Гарбузовий король|S|crypt,pumpkin_orange_jackolantern,monarch`),
W('city','Mega City','Мегаполіс',{sky:['#ff7e5f','#ffb58a','#ffe9c0'],pal:[['#a9b0bd','#7a5a48','#66493c','#6a7284'],['#7f8796','#5a6070','#4a4f5d','#ffd23a'],['#8fc06a','#8a7a6a','#726456','#b8bec8'],['#c0b0a8','#7a4a44','#643c38','#5a6274']],fluid:'#5ac8ff',decor:'streetlight,bush,firehydrant,car_sedan,bench,trafficlight_A,car_hatchback,dumpster',col:'red'},`
Corner Shop|Крамниця на розі|G|building_A,car_stationwagon,bench
Taxi Stand|Стоянка таксі|R|taxi,car_taxi
Fire Station|Пожежна частина|V|building_C,firetruck,firetruck,firehydrant
Police Chase|Поліцейська погоня|A|building_B,car_police
Old Town|Старе місто|V|building_E,building_F,building_G,building_D
Truck Depot|База вантажівок|V|truck,delivery_van,garbage_truck,hangar_largeA
Racing Track|Гоночна траса|R|race_car,kart_b
Construction Site|Будмайданчик|V|digger,tractor,building_scaffolding,building_stage_C
Burger Joint|Бургерна|S|building_D_withoutBase,burger
Water Towers|Водонапірні вежі|T|watertower,watertower,watertower,building_B
Downtown|Центр міста|V|skyscraper_a,building_H,skyscraper_c,building_F
Hospital|Лікарня|V|skyscraper_c,ambulance,ambulance,building_A
Tank Parade|Парад танків|A|tank_heavy,tank
Ferris Wheel|Оглядове колесо|G|ferris,market,ice_cream,car_hatchback
Rubber Duck Invasion|Нашестя качечки|D|ducky,skyscraper_b,car_taxi
Three Towers|Три хмарочоси|T|skyscraper_a,skyscraper_b,skyscraper_c,building_E
Alien Abduction|Викрадення НЛО|F|ufo,building_G,car_sedan,cat
Robot Defender|Робот-захисник|D|robotgiant,skyscraper_a,car_police
Rex Rampage|Лють тирекса|D|trex,skyscraper_b,building_E,car_taxi
Kaiju vs Mecha|Кайдзю проти мехи|D|dino,robotgiant,skyscraper_c,building_H`),
W('cosmos','Cosmos','Космос',{sky:['#05061a','#171a4d','#4b2f8a'],night:1,pal:[['#d8607e','#8d4a9c','#6f3a84','#ff8f6b'],['#b8bcd0','#7a7f9a','#646984','#e0e4f5'],['#5ac8b0','#3a5a8a','#2f4a74','#a0fff0'],['#e8a05a','#9a5a3a','#80482e','#ffd08a']],fluid:'#6ffff0',glow:1,decor:'rock_crystals,meteor,crater,rock_largeA,crystal,rocks_smallA,meteor_half,rock',col:'blue'},`
Crater Field|Поле кратерів|R|craterLarge,meteor
Moon Rover|Місяцехід|G|rover,rocks_smallB,satelliteDish
Satellite Hill|Гора антен|T|satelliteDish_large,satelliteDish_detailed,satelliteDish,machine_wireless
Crystal Moon|Кристалічний місяць|R|crystal,rock_crystalsLargeB
Moon Base|Місячна база|V|hangar_roundGlass,hangar_largeA,machine_generatorLarge,hangar_roundB
Astronaut Camp|Табір астронавтів|A|hangar_roundA,astronautA
Monorail Station|Станція монорейки|V|monorail_trainFront,monorail_trainPassenger,structure_detailed,platform_high
Star Fighters|Зоряні винищувачі|A|craft_speederA,craft_speederB
Rocket Launch|Запуск ракети|G|rocket,machine_barrelLarge,hangar_smallA
Alien Garden|Сад прибульців|A|blob_alien,alien
Meteor Strike|Удар метеорита|G|meteor_detailed,craterLarge,rover
Star Gate|Зоряна брама|G|gate_complex,craft_racer,astronautB
Frog Astronaut|Жаба-космонавт|G|astronaut,rover,rocket
UFO Landing|Посадка НЛО|G|ufo,alien,crater
Turret Outpost|Застава турелей|R|turret_double,turret_single
Mini Saturn|Малий Сатурн|G|saturn,rocket,hangar_roundGlass
Alien Emperor|Імператор прибульців|G|alien_big,ufo,crystal
Mech Hangar|Ангар мехів|D|mech,mech_heavy,hangar_largeB
Three Worlds|Три світи|T|saturn,meteor_detailed,saturn,ufo
Black Hole|Чорна діра|F|blackhole,rocket,gate_simple,astronaut`),
W('feast','Giant Feast','Велетенський бенкет',{sky:['#ffcf6b','#ffe9b0','#fff8e6'],pal:[['#f7d06a','#d98a3a','#bf742c','#e8453a'],['#8ad05a','#a86a3a','#8c562e','#ffe27a'],['#fff0d0','#c96a4a','#ae573a','#ffb86a'],['#ff8a5a','#f0d8a8','#d8bc88','#7ac85a']],fluid:'#ff5a3a',decor:'carrot,apple,tree_fat,cheese,banana,pumpkin,watermelon',col:'yellow'},`
Carrot Field|Морквяне поле|R|carrot,carrot
Apple Hill|Яблучна гірка|T|apple,apple,apple,tree_oak
Cheese Moon|Сирний місяць|R|cheese,cat
Banana Boat|Банановий човен|G|banana,rowboat,oasispalm
Watermelon Bay|Кавунова затока|T|watermelon,watermelon,watermelon,oasispalm
Taco Fiesta|Тако-фієста|R|taco,cactus
Hot Dog Stand|Хот-дог|G|hot_dog,fries,market
Fries Forest|Ліс картоплі фрі|R|fries,fries
Pizza Plateau|Піца-плато|G|pizza,mushroom_red,cheese
Sushi Boat|Суші-корабель|S|ship,sushi
Picnic Table|Стіл велетня|V|table_long_decorated_A,burger,watermelon,table_medium_tablecloth_decorated_B
Fish Market|Рибний ринок|G|fish,market,barrel
Burger Mountain|Бургер-гора|G|burger,fries,hot_dog
Food Truck Rally|З'їзд фудтраків|V|delivery_van,burger,truck,taco,delivery_flat,pizza
Dog's Dream|Мрія песика|D|pug,hot_dog,bone_A
Mouse Trap|Кіт і сир|D|cat,cheese,cheese
Breakfast Tower|Вежа сніданку|S|cheese,burger,donut,apple
King Burger|Король Бургер|S|burger,monarch
Frog Chef|Жаба-кухар|D|frog,sushi,taco,pizza
Feast of Titans|Бенкет титанів|R|cake,burger`),
W('fairy','Fairy Forest','Чарівний ліс',{sky:['#123b4a','#2f8f8a','#c9f2b0'],pal:[['#5ac890','#6a5a8a','#574a74','#a0ffd0'],['#8a7ad8','#4f6a7a','#415865','#d0b8ff'],['#4aa88a','#8a6a78','#725664','#ffe08a'],['#c8e86a','#5a7a6a','#4a6658','#ff9ad8']],fluid:'#9affd8',glow:1,decor:'fairytree,glowshroom,mushroom_red,fairytree,glowshroom,crystal,flower_red,tree_fat',col:'green'},`
Glowcap Grove|Гай світлогрибів|R|glowshroom,glowshroom
Mushroom House|Грибна хатинка|G|shroomhouse,mushroom_red,flower_red
Fairy Trees|Чарівні дерева|R|fairytree,flower_red
Sprite Village|Село духів|V|shroomhouse,fairyhouse,shroomhouse,well
Snail Slime|Лісовий слимак|G|slime_green,glowshroom
Imp Shrooms|Гриби-чортики|A|shroomhouse,mushroom_imp
Deer Glade|Оленяча галявина|G|deer,fairytree,flower_red
Crystal Spring|Кристальне джерело|G|crystalbig,fairytree
Wizard Tower|Вежа чарівника|G|tower_B,blob_wizard,crystal
Fairy Rainbow|Чарівна веселка|G|rainbow,fairyhouse,glowshroom
Bee Queen|Королева бджіл|F|armored_bee,flower_red,fairytree
Elder Stump|Стародавній пень|G|stump,fairyhouse,mushroom_imp
Frog Prince|Принц-жаба|S|throne,frog
Harp of Dreams|Арфа снів|G|harp,glowshroom,fairytree
Shroom City|Грибне місто|V|shroomhouse,fairyhouse,shroomhouse,glowshroom,shroomhouse
Fluffy Flyer|Пухнастий літун|F|fluffy_flyer,shroomhouse,crystal
Mushroom King|Грибний король|G|mushroom_king,shroomhouse,mushroom_imp
Spirit Stag|Дух-олень|R|stag,fairytree
Magic Castle|Чарівний замок|G|castle,rainbow,fairytree
World Tree|Дерево світу|R|fairytree,shroomhouse`),
W('clock','Clockwork','Годинниковий край',{sky:['#8a5a3a','#e0a868','#fff0cc'],pal:[['#b88a52','#6b4a3a','#573b2e','#e0b04a'],['#8a9a7a','#7a5a44','#644836','#d9a640'],['#c9b08a','#5a5560','#48444e','#4affd8'],['#a0522d','#4a4038','#3a322c','#ffcf6b']],fluid:'#4affd8',glow:1,decor:'geartop,gear,steampipe,barrel,resource_stone,steampipe,streetlight,crate',col:'yellow'},`
Gear Garden|Сад шестерень|R|gear,geartop
Steam Works|Парова станція|V|steampipe,forge,machine_barrel,steampipe
Clock Village|Годинникове село|V|home_B,clocktower,home_A,gear
Rail Yard|Залізнична станція|G|trainloco,monorail_trackSupport,lantern_standing
Copper Mine|Мідна шахта|G|mine,geartop,trainloco
Generator Hall|Зал генераторів|T|generator,generator_large,generator,steampipe
Tick Tock Tower|Вежа тік-так|G|clocktower,gear,home_A
Robo Walkers|Кроколапи|A|geartop,robot_walker
Tesla Peak|Вершина Тесли|R|dynamo,dynamo
Airship Dock|Док дирижаблів|F|zeppelin,home_B,crates_stacked
Wind-up Robot|Заводний робот|G|robotclock,geartop,gear
Drone Factory|Завод дронів|A|hangar_largeB,robot_flyer
Cannon Works|Гарматний завод|R|cannon,forge
Robo Eye|Робот-око|G|robot_large,dynamo,geartop
Clock Trio|Три годинники|T|clocktower,clocktower,clocktower,gear
Gear Stack|Піраміда шестерень|S|geartop,geartop,clocktower
Zeppelin Fleet|Флот дирижаблів|T|zeppelin,zeppelin,zeppelin,cannon
Clockwork Army|Заводна армія|A|robotclock,robot_gunner
Iron Titan|Залізний титан|D|robotgiant,robotclock,dynamo
Heart of Time|Серце часу|R|clocktower,gear`),
W('olympus','Olympus','Олімп',{sky:['#6ab0ff','#ffe6b0','#ffffff'],pal:[['#f7f3ea','#d9c9a8','#c4b28e','#e0b84a'],['#a8d88a','#e0dccf','#c8c3b4','#ffe9a0'],['#fff4d8','#b8a8c8','#a090b2','#ffd6e8'],['#d0ecff','#e8e0ec','#cfc6d6','#ffe14a']],fluid:'#a8f0ff',decor:'greekcolumn,brokencolumn,laurel,laurel,greekcolumn,vase,laurel,rock_single_A',col:'yellow'},`
Olive Terrace|Оливкова тераса|R|laurel,vase
Broken Columns|Зламані колони|R|brokencolumn,greekcolumn
Amphora Garden|Сад амфор|T|vase,vase,vase,laurel
Harp Hill|Гора арфи|G|harp,greekcolumn,laurel
Little Temple|Малий храм|G|temple,laurel
Marble Village|Мармурове село|V|temple,home_A,market,greekcolumn
Muse Statues|Статуї муз|T|statuegod,statuegod,statuegod,laurel
Golden Fleece|Золоте руно|G|deer,goldpile,temple
Hero Camp|Табір героїв|V|tent,weaponrack,sword_shield_gold,campfire
Minotaur Maze|Лабіринт мінотавра|G|slime_horned,wall,wall,pillar
Colonnade|Колонада|R|temple,greekcolumn
Trojan Harbor|Троянська гавань|D|ship,temple,greekcolumn
Cloud Wheel|Небесне колесо|G|ferris,greekcolumn,laurel
Rainbow Bridge|Веселковий міст|G|rainbow,temple,statuegod
Coin of Gods|Монета богів|S|temple,coin
Sword of Ares|Меч Ареса|G|greatsword,statuegod,torch_lit
Lightning God|Бог блискавки|G|statuegod,temple,greekcolumn
Twin Titans|Титани-близнюки|D|statuegod,statuegod,temple
Temple Tower|Вежа храмів|S|temple,temple,statuegod
Throne of Zeus|Трон Зевса|R|statuegod,temple`),
W('toys','Toyland','Країна іграшок',{sky:['#4ab8ff','#b8f0ff','#fff6b8'],pal:[['#5ad67a','#ff5a5a','#e04848','#ffd84a'],['#ffd84a','#4ab8ff','#3a9ee0','#ff8fc8'],['#ff9ad8','#8a7aff','#7566e0','#fff08f'],['#e8e0d0','#ff9a3a','#e88628','#5ad8ff']],fluid:'#7ae8ff',decor:'blocktower,ballstriped,gift,blocktower,gumtree,tree_fat,ballstriped',col:'red'},`
Block Party|Вежі з кубиків|R|blocktower,blocktower
Beach Balls|М'ячі|R|ballstriped,ballstriped
Gift Mountain|Гора подарунків|R|gift,gift
Toy Cars|Іграшкові машинки|V|kart_a,kart_b,kart_d,police_car,race_car
Rubber Ducky|Гумова качечка|G|ducky,ballstriped,blocktower
Toy Train|Іграшковий потяг|G|trainloco,blocktower,gift
Cat Playroom|Котяча кімната|A|blocktower,cat
Puzzle Cube|Кубик-головоломка|G|rubikcube,blocktower
Tin Soldiers|Олов'яні солдатики|A|tower_A,mini_male_b
Blocky Friends|Кубічні друзі|A|gift,blocky_a
Teddy Picnic|Пікнік ведмедика|G|teddy,cupcake,apple
Pug Parade|Парад мопсів|A|ballstriped,pug
Carousel|Карусель|G|carousel,ballstriped,balloon
Toy Rocket|Іграшкова ракета|G|rocket,astronautA,blocktower
Teddy Family|Родина ведмедиків|T|teddy,teddy,teddy,gift
Fun Fair|Парк розваг|V|ferris,carousel,balloon,market
Ducky Stack|Вежа качечок|S|ducky,ducky,ducky
Robot vs Teddy|Робот проти ведмедя|D|robotgiant,teddy,blocktower
Cube Tower|Вежа кубиків Рубика|S|rubikcube,rubikcube,rubikcube
Toy King|Король іграшок|S|carousel,teddy`),
W('treasure','Treasure Caverns','Печери скарбів',{sky:['#1a1030','#4a2a6a','#ffb85a'],night:1,pal:[['#6a5a8a','#4a4060','#3c334f','#7de8ff'],['#e0b040','#6a4a3a','#573b2e','#fff08a'],['#4a8a9a','#3a4a5a','#2f3d4a','#8affd8'],['#8a4a6a','#4a3040','#3b2633','#ff8ad0']],fluid:'#ffd23a',glow:1,decor:'crystal,crystal_rock,torch_lit,coin_stack_medium,gem_pink,rubble_half,crystal,barrel_large',col:'yellow'},`
Gem Field|Поле самоцвітів|R|gem_pink,crystal
Miner Camp|Шахтарський табір|V|mine,tent,wheelbarrow,resource_stone
Torch Hall|Зал смолоскипів|R|pillar_decorated,torch_lit
Coin Hills|Монетні гори|T|coin_stack_large,coin_stack_large,coin_stack_large,chest
Locked Vault|Замкнений сейф|V|wall_gated,chest,keyring,pillar
Key Keeper|Хранитель ключа|G|key,chest,torch_lit
Royal Banners|Королівські стяги|R|banner_shield_red,sword_shield_gold
Crystal Spire|Кристалічний шпиль|G|crystalbig,crystal
Mimic Chest|Скриня-мімік|G|chest_gold,Skeleton_Minion,bone_A
Armory|Збройня|V|weaponrack,sword_shield,sword_shield_gold,banner_shield_blue,axe
Goblin Bank|Гоблінський банк|A|goldpile,goblin
Giant Coin|Велетенська монета|G|coin,coin_stack_large,chest_gold
Sleeping Dragon|Дракон на золоті|S|goldpile,dragon_whelp
Three Chests|Три скрині|T|chest_gold,chest_gold,chest_gold,goldpile
Diamond Heart|Діамантове серце|F|gem_pink,crystalbig,torch_lit
King's Tomb|Гробниця короля|G|monarch,crypt,goldpile
Guardian Golem|Голем-охоронець|D|orc_brute,chest_gold,goldpile
Crystal Cathedral|Кристалічний собор|G|church,crystalbig,crystal
Dragon Hoard|Скарб дракона|S|goldpile,dragon
Crown Jewel|Королівська перлина|R|crystalbig,goldpile`),
W('void','The Void','Порожнеча',{sky:['#030108','#1a0838','#5a1a8a'],night:1,pal:[['#6a45a0','#40296a','#32205a','#b04aff'],['#4a5078','#2f3354','#262a48','#4affd8'],['#94307a','#5a2152','#481a44','#ff6ab8'],['#e8e0ff','#4a3a78','#3a2d60','#c08cff']],fluid:'#b04aff',glow:1,decor:'crystal,tentacle,glowshroom,tree_dead_small,rock_single_D,crystal,obelisk',col:'blue'},`
Whispering Rocks|Шепітливі скелі|R|obelisk,crystal
Tentacle Marsh|Болото щупалець|R|tentacle,tentacle
Watching Eye|Око, що стежить|G|eyeball,tentacle
Broken Arch|Зламана арка|V|arch,brokencolumn,arch,column_broken
Spiky Horror|Колючий жах|G|slime_spiky,crystal
Jelly Drift|Медузи порожнечі|F|jelly_flyer,glowshroom,crystal
Void Tower|Вежа порожнечі|G|tower_catapult,tentacle,eyeball
Lost City|Втрачене місто|V|building_H,building_destroyed,skyscraper_c,tentacle
Eyes in Dark|Очі в темряві|T|eyeball,eyeball,eyeball,tentacle
Ghost Ship|Корабель-привид|F|ship,tentacle,lantern_standing
Dark Shrine|Темне святилище|G|demongate,candle_triple,obelisk
Void Wyvern|Віверна порожнечі|G|wyvern,crystal,skull
Pebble Watcher|Кам'яний спостерігач|F|pebble_flyer,obelisk,crystal
Shadow Legion|Легіон тіней|A|ghost,ghost_skull
Eye Tower|Вежа очей|S|obelisk,eyeball
Kraken Rift|Розлом кракена|R|eyeball,tentacle
Fallen God|Полеглий бог|D|statuegod,tentacle,brokencolumn
Dragon of Nothing|Дракон небуття|D|dragon,eyeball,crystalbig
End of Worlds|Кінець світів|F|blackhole,castle,statuegod,pagoda
The First Anchor|Перший якір|S|blackhole,anchorp`)];
