## What everybody says, shown as text (speech bubbles, Dot's radio card, the client's
## phone card): see voice.gd. The crew never talks, so there are no lines for them.
extends RefCounted

const LINES := {
	"intro": [
		"Morning, crew. Dot from dispatch. Mrs. Higgins is moving to the \"9th\" floor of 9 Higgins St. The elevator is broken. Load up at 1 Maple Ln and drive gently.",
		"Dave says it's just a few boxes. It is never just a few boxes.",
		"Mr. Pebble's gnomes. Every gnome has a name. Don't drop Gerald.",
		"The Patels. A fridge, a washing machine and a microwave. Lift with your legs. All four of them.",
		"Captain Gill's aquarium. It's at Pier 9, and the fish are still in it. Drive like the fish are watching.",
		"Valentina needs two tall mirrors up the stairs. Seven years of bad luck per mirror. Careful.",
		"Lars and the band have a gig at the roadside diner in an hour. Over the bridge, down Route 66 and a half. The drummer must arrive. Probably.",
		"Professor Tock's grandfather clock hasn't been late in 200 years. Today it's going to the Cove by train.",
		"Madame Beaux. A marble bust, two originals and a vase, up to the Glass House. Darling. Please.",
		"Kevin's cousin has an arcade cabinet for the pier. 80 kilos. Do NOT reset the high score.",
		"It's a piano. 120 kilos. It spent nine years on a beach, and something lives in it. Bring it home by train. Don't tell the Maestro.",
		"Yard Sale Yolanda has had enough of the snow. Ten things, one boxcar, zero patience. Load it like Tetris.",
		"Nina's moving into Apt 9. A mattress, a couch and a fridge. Karen is home. Karen is always home.",
		"Mr. Grimsby's old house is empty since 1974, and the clock still ticks. LAVALAND wants the lot for its ghosts. Take the train. Hurry.",
		"The Mayor's mother is moving into Apt 9. On camera. Everything up the stairs. No pressure.",
		"Sly Sid is leaving before the landlord wakes up. The camp site doesn't ask questions. Neither do we. And stop honking.",
		"The Strikers are joining the beach league. Six bowling trophies, by train to Palm Point. Each one is the important one.",
		"Mrs. Whiskers. Three cat towers. The cats are already there. They are judging you.",
		"Bubbles McGee is opening a laundromat in the snow. Three washing machines, by train. They will wobble. They always wobble.",
		"Captain Gill is back, at the Cove. Two aquariums to the city. The fish have never been on a train. Neither has the water.",
		"Lady Featherstonehaugh. It's pronounced \"Fanshaw\". It's all going to Faulty Towers, and it all costs more than your truck.",
		"The band got back together. Soundcheck on the pier in six minutes. The drums go in first. The drummer goes in last.",
		"Mr. Pebble again. Ten gnomes are retiring to the farm. Gerald is back. Gerald remembers what you did.",
		"Two arcade cabinets, 80 kilos each, from the pier to the diner. At night. Insert coin to continue.",
		"Valentina again. Three mirrors up the stairs. That's 21 years of bad luck. She calls it content.",
		"Chef Boulanger is cooking for the Yacht Sea Club. Two fridges, two microwaves and every plate in France. Vite! VITE!",
		"Gary and Linda are splitting up. Two couches, two addresses. Look at the stickers. Do NOT give Gary the gnome.",
		"Dr. Dusty has two marble busts for Mount Returnmore. They've been carving from memory, and it shows. At night, past a sleeping guard.",
		"The Maestro's farewell concert. Two pianos up to Apt 9. Mrs. Higgins has front-row seats.",
		"After all that, Mrs. Higgins is moving out. Down the stairs this time. Everything. Again.",
		"DJ Funkmeister plays the Yacht Sea Club. His disco ball is older than you and it has seen things. Groove gently.",
		"Chad's treadmill goes up to Apt 9. Chad says he lifts. Chad will not be lifting.",
		"Big Earl's moving to the lake. The moose is called Gerald Sr. He grew up there. Do not make eye contact with Gerald Sr.",
		"Señora Espina's cacti want a desert. The quarry's the best we've got. Six feet tall, and they do not want a hug.",
		"Tiffany's wedding is at the country club in one hour. A cake, a chandelier and two flamingos. Don't ask about the flamingos.",
		"Lord Fancypants III. Armour, a golden harp and an antique toilet, up to Apt 9. All priceless. Especially the toilet.",
		"Brody's pool party is at the very top of the hill. Three inflatable flamingos at midnight. They will try to fly away. Don't let them.",
		"Captain Barnacle is retiring to Clamshell Cove. Load the boat at Pier 9 and sail his things over. He gets seasick. So might you.",
		"Mr. Pallet is opening a crate shop on Crate Island. The crates go by train. The crates are in crates. Don't ask.",
		"Bianca Breeze is moving to Palm Isle for the content. Fly her things over from Gate 1. Land gently. She's filming.",
		"Salty Sue is moving her chippy to the mainland. Two fridges full of fish, by boat. The fish think it's funny.",
		"Granny Gauge drove trains for forty years. Tonight she takes the last train home, with her piano. Brake early.",
		"The Sunburns' holiday is over and their flight home is you. Fly to Palm Isle, load twelve souvenirs and bring them back.",
		"Big Tony's scooters are in the river. Again. Three pizzas, three doors. Each one has a sticker that says which door. Keep them flat.",
		"Farmer Barley sold some hay to the neighbours. Four square bales and a round one. The round one rolls. Downhill. Fast. Strap it.",
		"The yacht club lost a bet and the golf club wants its trophies. Up Upper Crust Drive, past the big letters. Mind the golfers. They won't mind you.",
		"Skipper Dry has outgrown the lake. His boat wants the sea, and it's going there by truck. No, he won't row it. He gets seasick.",
		"Two porta potties for the quarry. One's locked from the inside. We've knocked. He says he's comfortable. No sharp corners.",
		"Three scarecrows are changing jobs. They were outstanding in their field. Yes, I've been waiting all week to say that.",
		"The Indoors family is going camping for the first time. They've packed light. A light, a TV and a microwave. Nobody mention the plug.",
		"Flo's diner needs a jukebox, a coffee machine and three stools. It's out on Route 66 and a half. You'll smell the bacon. Then the burning.",
		"The Glass House ordered two bathtubs and no curtains. Up the hill, carefully. And eyes on the road, please.",
		"Sergeant Sprinkles is emptying the evidence room. Don't open the boxes. Don't lick the evidence. That one's not a joke, we had a memo.",
		"Sly Sid needs a cash machine moved. He says he found it. I'm not asking where. If you hear sirens, that's a coincidence. Drive faster.",
		"Lord Crumpet's castle came flat-packed, and now the knights have arrived at the airport. Faulty Towers, top of the hill. Watch the tower. It moves.",
		"Beau Zarr is an artist. His art is at the scrapyard. Yes, that's the art. No, the other pile. Yes, the toilet. It's a statement.",
		"Chip Woods has five logs for the camp site. They're from the forest. The camp site's in the forest. I've stopped asking questions.",
		"Mr. Grimsby's furniture is haunted. Lord Crumpet ordered it that way. Anything you don't strap down will strap itself to the ceiling.",
		"Penny Arcade needs prizes for the pier. Three teddies, one flamingo. The flamingo will try to leave. They always try to leave.",
		"Ice Ice Barry carved three swans out of ice. Party's at the country club, and the sun's out. They're swans now. Don't deliver ducks.",
		"Chad's back. His gym's moving to Full Disclosure, at the very top of Rolling Dough Road. If you stop halfway, you won't stop halfway.",
		"Six churns of milk for the diner. Smooth roads, it's milk. Bumpy roads, it's butter. Your roads, it's cheese.",
		"Wick keeps the lighthouse on Clamshell Cove. He's replacing the lamp with a chandelier. The ships will still crash, but they'll feel fancy.",
		"You're on Chillblaine today. Sven needs his sledges at the ski lift. The road's pure ice, so brake now. For the corner. In a minute.",
		"An igloo needs a fridge, to keep the food warm. That's just science. The stove is their idea. Put it down and back away slowly.",
		"There's a piano on the summit. Don't ask. The way down is a ski run called Regret. Keep it straight, keep it slow, and keep screaming.",
		"LAVALAND wants a dinosaur in the haunted house. It's plastic, but it doesn't know that. Mind the visitors, and mind the lava.",
		"A Mr. Nick, no surname. His reindeer are on strike. Four houses up on the hill, one night. Match the stickers. He's got a list, and you're on it.",
		"Crooked Acre is sliding off its hill, one inch a year. The Duchess felt this year's inch. Get the antiques to Faulty Towers. Yes, I know.",
		"Dolly collects fine china. Her new husband keeps a bull. Four vases to the farm, one bull at the farm. Put them down and leave quickly.",
		"The Couch Surfers hold their yearly meeting at the Giant Couch. They're bringing their own couches. It's like bringing a car to a car park.",
		"Lars and the band are playing the quarry. It's a rock concert. He laughed for ten minutes. Three amps, one drum kit. Wake the neighbours.",
		"Madame Obvious is moving up to the lookout on Palm Isle. She already knows how it goes. She sounded worried.",
		"Captain Gill again. Three tanks this time, all the way up to Full Disclosure. The fish want a sea view. They've been asking for years.",
		"Sid's belongings are at the police station. Officially, we're never there. Unofficially, take the back door, and don't touch the doughnuts.",
		"That big ship's still stuck, and people want their parcels. Three stops, nine down, and ten thousand nine hundred and ninety-one to go.",
		"Mrs. Higgins has a sister, and the sister got the castle. Everything out of Apt 9, down the stairs, up the hill. Family. What can you do.",
		"It says here you're delivering an organ. Keep it upright, keep it cool... oh. It's the other kind. It weighs a hundred and ten kilos. Sorry.",
		"Fast Eddie's pool table goes in the pool house. By the pool. It has to stay level. He's been blaming the table for thirty years.",
		"Yolanda sold her whole yard to four people. Match the stickers to the doors. If in doubt, ask yourself who'd want a gnome. Everyone.",
		"Lord Crumpet's ghost worked too well. Take it all to Mount Returnmore. If the piano starts playing, that's not the radio. Strap everything.",
		"Sid's retiring. To a yacht. With a bank. Every police car in town knows about it. Shortest way to the harbour, and don't stop for doughnuts.",
		"The King's coming to the country club, and he had a big lunch. Four toilets, ten minutes. This one goes in the history books. Hurry.",
		"The Maestro's on a world tour. The world is the pier, the golf club and Faulty Towers. A different instrument each night. Same screaming.",
		"Hello, crew. It's Dot. I'm retiring on Friday, and I want to see you do one. In person. Three stops, all my favourites. Please don't drop them.",
		"Cod Stewart sings for his supper. Supper left. He's moving his act from Clamshell Cove to the city. By boat. Bring earplugs.",
		"Houdini Junior is in one of those boxes. He says he'll be out before the train leaves. If one of them knocks, knock back.",
		"Five lost suitcases, last seen in the airport, found in the airport. Their owners are on Palm Isle, in the same trousers since Monday. Hurry.",
		"Tiffany's marrying the same man again, but with a beach. Two wedding cakes, by plane. Land like you're putting a baby to bed.",
		"Captain Gill's fish are moving to the seaside. By boat. In tanks. So that's fish, in water, on a boat, on water. Don't spill the inside.",
		"The Professor's clocks are off to Crate Island by train. None of them agree what time it is. Neither does the railway. Brake gently.",
		"The Maestro's flying to Palm Isle, with a piano. If anything goes wrong up there, he's also bringing a harp.",
		"We're selling fridges to the snow island. Two of them. No, I didn't ask either. Sail east, past the volcano, then north until it hurts.",
		"Boat trip! Prizes for LAVALAND, a popcorn machine and one dinosaur. The volcano's quite safe. It says so on the volcano.",
		"Two ice swans from the snow island. To the volcano. I've checked the address three times. Go fast, and don't look at them warmly.",
		"Post for three islands. The Cove, the volcano and the snow. The postman says he gets seasick. He said it from very far away.",
		"It's the haunted furniture again. This time on a boat, in the dark, with nowhere to run. I'm on dry land. Good luck out there.",
		"Two coffee machines to the snow island, and a piano. They've had no coffee since October. Knock, step back, and hand it over slowly.",
		"Remember those fridges? She wants her money back. Not cold enough. It's an island made of ice, but sure. Bring it all home.",
		"Job one hundred! I was going to bake a cake, but you know what happens to cakes round here. Three islands. Everything heavy. I'm proud of you."
	],
	"twist_rush": [
		"It's a rush job. Half the usual time. Go, go, go!"
	],
	"twist_fragile": [
		"Everything's extra fragile today. Don't even breathe on it."
	],
	"twist_heavy": [
		"Heavy stuff today. Anything over forty kilos needs two of you."
	],
	"twist_night": [
		"Night shift. It's dark, people are asleep, and so is common sense."
	],
	"twist_karen": [
		"Karen is in the building. Don't make eye contact."
	],
	"twist_drill": [
		"Oh, and Drill Guy is renovating again. Hold on to something."
	],
	"twist_sneeze": [
		"Somebody on the crew has a cold. Don't sneeze on the vase."
	],
	"twist_haunted": [
		"One more thing: it's haunted. Whatever isn't strapped down won't stay down."
	],
	"twist_hot": [
		"And if you see any police, look innocent. Practise now."
	],
	"twist_melts": [
		"It's melting. Right now. While I'm talking. Why are you still listening?"
	],
	"haunt": [
		"Did that just move? That just moved.",
		"I heard it over the radio. I'm not even in the truck.",
		"Strap it down. Ghosts hate straps.",
		"Be polite to it. It's older than all of us."
	],
	"half_melted": [
		"It's half the swan it used to be. Hurry.",
		"Is that a puddle? Please tell me that's not a puddle."
	],
	"sirens": [
		"That's a siren. It's not ours. We don't have one.",
		"The police want their things back. We'd like to be paid. Drive."
	],
	"twist_neighbour": [
		"A nosy neighbour is out today. Go around. Smile."
	],
	"tut_grab": [
		"Look at something and hold the left mouse button to grab it."
	],
	"tut_hold": [
		"Mouse wheel brings it closer. Right click throws it. Please don't throw it."
	],
	"tut_truck": [
		"Hop in the truck with E. W drives, S brakes. Gently."
	],
	"tut_ship": [
		"Boat job! E at the wheelhouse door takes the helm. W ahead, A and D steer, Space is full astern. Come into the dock slowly and she ties herself up."
	],
	"tut_train": [
		"Train job! E in the cab. W gets her going, S slows her down, Space brakes. She stays on the rails. You stay on the train."
	],
	"tut_plane": [
		"Plane job! Hold W down the runway, then pull with the DOWN arrow: nose up. UP arrow: nose down. A and D turn. To land: S till she's slow, let her sink, and Space for the brakes."
	],
	"sinking": [
		"...and it's in the sea. The sea is not a road. Get out and swim, we'll see about the rest.",
		"Glug, glug. That's the sound of your bonus. Out you get, and mind the door, there's a fish waiting to get in.",
		"Did you just park in the sea? Swim for it! We'll send the tow boat for the vehicle. You, you can walk."
	],
	"sunk": [
		"The tow boat's fished it out. It's back where it left the road, dripping. You're paying for the fishing.",
		"Your wheels are back on dry land. There's a crab at the steering wheel. It was there first, be polite.",
		"We pulled it out. Strap things down next time, the fish don't need a couch."
	],
	"splash": [
		"Mover overboard! Swim to something dry and climb out.",
		"That was the sea. It's wet. You're wet now. Back to work.",
		"Somebody fell in! Don't worry, the company swimming lessons come out of your pay."
	],
	"no_exit": [
		"Do NOT open the door up there. Land first. Then get out.",
		"Please stay seated until the plane has come to a complete stop. On the ground. Ideally not in the sea."
	],
	"hard_landing": [
		"That was a landing the way falling down the stairs is walking.",
		"Pull the nose up a bit before the ground does it for you.",
		"The wheels go UNDER the plane. They were there this morning.",
		"I felt that one. I'm in an office."
	],
	"plane_down": [
		"Mayday? No, it's fine. It's only the whole plane.",
		"So the plane is now also in several places. Good for reach.",
		"That was not on the flight plan. I've looked. There's no fire on it anywhere.",
		"You were supposed to deliver the cargo, not the crater.",
		"The insurance company just hung up on me before I said anything."
	],
	"tut_strap": [
		"Strap the cargo down: look at it and press F. Loose cargo is flying cargo."
	],
	"tut_arrow": [
		"Follow the arrow in the corner. And mind the corners. The truck tips."
	],
	"tut_couch": [
		"Get the couch onto Mrs. Higgins' rug and let go. Everything else goes in the flat too."
	],
	"tut_zone": [
		"Everything goes in the drop-off zone. Put it down and let go."
	],
	"tut_handover": [
		"Running late? Press G to hand over what's already there."
	],
	"tut_shout": [
		"H honks the horn. Q whistles. Both annoy Karen."
	],
	"crash": [
		"What was that crunch?",
		"That's coming out of your pay.",
		"Insurance won't cover that.",
		"Who put a wall there?",
		"I felt that from the office.",
		"Was that the truck? Tell me that wasn't the truck."
	],
	"tipped": [
		"Is the truck on its side? Again? Stand next to it and press E to push it back up.",
		"The truck is lying down. Trucks don't do that. Press E next to it to flip it.",
		"Over she goes. Get out and flip it back with E."
	],
	"flipped_back": [
		"Back on its wheels. Nobody saw that.",
		"Okay. We never speak of this.",
		"Good as new. Ish."
	],
	"broke": [
		"Was that fragile? Tell me that wasn't fragile.",
		"That one's coming out of your paycheck.",
		"Congratulations. It's modern art now.",
		"I heard that break over the radio.",
		"Sweep it into a box. Nobody will notice.",
		"Well. One less thing to carry."
	],
	"void": [
		"Where did it go? Did it just fall out of the world?",
		"It's gone. Thirty percent off. Your pay, not the item."
	],
	"strap_snap": [
		"A strap just snapped! Grab that cargo!",
		"Snap! There goes a strap."
	],
	"nothing_here": [
		"There's nothing at the drop-off yet. Bring the stuff first.",
		"Hand over what? There's nothing there."
	],
	"karen_gone": [
		"Karen went to get the manager. The corridor is free. Go, go, go!",
		"Karen's gone. Move it, move it!"
	],
	"drill": [
		"That noise? Drill Guy in 1B. He's renovating. Again.",
		"Drill Guy's at it again. Hold on to the vase."
	],
	"joined": [
		"New mover on the crew. Try not to break them.",
		"Another pair of hands. More hands to drop things with.",
		"Someone joined. Say hi. Then lift something."
	],
	"corners": [
		"Easy on the corners!",
		"Slow down! The vase is screaming.",
		"That's a truck, not a race car!",
		"Two wheels is not a driving style!"
	],
	"let_go": [
		"That's the spot. Now let go.",
		"Put it down. Gently. Let go."
	],
	"put_in_zone": [
		"Everything goes in the drop-off zone.",
		"Bring the rest in. Every last box."
	],
	"hand_over": [
		"You're running late. Press G to hand over what you've got."
	],
	"strap_tip": [
		"Strap the cargo down. Look at it and press F.",
		"Loose cargo is flying cargo. F to strap it."
	],
	"late": [
		"You're running late. The client is getting angry.",
		"Tick tock, crew. The clock is not on your side."
	],
	"rage": [
		"The client is furious. Maybe stop breaking things?",
		"The client just called me. Twice. Screaming."
	],
	"won": [
		"Job done. Not bad. Not good either. Done.",
		"Delivered! I'll tell the boss you were wonderful.",
		"That's a wrap. Back to base.",
		"Nice work, crew. Somebody check the truck for dents."
	],
	"lost": [
		"That's it, the client fired us. Back to base.",
		"Well. That happened. Back to base.",
		"I'm going to need you to fill in some forms."
	],
	"house_hit": [
		"Did you just drive through a wall?",
		"The building is not a shortcut!",
		"Somebody just called about a truck in their living room.",
		"That house was load-bearing!"
	],
	"car_wreck": [
		"Did you just total someone's car?",
		"That car was parked! PARKED!",
		"I'm sending the insurance people a fruit basket."
	],
	"truck_hurt": [
		"The truck is smoking. Is that normal? That's not normal.",
		"Please bring the truck back in one piece. Or two. Two is fine.",
		"The boss is going to see that dent."
	],
	"boom": [
		"Was that... an explosion? I'm writing it down as 'traffic noise'.",
		"I heard that all the way over here. Is everybody still in one piece?",
		"Note to self: the insurance does NOT cover fireballs.",
		"That was somebody's car. WAS.",
		"Okay. Nobody touch anything for a minute."
	],
	"truck_boom": [
		"The truck. Is ON FIRE. In several places. Including the sky.",
		"You blew up the truck?! The TRUCK?! ...Stay there. I'll find something."
	],
	"plane_boom": [
		"The plane. The PLANE. That was a whole PLANE.",
		"You blew up the plane?! We were renting that!",
		"I looked out of the window and thought: nice fireworks. Then I counted our planes."
	],
	"spare_plane": [
		"There's another plane at the airport. Come back. With whatever's left of the furniture.",
		"I got you a spare one. The seller asked no questions. I asked none either."
	],
	"spare_truck": [
		"There. A new truck. It's coming out of your pay. Forever.",
		"I sent you the spare one. There is no spare spare one. Well. There is. But still."
	],
	"truck_wrecked": [
		"The truck is totaled. TOTALED. It still drives, though. Somehow."
	],
	"client_hello": [
		"Hello? Are you the movers? Be CAREFUL with my things!",
		"Oh good, you're here. Please be careful."
	],
	"client_hit": [
		"CAREFUL!",
		"I'm writing a review. RIGHT NOW.",
		"Is that a SCRATCH?!",
		"I could hear that from up here!",
		"Do you people do this on purpose?",
		"I'm adding that to the bill. YOUR bill.",
		"That was a family heirloom!"
	],
	"client_fragile": [
		"NOT THAT ONE!",
		"That survived two wars!",
		"Grandma is rolling in her grave.",
		"Was that the LAMP?!"
	],
	"client_idle": [
		"I'm not getting any younger here!",
		"The tea is getting cold.",
		"My last movers were faster. And they were drunk.",
		"Are you building it down there?"
	],
	"client_flip": [
		"Did you just FLIP my furniture?!",
		"I heard a CRUNCH on the phone!",
		"Is that my wardrobe in the street?!"
	],
	"client_tip": [
		"What was that noise?! Is my furniture alright?!",
		"My neighbour says you're ON YOUR SIDE?!",
		"I'm calling my lawyer."
	],
	"client_result": [
		"Finally.",
		"Well... it's here.",
		"I suppose that will do.",
		"Oh! It's lovely, dears!",
		"Perfect! Have a biscuit!"
	],
	"client_fired": [
		"You're FIRED!",
		"That's it. I'm calling another company."
	],
	"higgins_hello": [
		"Hello? I'm up on the \"9th\" floor, dears!"
	],
	"higgins_fired": [
		"THAT'S IT. I'm calling Bradley."
	],
	"higgins_hit": [
		"That couch belonged to my late husband!",
		"My nephew is a lawyer, you know.",
		"NOT THE VASE!"
	],
	"client_house": [
		"You drove into a HOUSE?!",
		"Was that a building? With my things inside?!"
	],
	"cat": [
		"Meow.",
		"MRAOW.",
		"*judges you*",
		"*sits exactly where you need to step*",
		"*knocks something off a shelf*"
	],
	"karen": [
		"Do you have a PERMIT for that couch?",
		"I'm calling the building manager.",
		"This is a QUIET building.",
		"You scuffed the wallpaper. I SAW it.",
		"In MY day, movers had manners.",
		"Is that couch even up to code?"
	],
	"karen_shouted": [
		"Did you just WHISTLE at me?",
		"Unbelievable. UNBELIEVABLE.",
		"FINE. I'm getting the manager. Don't move."
	],
	"karen_horn": [
		"Was that a HORN? At THIS hour?!"
	],
	"ped_bump": [
		"HEY!",
		"I'm WALKING here!",
		"Excuse YOU.",
		"Watch it, furniture boy!",
		"My coffee!!",
		"Rude."
	],
	"ped_hit": [
		"AAAAAA!",
		"MY HIP!",
		"I'M SUING!",
		"Not again...",
		"Worth it."
	],
	# lying there; back on their feet; and those who saw it
	"ped_groan": [
		"Ow. OW. Ow.",
		"I can see my house from here...",
		"Five more minutes, mom.",
		"Tell my plants I love them.",
		"Is my phone OK?",
		"Nobody move my legs. Where ARE my legs?",
		"I felt that in my TAXES.",
		"Did we win?"
	],
	"ped_after": [
		"I got your NUMBER, pal!",
		"MY BACK! I only have ONE of those!",
		"You'll hear from my chiropractor!",
		"That's what the ROAD is for!",
		"Do you have ANY idea who I was before that?!",
		"I had ONE good knee. ONE.",
		"Where did you get your license, a cereal box?!",
		"I'm fine. I'M FINE. *crack* Not fine."
	],
	"ped_shock": [
		"OH MY GOODNESS!",
		"They just RAN THEM OVER!",
		"Somebody call an ambulance! And a tow truck!",
		"I SAW THAT!",
		"MONSTERS! With a LOGO!",
		"He went right over the ROOF!"
	],
	"ped_help": [
		"Don't move! I watch a LOT of hospital shows.",
		"How many fingers? No, how many do YOU have?",
		"Stay with me! What's your bank card PIN?",
		"Is anyone here a doctor? A vet? A plumber?",
		"You're OK. You look terrible, but you're OK.",
		"Breathe! In AND out!"
	],
	"ped_film": [
		"This is going ON the internet.",
		"Do it again, I had my thumb on the lens!",
		"Three million views. EASY."
	],
	"kid_dodge": [
		"MISSED ME!",
		"Too slow, grandpa!",
		"AGAIN! AGAIN!",
		"My scooter's faster than that!"
	],
	"beast": [
		"That was a COW. It was standing in a field. That's its whole job.",
		"I've got a farmer on line two. The livestock is fine. You're not.",
		"Did I just hear MOOING through the windscreen?",
		"We move furniture. We do not move livestock. Not like THAT."
	],
	"ran_over": [
		"That bump was a PERSON, sweetheart. We move furniture. Not pedestrians.",
		"Did you just... Please tell me that was a mannequin.",
		"I'm putting that one down as 'speed bump'. ONCE.",
		"People pay us to be careful. Pedestrians too, apparently.",
		"Our insurance covers couches. It does NOT cover pedestrians."
	],
	"ped_thrown": [
		"WHO THREW THAT?!",
		"I'M CALLING THE COPS!",
		"WAS THAT A LAMP?!",
		"UNBELIEVABLE.",
		"THIS CITY, I SWEAR"
	],
	"ped_honk": [
		"SORRY!",
		"I'M WALKING HERE!",
		"YEESH!",
		"OKAY OKAY!",
		"WHAT'S YOUR HURRY?!"
	],
	"ped_house": [
		"THERE'S A TRUCK IN MY KITCHEN!",
		"MY HOUSE!",
		"Is this a prank show?"
	],
	# the walk-up: flat 1B (that's where the drilling comes from), and its lobby
	"ped_drill": [
		"FINALLY. A hole that's big enough.",
		"What size bit is THAT?!",
		"I JUST finished that wall!",
		"Do you do ceilings?"
	],
	"ped_lobby": [
		"There's a DOOR. It's right THERE.",
		"You missed the door by a metre.",
		"Back in five minutes!",
		"The elevator's still broken, by the way."
	],
	# somebody walks off with a thing of theirs (picks.gd)
	"ped_robbed": [
		"Are you... are you from the bank?",
		"That's not on the list!",
		"I was SITTING on that!",
		"Take the sofa too, why don't you.",
		"We didn't order any movers!",
		"Put. It. Down.",
		"My mother gave me that!",
		"Mind the doorframe, at least!",
		"Is this a prank? Where's the camera?",
		"Lift with your KNEES!"
	],
	# whoever buys anything at the flea market (market.gd)
	"fence_hello": [
		"Put it on the plate. Don't tell me where it's from.",
		"Is that yours? Don't answer that.",
		"I pay cash. I see nothing. I have very bad eyes.",
		"Pianos! Tell me you've got a piano.",
		"No police, no receipts, no refunds.",
		"Bring me a bench. Any bench. The one in the park, say."
	],
	"fence_buys": [
		"I never saw you. Nice doing business.",
		"Still warm. I'll take it.",
		"That's going straight on eBay.",
		"My wife will love it. Or hers will.",
		"Somebody's going to miss that. Not me.",
		"Sold! To me!",
		"There's a gap in a kitchen somewhere, isn't there.",
		"Same time tomorrow? Same house?"
	],
	"fence_dear": [
		"OH. Oh yes. Close the hatch. CLOSE THE HATCH.",
		"I've waited thirty years for one of those.",
		"Do you have any idea what this... no? Good. Here's some money."
	],
	"fence_junk": [
		"That's not furniture. That's a jigsaw.",
		"You drove here, didn't you. With your eyes shut.",
		"For parts. The part I want is the string."
	],
	"fence_cargo": [
		"That's got somebody's ADDRESS on it. Even I have limits.",
		"Deliver that one first. I'll buy it off THEM."
	],
	# whoever buys what's been fished up, on the pier at Clamshell Cove (scales.gd, fishing.gd)
	"horn_hello": [
		"WHAT?",
		"SPEAK UP!",
		"YES, IT WORKS. I CAN'T HEAR IT, BUT IT WORKS.",
		"STAND ON THE PLATE. NO, THE PLATE. PLATE!",
		"FORTY YEARS I'VE LOOKED AFTER IT. LOVELY AND QUIET UP HERE.",
		"NO THANK YOU, I'VE JUST HAD SOUP."
	],
	"horn_after": [
		"DID SOMEBODY SAY SOMETHING?",
		"BLESS YOU!",
		"WAS THAT THE KETTLE?",
		"IS IT FOGGY? IT'S NOT FOGGY.",
		"I'LL HAVE TO WRITE THAT IN THE BOOK. WHAT WAS IT?",
		"HALF PAST FOUR!"
	],
	"wreck_hello": [
		"Is that the removal van? I ordered it in 1742.",
		"They said between eight and twelve. They didn't say which year.",
		"Careful with the chest. Everything else has already been dropped.",
		"The captain said: turn left at the lighthouse. There was no lighthouse. Yet.",
		"I'd have taken out insurance, but we'd already painted the name."
	],
	"stools_hello": [
		"Five thousand years old. And not one of them has a backrest.",
		"Some say giants. Some say a very ambitious pub.",
		"At midsummer the sun sets exactly where the bar must have been.",
		"Nobody knows how they moved the stones. No receipt was ever found.",
		"Please don't sit on the exhibits. You'd need a ladder, but still."
	],
	"quay_hello": [
		"Whatever it is, put it on the plate. If it's still moving, twice.",
		"Rods are at the end. Hold, let go, pray.",
		"Yesterday somebody caught a sofa. Lovely sofa.",
		"We used to buy fish here. Then people found out about the sofas.",
		"Is it wet? Good. That's how I know it's fresh."
	],
	"quay_buys": [
		"Smells right. Here's your money.",
		"Bit of salt never hurt anybody. Sold.",
		"I'll dry it off and say it's vintage.",
		"That'll look lovely in the holiday cottage.",
		"Fresh off the seabed. My favourite kind."
	],
	"quay_dear": [
		"Forty years on this pier. FORTY YEARS. And you catch THAT?",
		"Don't tell the museum. They'd need a second exhibit.",
		"Put it down gently. GENTLY. Oh, you beauty."
	],
	"quay_junk": [
		"That's not a catch. That's bait.",
		"The sea did that? The sea did NOT do that.",
		"I'll give you what it weighs. In crumbs."
	],
	"quay_cargo": [
		"There's a name on that, and it isn't Neptune's.",
		"I buy what the SEA lost. Not what you're about to lose."
	],
	# behind the other walls (interiors.gd): whoever works there
	"ped_shop": [
		"WE'RE CLOSED!",
		"Do you have a loyalty card?",
		"That's a restocking fee, that is.",
		"Deliveries round the BACK!",
		"Cash or card?",
		"You break it, you bought it. ALL of it."
	],
	"ped_food": [
		"Table for... one truck?",
		"Do you have a reservation?",
		"The kitchen is CLOSED!",
		"No outside vehicles!",
		"I'll get you a menu...",
		"Is this about the review?"
	],
	"ped_office": [
		"Can this wait until after lunch?",
		"Per my last email...",
		"Is this the three o'clock?",
		"I'll put it in the minutes.",
		"Finally. A reason to go home.",
		"Did someone order a truck?"
	],
	"ped_work": [
		"WHO SIGNED FOR THIS?",
		"That's not a loading bay!",
		"Forklift certified, are we?",
		"Health and safety will hear about this!",
		"Put it on the pallet with the others."
	],
	"ped_cinema": [
		"SHHH! The film's on!",
		"Is this the 4D showing?",
		"No spoilers!"
	],
	"ped_church": [
		"We prayed for a sign. Not a TRUCK.",
		"...Amen?",
		"Hallelujah! The new organ!"
	],
	"ped_school": [
		"Is this a fire drill?",
		"Does this count as P.E.?",
		"NO RUNNING IN THE CORRIDORS! Or driving!"
	],
	"ped_terminal": [
		"Is this the 4:15 to Palm Isle?",
		"Delayed AGAIN?",
		"That's not the baggage carousel!"
	],
	"ped_hotel": [
		"Checking in?",
		"Breakfast is at seven!",
		"We do have a car park, you know."
	],
	"ped_leap": [
		"WHOA! WHOA!",
		"THAT'S A SIDEWALK!",
		"MISSED ME!",
		"THE ROAD IS OVER THERE!",
		"LEARN TO STEER!"
	],
	"ped_punch": [
		"OW! What was THAT for?!",
		"I have a FAMILY!",
		"HELP! FURNITURE PEOPLE!",
		"MY FACE! I need that!",
		"You hit like a cushion!",
		"I'll remember that logo!"
	],
	"police_hit": [
		"That's going on your RECORD!",
		"You have the right to remain EMBARRASSED!",
		"Assaulting an officer? With THAT?",
		"License. Registration. ICE PACK."
	],
	"doctor_hit": [
		"Is there a doctor in the... oh.",
		"Two ribs. Maybe three. I'd know.",
		"Take two aspirin and STAY AWAY FROM ME!",
		"That'll be a fifty dollar co-pay!"
	],
	"vicar_hit": [
		"I forgive you. MOSTLY.",
		"Turn the other cheek? I'm OUT of cheeks!",
		"There's a hymn for this. It's a loud one.",
		"HE saw that, you know."
	],
	"punk_hit": [
		"That was ACTUALLY pretty metal!",
		"MY MOHAWK!",
		"Rude! Respect. But rude!",
		"You're SO going in my next song!"
	],
	"biker_hit": [
		"You scratched the JACKET!",
		"Wrong biker, pal!",
		"My mother hits harder than that!",
		"I was having a NICE DAY!"
	],
	"farmer_hit": [
		"I've been kicked by better cows!",
		"MY TURNIPS!",
		"City folk...",
		"That's no way to treat a vegetable!"
	],
	"fisher_hit": [
		"The one that got away was THIS big!",
		"MAN OVERBOARD! Oh, it's me.",
		"I've been slapped by bigger fish!",
		"You'll scare the cod!"
	],
	"mayor_hit": [
		"There goes MY vote!",
		"This will be in my SPEECH!",
		"I CUT RIBBONS in this town!",
		"Do you know who I AM?! ...Anyone?"
	],
	"grandpa_hit": [
		"I survived DISCO, I'll survive this!",
		"My GOOD hip!",
		"In my day we were hit by HORSES!",
		"Speak up, sonny, I'm lying down!"
	],
	"granny_hit": [
		"I have a HANDBAG and I know how to USE it!",
		"That was my NEW hip!",
		"Wait till I tell the bridge club!",
		"Your mother will HEAR about this!"
	],
	"kid_hit": [
		"AGAIN! AGAIN!",
		"I'm telling MOM!",
		"WHEEEE!",
		"You're a BAD mover!"
	],
	"student_hit": [
		"Does this get me out of the exam?",
		"MY THESIS!",
		"I can't afford to be injured!",
		"I had three hours of sleep. This helps."
	],
	"beach_hit": [
		"My TAN!",
		"Totally harshing the vibe!",
		"I had SUNSCREEN on that side!",
		"Sand. Everywhere. Again."
	],
	"teacher_hit": [
		"See me AFTER class!",
		"That's a DETENTION!",
		"F! F minus!",
		"I'm not angry. I'm DISAPPOINTED."
	],
	"pilot_hit": [
		"MAYDAY! MAYDAY!",
		"I usually do the flying.",
		"That landing was NOT textbook.",
		"Tray tables UP!"
	],
	"waiter_hit": [
		"The SOUP!",
		"I'll be adding a service charge!",
		"Was everything to your liking?!",
		"That was table seven's!"
	],
	"office_hit": [
		"I have a MEETING!",
		"This could have been an EMAIL!",
		"My lawyer will call YOUR lawyer!",
		"I'm working from home tomorrow!",
		"HR IS GOING TO LOVE THIS!"
	],
	"dog_hit": [
		"NOT in front of the dog!",
		"He's never going to trust furniture again!",
		"Bite him, Princess!",
		"HOLD MY LEASH!"
	],
	"ped_hello": [
		"Morning!",
		"Nice overalls.",
		"Heavy day?",
		"You lot moved my aunt. She's still looking for the lid.",
		"Mind the curb!",
		"Lovely weather for a sofa.",
		"Is that the famous truck?"
	],
	"ped_boom": [
		"WHAT WAS THAT?!",
		"RUUUUN!",
		"NOT ON A TUESDAY!",
		"IT'S THE MOVERS! IT'S ALWAYS THE MOVERS!"
	],
	"carjacked": [
		"HEY! THAT'S MY CAR!",
		"MY GROCERIES ARE IN THERE!",
		"I'M CALLING YOUR BOSS!",
		"AT LEAST USE THE INDICATOR!",
		"I STILL OWE 40 PAYMENTS ON THAT!",
		"The seat is set for ME!",
		"THIS IS A RESIDENTIAL ZONE!",
		"Fine! It pulls to the left anyway!"
	],
	"op_begin": [        # (the first thing Dot says after the opening scene)
		"Welcome to the emergency services, movers. Nothing's on fire yet. Until it is: Mrs. Higgins, from 1 Maple Ln to 9 Higgins St. The elevator is broken.",
		"Welcome to the emergency services, movers. Nothing's on fire yet, so do your usual. Try to keep it that way.",
	],
	"fr_intro": [
		"Day off, crew. No clients, no clock. The truck's yours, the city's yours. Please return both in one piece.",
		"Free roam. Nobody is paying you today, so please don't break anything expensive. Or anything."
	],
	"wanted": [
		"There's a policeman asking about you. I said we've never met.",
		"The police want a word. Several words. Most of them are numbers.",
		"Blue lights, your way. Smile. Not that smile.",
		"A patrol car's on you now. They have doughnuts. They're in a mood anyway.",
		"Two stars! On our reviews that would be an improvement.",
		"The police scanner just said 'furniture van' and sighed.",
		"Three stars. The whole station's out. The doughnuts are UNATTENDED.",
		"They've cancelled lunch for you. Do you know how serious that is?",
		"Every blue light in town is coming to see your driving.",
		"Four stars! I'm taking our name off the truck. From here. With my mind.",
		"The sergeant is out of his chair. Nobody has seen that since spring.",
		"They're closing roads. For US. We couldn't even get a parking permit.",
		"FIVE stars. I'm framing it. It's the only five stars we'll ever get.",
		"That's everybody. That's every policeman there is. Who's watching the doughnuts?",
		"I've told them you're a freelancer. Good luck, freelancer."
	],
	"lost_cops": [
		"They've lost you. They're blaming the map.",
		"Police radio says 'gone'. Then somebody ordered lunch.",
		"You're clear. Act natural. More natural than that.",
		"They've given up. One of them is hugging a hydrant, all out of breath.",
		"Gone quiet. Now come out of the hedge."
	],
	"block": [
		"They're closing a road up ahead. It's not for repairs.",
		"Road block coming up. They've poured icing all over the tarmac. It smells amazing.",
		"Two patrol cars across the road ahead. Even WE don't park like that."
	],
	"cop_block": [
		"ROAD CLOSED! BECAUSE OF YOU!",
		"THAT'S FAR ENOUGH! I HOPE!",
		"WE'VE ICED THE ROAD! IT WAS KEVIN'S IDEA!",
		"STOP! THAT'S A NEW CAR! I'VE ONLY JUST WAXED IT!",
		"TURN ROUND! NO! DON'T TURN ROUND!"
	],
	"odd_ice_cream": [
		"They've borrowed the ice cream van. If you hear music, drive faster.",
		"That's an ice cream van with a blue light on. It has a flake AND a warrant."
	],
	"odd_bus_school": [
		"There's a school bus after you. It's full of policemen. They're singing.",
		"They've run out of patrol cars. They've not run out of school buses."
	],
	"heli_up": [
		"They've sent up the helicopter. We pay for that, you know. Well, YOU do.",
		"There's a helicopter looking for you. Do an impression of a pigeon.",
		"That noise isn't your engine this time. Look up. Don't wave.",
		"Helicopter. It can't see through roofs. I'm only saying."
	],
	"heli_home": [
		"The helicopter's gone home. Out of fuel, or out of doughnuts. It was a bad line.",
		"The helicopter's gone for a refill. Take your time. No. Don't."
	],
	"heli_loud": [
		"THIS IS THE POLICE. YOU ARE SURROUNDED. BY ONE HELICOPTER.",
		"PUT DOWN THE SOFA AND NOBODY GETS HURT.",
		"WE CAN SEE YOU. WE CAN SEE YOUR HOUSE. OH! WE CAN SEE MY HOUSE!",
		"PLEASE STOP RUNNING IN CIRCLES. THE LIGHT IS GETTING DIZZY.",
		"THIS IS VERY LOUD, ISN'T IT? SORRY, EVERYBODY ELSE.",
		"GIVE YOURSELF UP. KEVIN NEEDS THE TOILET.",
		"IF YOU CAN HEAR THIS, WAVE. THANK YOU. THAT'S YOU, THEN."
	],
	"heli_lost": [
		"COME OUT, WHEREVER YOU ARE! ...PLEASE?",
		"WE KNOW YOU'RE DOWN THERE. WE'RE FAIRLY SURE.",
		"HAS ANYBODY SEEN A MOVER? ANYBODY? HELLO?"
	],
	"heli_drop": [
		"DOUGHNUT AWAY!",
		"INCOMING! IT'S CINNAMON!",
		"FAMILY SIZE, COMING DOWN!"
	],
	"cop_stop": [
		"STOP! IN THE NAME OF THE LAW! AND MY KNEES!",
		"POLICE! STAND STILL! PLEASE!",
		"OI! MOVER! STOP MOVING!",
		"HALT! OR I'LL SAY HALT AGAIN!",
		"STAY WHERE YOU ARE! IT'S EASIER FOR EVERYONE!"
	],
	"cop_out": [
		"ALL UNITS! WELL, BOTH OF US!",
		"There they are! Finish your doughnut, Kevin!",
		"Out of the car, partner! I'll take the slow one!",
		"I'm getting too old for this. I'm thirty-four.",
		"GO GO GO! No, the OTHER left!"
	],
	"cop_grab": [
		"GOT YOU!",
		"You're coming with me. Mind your head.",
		"Hands where I can see them! Oh, they're full.",
		"That's a very nice arrest, if I say so myself.",
		"Nobody outruns the law! ...Twice!"
	],
	"cop_lost": [
		"Where'd they go?",
		"They were RIGHT here.",
		"Check the hedge. You check the hedge.",
		"I need... a minute. And a sandwich.",
		"Did you see a mover? About this tall? Guilty-looking?"
	],
	"cop_puff": [
		"Hold on. Stitch. STITCH.",
		"You run... I'll... supervise.",
		"Two doughnuts... too many.",
		"Could you... run... slower? Thanks.",
		"Go on without me! Tell my desk I love it!",
		"They don't pay me by the metre."
	],
	"cop_break": [
		"One of them's turned back. It's their doughnut break, and it's in the contract.",
		"Unit seven's going home: shift's over. Crime can wait till Monday.",
		"A patrol car's given up on you. They said you weren't worth the petrol. Rude.",
		"One less behind you. They stopped for ice cream. With the siren on."
	],
	"cop_throw": [
		"HAVE A DOUGHNUT!",
		"DOUGHNUT AWAY!",
		"That one was my LUNCH!",
		"GLAZE 'EM!",
		"FIRE! I MEAN, JAM!"
	],
	"cop_ticket": [
		"Sign here. And here. And here, for the hedge.",
		"That'll come out of your wages.",
		"Do you know why I'm giving you this? So do I. It's a long list.",
		"Keep the pen. No, give me the pen."
	],
	"cop_cell": [
		"Morning. The lock's broken. Just pretend, would you? It's good for morale.",
		"You get one phone call. Dot hung up already.",
		"Breakfast's at seven. It's a doughnut. It's always a doughnut.",
		"The mime hasn't said a word about you. We're getting somewhere, though.",
		"You're free to go. You were the whole time. Mind the door.",
		"We've looked through your pockets. Why do you carry that much tape?"
	],
	"cop_evict": [
		"Hey! That's a POLICE car! It says so on the SIDE!",
		"You can't steal THIS one!",
		"MY SANDWICH IS IN THERE!",
		"Give it back! I signed for that!"
	],
	"cop_punched": [
		"You did NOT just do that.",
		"Assault on an officer! With a MITTEN!",
		"Right. THAT'S going in the notebook.",
		"My hat! You knocked my HAT!"
	],
	"cop_up": [
		"OI! COME BACK WITH THAT!",
		"Right. RIGHT. Now I'm running.",
		"Backup! I need backup! And a lift!",
		"I'll have you know I was FIFTH at the police sports day!"
	],
	"gar_first": [
		"Going to keep that one? Leave it in one of our bays at the depot and it's yours. That's how it works. I made that up.",
		"We've got six empty bays at the depot. I'm not saying anything. I'm saying six. Empty. Bays."
	],
	"gar_kept": [
		"It's ours now. I've written 'ours' on it in the book.",
		"Nice. That one's got a home. More than I can say for the last owner.",
		"Parked in our bay, so it's our car. That's the law. I think.",
		"I'll have a key cut. Oh, it's got a screwdriver in it. Even better."
	],
	"gar_big": [
		"That doesn't go in a bay. That's not a car, that's a building.",
		"No. It won't fit. We've tried. There's a plaque."
	],
	"gar_full": [
		"Six bays, six cars. Sell one next door, or stop stealing. I know which it'll be.",
		"There's no room. I'm not parking it in the break room again."
	],
	"gar_towed": [
		"We've fetched your car. In three goes. It's back in its bay, good as new.",
		"Your car's home. The tow truck driver cried a bit.",
		"I had them put your car back together. There was a bit left over. It's on my desk."
	],
	"gar_shop": [
		"BODGE and DODGE say thank you. They also say 'no refunds'. In that order.",
		"That's coming out of the coffee money, you know.",
		"They've promised it's legal. They crossed their fingers, but they promised.",
		"Lovely. It'll look great upside down."
	],
	"gar_papers": [
		"They've thrown in the papers. It's your car now. Your name is 'Trevor'.",
		"New owner, new number, new life. Take it home when they're done."
	],
	"gar_poor": [
		"You can't afford that. Have you considered working?",
		"The card's been declined. The card laughed.",
		"Not enough in the bank. There's a piano on Maple Lane that pays, just saying."
	],
	"gar_sold": [
		"Sold. By tonight it'll be four toasters and a bench.",
		"They've bought it. They paid in coins. I'll be here a while.",
		"Money's in the bank. The car was never here. What car?"
	],
	"gar_wished": [
		"That's the one they were after! Double money. Don't ask what it's for. I asked.",
		"Double! They hugged it. I've never been hugged like that."
	],
	"gar_hot": [
		"BODGE and DODGE are shut. They can see the blue lights from there.",
		"Lose the police first. They don't like having the police in the pictures."
	],
	"gar_lost": [
		"New paint, new car. The police are asking everybody about the OLD colour.",
		"They've driven right past you. One of them said 'nice colour'."
	],
	"fr_stole": [
		"Is that... not our truck? Dispatch did not see that. Dispatch is looking at a spreadsheet.",
		"If anyone asks, you're test-driving it.",
		"That car is not on our insurance. Nothing is on our insurance.",
		"Lovely car. Whose is it? No, don't tell me.",
		"I'm turning the radio down so I can't hear the sirens."
	],
	"air_around": [
		"That airliner went round again because of you. Two hundred people say hi.",
		"Tower would like the runway back. Tower is using the capital letters.",
		"You're standing on a runway. It's the long flat bit with the planes on it.",
		"They're circling till you move. They have peanuts. They can wait."
	],
	"air_down": [
		"Did something just fall out of the sky? Was it ours? Say it wasn't ours.",
		"The tower has stopped using words. It's just one long vowel now.",
		"That was somebody's flight. They're going to miss their connection."
	],
	"fr_air": [
		"That has wings. Do any of you have a licence? No? Super.",
		"Tower is asking who is on the runway. I said 'the weather'.",
		"Up is up, down is free. Please don't use the free one.",
		"I found the manual. It's four hundred pages. Page one says 'don't'.",
		"If you see a goose, it has right of way."
	],
	"fr_boat": [
		"That's not one of ours. It isn't really anyone's. Mind the seagulls.",
		"Port is left, starboard is right, and forward is where the rocks are.",
		"A boat! The good news: no traffic lights. The bad news: no brakes.",
		"If water comes in, that's the wrong side of the boat. Tell it.",
		"Life jackets are under the seat. The seat is under the water. Usually."
	],
	"race_gold": [
		"First! Dash is telling everybody the sun was in his eyes.",
		"Gold! And nothing in the back got broken. Because there was nothing in the back.",
		"You beat Dash! He's asked for the wheels to be measured.",
		"A new champion! Please don't ever drive like that with a piano."
	],
	"race_silver": [
		"Silver. That's gold with somebody in front of it.",
		"Not bad at all! Dash could hear you coming, at least.",
		"Second to a man whose van has two doors missing. Still, second!"
	],
	"race_bronze": [
		"Bronze. The post office is about as quick, and they take a lunch break.",
		"You arrived! That's most of this job, really.",
		"Third out of two. That takes some doing."
	],
	"race_none": [
		"Dash has gone home. He left the light on for you.",
		"Well, everybody else would've been faster, but they weren't there.",
		"That was a lovely drive. It was meant to be a race."
	],
	"race_early": [
		"That's a false start! Three seconds on the clock.",
		"Go comes after one. Three seconds for that."
	],
	"race_over": [
		"I'll take that as a no, then. Race over.",
		"Dash says you owe him a race. And a sandwich."
	],
	"boat_down": [
		"It was a boat. Now it's more of a collection.",
		"Man overboard! And seat. And motor. And boat.",
		"I've told the harbour master it's 'modular'.",
		"You hit the only solid thing in four square miles of water."
	],
	"fr_bike": [
		"A bicycle. Good for the planet, bad for the cargo.",
		"Helmet? No? Okay. Bold.",
		"Ring the little bell. Go on. For me."
	],
	"fr_vehicle": [
		"You took the boat out? Without a job? The fuel comes out of your pay.",
		"Is that the company plane? Please land it somewhere I can see it.",
		"The train runs on a timetable. You are not on the timetable."
	],
	"medic": [
		"Where does it hurt? ...Everywhere? Good, that's normal.",
		"Follow my finger. No, the OTHER finger.",
		"Don't move. Unless you can. CAN you? Great!",
		"I've seen worse. Today. Twice.",
		"Is anybody here a doctor? Oh. Right. Me.",
		"How many fingers? ...I'm asking because I lost count."
	],
	"medic_done": [
		"All done! That'll be four thousand dollars.",
		"They'll live. Statistically.",
		"Two aspirins and a new pair of trousers.",
		"I put a plaster on it. On what? On everything.",
		"Next! ...There's no next? What a lovely day."
	],
	"patched": [
		"I can feel my legs! All three!",
		"Good as new! ...Newish.",
		"Thank you, doctor! It IS doctor, right?",
		"Can I keep the lollipop?",
		"I'm going to sue EVERYBODY! Bye!"
	],
	"fire_come": [
		"Stand back! Further! Not THAT far!",
		"Who ordered the well-done?",
		"Finally! It's been cats in trees all week!",
		"Water ON! ...Other way round, Dave!",
		"Nobody panic! That's OUR job!"
	],
	"fire_done": [
		"It's out. Nobody tell it any jokes.",
		"And THAT'S how you wash a car.",
		"Smells like barbecue. I hate that I'm hungry.",
		"One engine, medium rare."
	],
	"report_see": [
		"Well, well, well. Who parked THIS?",
		"Nobody touch anything! ...You touched it, didn't you.",
		"What do we have here? Don't tell me. I'm enjoying it.",
		"That's not how they look in the brochure."
	],
	"report_ask": [
		"Right. How do you spell 'concave'?",
		"So the lamp post came out of NOWHERE. Uh-huh.",
		"Height? Weight? ...Of the CAR.",
		"Cause of accident: movers. It's always movers.",
		"I've run out of boxes to tick. Draw me a sad face."
	],
	"argue_see": [
		"Oh no. Oh no no no.",
		"What was THAT?!",
		"My bumper! My beautiful bumper!",
		"I felt that in my TEETH!",
		"There were two coffees in there. WERE."
	],
	"argue_hit": [
		"Do you SEE this? That's a dent! Those cost extra!",
		"Red means STOP! It's been red since 1920!",
		"I hope it was a very important text!",
		"That's my MOTHER'S car!",
		"You had the whole road! You chose ME!",
		"What do you drive with, your ELBOWS?",
		"I just waxed it! You can still SMELL the wax!",
		"Look at it! LOOK AT IT! It's concave now!"
	],
	"argue_did": [
		"I was answering my wife!",
		"You braked! Who BRAKES?",
		"It buffs right out! ...Probably.",
		"There was a very interesting pigeon.",
		"Can we agree it was the sun?",
		"I've got insurance! I think. Somewhere.",
		"In my defence, I wasn't looking.",
		"Honestly? It suits it."
	],
	"boil": [
		"It's not supposed to do that. Is it?",
		"I JUST put water in it! In March!",
		"Come on. Come ON. Not here.",
		"Smells like soup. Why does it smell like soup?",
		"The little red light was on. I thought it was decorative."
	],
	"boil_phone": [
		"Yes, hello. It's steaming. No, not me. The CAR.",
		"Where am I? Next to a tree. ...The green one.",
		"What do you mean, 'press three for smoke'?",
		"Forty minutes? I'll be an old person in forty minutes!"
	],
	"boil_done": [
		"I hit it with a shoe. It's fixed.",
		"There. Tape. Is there anything it can't do?",
		"I took a part out. It runs better without it.",
		"Good as... well. Good."
	],
	"yell": [
		"Hey! There's somebody IN this one!",
		"Is that how you park? BY EAR?",
		"I saw that! My whole CAR saw that!",
		"That's coming out of your deposit!",
		"You movers! You're all the SAME!",
		"Did you even PASS a test?"
	],
	"taxi_out": [
		"Keep the change! It's a button.",
		"Best ride of my life. I had my eyes shut.",
		"He took the scenic route. Twice.",
		"Thank you! Never again!",
		"I feel sick. Five stars."
	],
	"bins": [
		"You would not BELIEVE what people throw away.",
		"Ooh. That lamp's still good.",
		"Mondays. Every day is Mondays.",
		"This one's moving. I'm not looking."
	],
	"cones": [
		"One of everything!",
		"Ice cream! ICE CREAM!",
		"Me first! I'm TINY!",
		"Is 'breakfast' a flavour?",
		"Three scoops. No. Four. No. ALL.",
		"It's never too cold for this!"
	],
	"bus_wait": [
		"Not mine. It's never mine.",
		"Forty minutes, and it's the wrong number.",
		"I live here now.",
		"The sign says 'soon'. It's said 'soon' since May."
	],
	"driver_crash": [
		"MY CAR!!",
		"I JUST GOT IT DETAILED!",
		"ARE YOU KIDDING ME?!",
		"INSURANCE! INSURANCE!",
		"THAT'S A LEASE!"
	],
	"chef_hit": [
		"MON DIEU!",
		"MY BAGUETTE!",
		"Zis is a CATASTROPHE!",
		"I am calling my mother!"
	],
	"tourist_hit": [
		"Is this part of the tour?!",
		"Honey! Get the camera!",
		"Five stars! Very authentic!",
		"Nobody told me about the trucks!"
	],
	"courier_hit": [
		"Your order is going to be LATE!",
		"There goes my rating!",
		"That was somebody's SOUP!",
		"I'm not paid enough for this!"
	],
	"worker_hit": [
		"I'm on my BREAK!",
		"That's a safety violation!",
		"Good thing I wore the hat!",
		"I'm filing a report. Tomorrow."
	],
	"skater_hit": [
		"Sick! Again!",
		"BRO! BRO!",
		"Did you get that on camera?!",
		"Ten out of ten. Would get hit again."
	],
	"parent_hit": [
		"Not in front of the BABY!",
		"I haven't slept in two YEARS!",
		"MY COFFEE!",
		"He's FINE! He's laughing!"
	],
	"mime": [
		"*screams silently*",
		"*mimes calling a lawyer*",
		"*is trapped in an invisible box*",
		"*shakes a silent fist*",
		"*mimes a very rude gesture*",
		"*silently writes a bad review*"
	],
	"potty": [
		"OCCUPIED!",
		"HEY! I'M IN HERE!",
		"SERIOUSLY?!",
		"KNOCK FIRST!"
	],
	"shopkeeper": [
		"MY WINDOW!!",
		"WE'RE CLOSED NOW. FOREVER.",
		"WHO TAUGHT YOU TO DRIVE?!",
		"I'M TELLING YELP!",
		"THAT WAS LOAD-BEARING GLASS!"
	]
}
