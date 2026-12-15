#!/usr/bin/env python3
"""Voice lines for Fragile Movers: every character speaks instead of popping text on screen.

The line table below is the single source of truth. This tool:
  1. writes godot/scripts/voice_lines.gd (subtitle text per group, which voices exist),
  2. synthesizes every line with Piper TTS (LibriTTS voice, CC BY 4.0) in each voice,
  3. cleans it up with ffmpeg (trim, level, pitch, old-age wobble, radio for dispatch)
     and writes godot/assets/voice/<voice>/<group>_<n>.ogg.

  python3 tools/make_voice.py --piper PATH/piper --model PATH/en-us-libritts-high.onnx [--force] [--only GROUP]

Unchanged lines are skipped (a manifest keeps a hash of text + voice settings).
"""
import argparse, hashlib, json, os, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.path.join(ROOT, "godot")
OUT = os.path.join(GODOT, "assets", "voice")
GD = os.path.join(GODOT, "scripts", "voice_lines.gd")

# name: speaker (LibriTTS index in the Piper model), length scale, noise, pitch (semitones), effects
VOICES = {
    "dot":    dict(spk=352, length=0.93, noise=0.62, pitch=0.0, fx="radio"),     # dispatch, on the truck radio
    "granny": dict(spk=560, length=1.10, noise=0.72, pitch=1.0, fx="old"),       # Mrs. Higgins & co.
    "oldman": dict(spk=400, length=1.08, noise=0.70, pitch=0.0, fx="old"),
    "man":    dict(spk=304, length=0.98, noise=0.68, pitch=0.0, fx=""),
    "woman":  dict(spk=568, length=0.97, noise=0.68, pitch=0.0, fx=""),
    "young":  dict(spk=24,  length=0.92, noise=0.72, pitch=0.0, fx=""),
    "karen":  dict(spk=144, length=0.92, noise=0.60, pitch=0.5, fx=""),
    "ped_m":  dict(spk=136, length=0.95, noise=0.70, pitch=0.0, fx=""),
    "ped_f":  dict(spk=96,  length=0.95, noise=0.70, pitch=0.0, fx=""),
    "kid":    dict(spk=56,  length=0.90, noise=0.72, pitch=2.0, fx=""),
    "mover1": dict(spk=72,  length=0.90, noise=0.72, pitch=0.0, fx=""),
    "mover2": dict(spk=768, length=0.90, noise=0.72, pitch=0.0, fx=""),
    "mover3": dict(spk=232, length=0.90, noise=0.72, pitch=0.0, fx=""),
    "mover4": dict(spk=192, length=0.90, noise=0.72, pitch=0.0, fx=""),
}

CLIENTS = ["granny", "oldman", "man", "woman", "young"]
MOVERS = ["mover1", "mover2", "mover3", "mover4"]
PEDS = ["ped_m", "ped_f", "granny", "kid", "man", "woman", "young", "oldman"]

# group: (voices, [lines]). A line is "text" or ["subtitle", "what the voice actually says"].
GROUPS = {
    # ------------------------------------------------------------ dispatch (Dot, on the radio)
    "intro": (["dot"], [
        ["Morning, crew. Dot from dispatch. Mrs. Higgins is moving to the \"9th\" floor of 9 Higgins St. The elevator is broken. Load up at 1 Maple Ln and drive gently.",
         "Morning, crew. Dot from dispatch. Missus Higgins is moving to the ninth floor of nine Higgins Street. The elevator is broken. Load up at one Maple Lane, and drive gently."],
        "Dave says it's just a few boxes. It is never just a few boxes.",
        "Mr. Pebble's gnomes. Every gnome has a name. Don't drop Gerald.",
        "The Patels. A fridge, a washing machine and a microwave. Lift with your legs. All four of them.",
        "Captain Gill's aquarium. The fish are still in the tank. Drive like the fish are watching.",
        "Valentina needs two tall mirrors up the stairs. Seven years of bad luck per mirror. Careful.",
        "Lars and the band have a gig in an hour. Everything must arrive. The drummer must arrive. Probably.",
        ["Professor Tock's grandfather clock hasn't been late in 200 years. Today is a big day for it.",
         "Professor Tock's grandfather clock hasn't been late in two hundred years. Today is a big day for it."],
        ["Madame Beaux. A marble bust, two originals and a vase. Darling. Please.",
         "Madame Bow. A marble bust, two originals, and a vase. Darling. Please."],
        ["Kevin's cousin has an arcade cabinet. 80 kilos. Do NOT reset the high score.",
         "Kevin's cousin has an arcade cabinet. Eighty kilos. Do not reset the high score."],
        ["It's a piano. 120 kilos. It's out of tune already, but don't tell the Maestro.",
         "It's a piano. A hundred and twenty kilos. It's out of tune already, but don't tell the Maestro."],
        "Yard Sale Yolanda. Ten things, one truck, zero patience. Load it like Tetris.",
        ["Nina's moving into Apt 9. A mattress, a couch and a fridge. Karen is home. Karen is always home.",
         "Nina's moving into apartment nine. A mattress, a couch, and a fridge. Karen is home. Karen is always home."],
        ["Mr. Grimsby's old house. Nobody has lived there since 1974. The clock still ticks. Don't ask why. Just hurry.",
         "Mister Grimsby's old house. Nobody has lived there since nineteen seventy four. The clock still ticks. Don't ask why. Just hurry."],
        ["The Mayor's mother is moving into Apt 9. On camera. Everything up the stairs. No pressure.",
         "The Mayor's mother is moving into apartment nine. On camera. Everything up the stairs. No pressure."],
        "Sly Sid is leaving before the landlord wakes up. Quietly. And stop honking.",
        "The Strikers. Six bowling trophies. Each one is the important one.",
        "Mrs. Whiskers. Three cat towers. The cats are already there. They are judging you.",
        "Bubbles McGee is opening a laundromat. Three washing machines. They will wobble. They always wobble.",
        "Captain Gill is back. Two aquariums now. The fish have friends. The friends have friends.",
        ["Lady Featherstonehaugh. It's pronounced \"Fanshaw\". Everything is older than your grandparents and costs more than your truck.",
         "Lady Fanshaw. Everything is older than your grandparents, and costs more than your truck."],
        "The band got back together. Soundcheck in six minutes. The drums go in first. The drummer goes in last.",
        "Mr. Pebble again. Ten gnomes this time. Gerald is back. Gerald remembers what you did.",
        ["Two arcade cabinets, 80 kilos each, at night. Insert coin to continue.",
         "Two arcade cabinets, eighty kilos each, at night. Insert coin to continue."],
        ["Valentina again. Three mirrors up the stairs. That's 21 years of bad luck. She calls it content.",
         "Valentina again. Three mirrors up the stairs. That's twenty one years of bad luck. She calls it content."],
        ["Chef Boulanger. Two fridges, two microwaves and every plate in France. Vite! VITE!",
         "Chef Boolan-jay. Two fridges, two microwaves, and every plate in France. Hurry. Hurry!"],
        "Gary and Linda are splitting up. Gary gets the couch. Linda gets the couch. Nobody gets the gnome.",
        "Dr. Dusty. Two marble busts, at night, past a sleeping guard. It's legal. Probably.",
        ["The Maestro's farewell concert. Two pianos up to Apt 9. Mrs. Higgins has front-row seats.",
         "The Maestro's farewell concert. Two pianos, up to apartment nine. Missus Higgins has front row seats."],
        ["After all that, Mrs. Higgins is moving out. Down the stairs this time. Everything. Again.",
         "After all that, Missus Higgins is moving out. Down the stairs this time. Everything. Again."],
        # the newer jobs, out in the new districts
        ["DJ Funkmeister's disco ball. It's older than you and it has seen things. Night shift. Groove gently.",
         "Dee Jay Funkmeister's disco ball. It's older than you, and it has seen things. Night shift. Groove gently."],
        ["Chad's treadmill goes up to Apt 9. Chad says he lifts. Chad will not be lifting.",
         "Chad's treadmill goes up to apartment nine. Chad says he lifts. Chad will not be lifting."],
        ["Big Earl's hunting lodge. The moose is called Gerald Sr. Do not make eye contact with Gerald Sr.",
         "Big Earl's hunting lodge. The moose is called Gerald Senior. Do not make eye contact with Gerald Senior."],
        ["Señora Espina's cacti. Six feet tall, and they do not want a hug. Carry them in short bursts.",
         "Senyora Espina's cactuses. Six feet tall, and they do not want a hug. Carry them in short bursts."],
        ["Tiffany's wedding is in one hour. A cake, a chandelier and two flamingos. Don't ask about the flamingos.",
         "Tiffany's wedding is in one hour. A cake, a chandelier, and two flamingos. Don't ask about the flamingos."],
        ["Lord Fancypants III. Armour, a golden harp and an antique toilet, up to Apt 9. All priceless. Especially the toilet.",
         "Lord Fancypants the Third. Armour, a golden harp, and an antique toilet, up to apartment nine. All priceless. Especially the toilet."],
        ["Brody's pool party. Three inflatable flamingos at midnight. They will try to fly away. Don't let them.",
         "Brody's pool party. Three inflatable flamingos, at midnight. They will try to fly away. Don't let them."],
    ]),
    "twist_rush": (["dot"], ["It's a rush job. Half the usual time. Go, go, go!"]),
    "twist_fragile": (["dot"], ["Everything's extra fragile today. Don't even breathe on it."]),
    "twist_heavy": (["dot"], ["Heavy stuff today. Anything over forty kilos needs two of you."]),
    "twist_night": (["dot"], ["Night shift. It's dark, people are asleep, and so is common sense."]),
    "twist_karen": (["dot"], ["Karen is in the building. Don't make eye contact."]),
    "twist_drill": (["dot"], ["Oh, and Drill Guy is renovating again. Hold on to something."]),
    "twist_sneeze": (["dot"], ["Somebody on the crew has a cold. Don't sneeze on the vase."]),
    "twist_neighbour": (["dot"], ["A nosy neighbour is out today. Go around. Smile."]),
    # tutorial: said the first time it matters
    "tut_grab": (["dot"], ["Look at something and hold the left mouse button to grab it."]),
    "tut_hold": (["dot"], ["Mouse wheel brings it closer. Right click throws it. Please don't throw it."]),
    "tut_truck": (["dot"], ["Hop in the truck with E. W drives, S brakes. Gently."]),
    "tut_strap": (["dot"], ["Strap the cargo down: look at it and press F. Loose cargo is flying cargo."]),
    "tut_arrow": (["dot"], ["Follow the arrow in the corner. And mind the corners. The truck tips."]),
    "tut_couch": (["dot"], ["Get the couch onto Mrs. Higgins' rug and let go. Everything else goes in the flat too."]),
    "tut_zone": (["dot"], ["Everything goes in the drop-off zone. Put it down and let go."]),
    "tut_handover": (["dot"], ["Running late? Press G to hand over what's already there."]),
    "tut_shout": (["dot"], ["H honks the horn. Q shouts. Both annoy Karen."]),
    # events
    "crash": (["dot"], ["What was that crunch?", "That's coming out of your pay.", "Insurance won't cover that.",
                        "Who put a wall there?", "I felt that from the office.", "Was that the truck? Tell me that wasn't the truck."]),
    "tipped": (["dot"], ["Is the truck on its side? Again? Stand next to it and press E to push it back up.",
                         "The truck is lying down. Trucks don't do that. Press E next to it to flip it.",
                         "Over she goes. Get out and flip it back with E."]),
    "flipped_back": (["dot"], ["Back on its wheels. Nobody saw that.", "Okay. We never speak of this.", "Good as new. Ish."]),
    "broke": (["dot"], ["Was that fragile? Tell me that wasn't fragile.", "That one's coming out of your paycheck.",
                        "Congratulations. It's modern art now.", "I heard that break over the radio.",
                        "Sweep it into a box. Nobody will notice.", "Well. One less thing to carry."]),
    "void": (["dot"], ["Where did it go? Did it just fall out of the world?", "It's gone. Thirty percent off. Your pay, not the item."]),
    "strap_snap": (["dot"], ["A strap just snapped! Grab that cargo!", "Snap! There goes a strap."]),
    "nothing_here": (["dot"], ["There's nothing at the drop-off yet. Bring the stuff first.", "Hand over what? There's nothing there."]),
    "karen_gone": (["dot"], ["Karen went to get the manager. The corridor is free. Go, go, go!", "Karen's gone. Move it, move it!"]),
    "drill": (["dot"], ["That noise? Drill Guy in 1B. He's renovating. Again.", "Drill Guy's at it again. Hold on to the vase."]),
    "joined": (["dot"], ["New mover on the crew. Try not to break them.", "Another pair of hands. More hands to drop things with.",
                         "Someone joined. Say hi. Then lift something."]),
    "corners": (["dot"], ["Easy on the corners!", "Slow down! The vase is screaming.", "That's a truck, not a race car!",
                          "Two wheels is not a driving style!"]),
    "let_go": (["dot"], ["That's the spot. Now let go.", "Put it down. Gently. Let go."]),
    "put_in_zone": (["dot"], ["Everything goes in the drop-off zone.", "Bring the rest in. Every last box."]),
    "hand_over": (["dot"], ["You're running late. Press G to hand over what you've got."]),
    "strap_tip": (["dot"], ["Strap the cargo down. Look at it and press F.", "Loose cargo is flying cargo. F to strap it."]),
    "late": (["dot"], ["You're running late. The client is getting angry.", "Tick tock, crew. The clock is not on your side."]),
    "rage": (["dot"], ["The client is furious. Maybe stop breaking things?", "The client just called me. Twice. Screaming."]),
    "won": (["dot"], ["Job done. Not bad. Not good either. Done.", "Delivered! I'll tell the boss you were wonderful.",
                      "That's a wrap. Back to base.", "Nice work, crew. Somebody check the truck for dents."]),
    "lost": (["dot"], ["That's it, the client fired us. Back to base.", "Well. That happened. Back to base.",
                       "I'm going to need you to fill in some forms."]),
    "house_hit": (["dot"], ["Did you just drive through a wall?", "The building is not a shortcut!",
                            "Somebody just called about a truck in their living room.", "That house was load-bearing!"]),
    "car_wreck": (["dot"], ["Did you just total someone's car?", "That car was parked! PARKED!",
                            "I'm sending the insurance people a fruit basket."]),
    "truck_hurt": (["dot"], ["The truck is smoking. Is that normal? That's not normal.", "Please bring the truck back in one piece. Or two. Two is fine.",
                             "The boss is going to see that dent."]),
    "truck_wrecked": (["dot"], ["The truck is totaled. TOTALED. It still drives, though. Somehow."]),

    # ------------------------------------------------------------ clients
    "client_hello": (CLIENTS, ["Hello? Are you the movers? Be CAREFUL with my things!", "Oh good, you're here. Please be careful."]),
    "client_hit": (CLIENTS, ["CAREFUL!", "I'm writing a review. RIGHT NOW.", "Is that a SCRATCH?!", "I could hear that from up here!",
                             "Do you people do this on purpose?", "I'm adding that to the bill. YOUR bill.", "That was a family heirloom!"]),
    "client_fragile": (CLIENTS, ["NOT THAT ONE!", "That survived two wars!", "Grandma is rolling in her grave.", "Was that the LAMP?!"]),
    "client_idle": (CLIENTS, ["I'm not getting any younger here!", "The tea is getting cold.",
                              "My last movers were faster. And they were drunk.", "Are you building it down there?"]),
    "client_flip": (CLIENTS, ["Did you just FLIP my furniture?!", "I heard a CRUNCH on the phone!", "Is that my wardrobe in the street?!"]),
    "client_tip": (CLIENTS, ["What was that noise?! Is my furniture alright?!", "My neighbour says you're ON YOUR SIDE?!", "I'm calling my lawyer."]),
    "client_result": (CLIENTS, ["Finally.", "Well... it's here.", "I suppose that will do.", "Oh! It's lovely, dears!", "Perfect! Have a biscuit!"]),
    "client_fired": (CLIENTS, ["You're FIRED!", "That's it. I'm calling another company."]),
    "higgins_hello": (["granny"], ["Hello? I'm up on the \"9th\" floor, dears!"]),
    "higgins_fired": (["granny"], ["THAT'S IT. I'm calling Bradley."]),
    "higgins_hit": (["granny"], ["That couch belonged to my late husband!", "My nephew is a lawyer, you know.", "NOT THE VASE!"]),
    "client_house": (CLIENTS, ["You drove into a HOUSE?!", "Was that a building? With my things inside?!"]),

    # ------------------------------------------------------------ the movers (players)
    "shout": (MOVERS, ["PIVOT! PIVOT!", "To me! No, MY me!", "Lift with your legs!", "On three! ...THREE!",
                       "Who's driving this thing?", "Smoke break?", "I'm a professional.", "LEFT! The OTHER left!",
                       "It was like this when I got here.", "Watch the paint!", "Heavy! HEAVY!", "Trust me, I've done this before."]),
    "drive": (MOVERS, ["I have a license! Probably.", "Seatbelts are for quitters.", "Who taught me to drive? Nobody!"]),
    "oops": (MOVERS, ["That was already broken.", "Character! It adds character!", "Nobody saw that.", "Oops.", "The wall started it."]),
    "slip": (MOVERS, ["WHOA! BANANA!", "WHO LEFT A BANANA HERE?!", "MY BACK!"]),
    "bonk": (MOVERS, ["OOF!", "MY SPINE!", "WHO THREW THAT?!", "I SEE STARS.", "OW OW OW!"]),
    "pivot": (MOVERS, ["PIVOT! PIVOT! PIVOOOT!"]),
    "to_me": (MOVERS, ["To me!"]),
    "my_me": (MOVERS, ["No, MY me!"]),
    "snapped": (MOVERS, ["The strap snapped!", "STRAP! STRAP!"]),
    "crashed": (MOVERS, ["My neck!", "Was that a house?!", "I think I bit my tongue.", "Again! Again!"]),
    "grip": (MOVERS, ["MY HANDS!", "It's slipping!", "Nope. Nope.", "I've lost it!", "Why is it so HEAVY?"]),
    "ow": (MOVERS, ["OW!", "IT BIT ME!", "Why is it SPIKY?", "My hands! My beautiful hands!", "Nope. Cactus. Nope."]),
    # staged lines for the trailers and store screenshots (the movers say them out loud)
    "staged": (MOVERS, ["PIVOT!", ["PIVOT!!", "PIVOT! PIVOT!"], "I'm supervising.", "WHO WAS DRIVING?!", "The brakes felt optional.",
                        "NOT THE VASE!", ["...whoops", "Whoops."], "IT'S LOOSE!!", "Have we tried pivoting?", "INSURANCE! INSURANCE!",
                        "That was load-bearing glass.", "Act natural.", ["On three. One...", "On three. One."], "THREE!",
                        ["my back", "My back."], "Insert coin to continue", "Why is it so HEAVY", "NOT GERALD!",
                        "Which one is Gerald?!", "Lift with your legs!", "Left! No, YOUR left!", "CATCH!", "Same time next week?",
                        ["Shhh! QUIETLY!", "Shh! Quietly!"], "WHO HONKED?!", "I've got it, I've got it...", "...he did not have it.",
                        "Incoming!", "Why is it FASTER going down?!", "Same time tomorrow?"]),
    "achoo": ([], ["ACHOO!"]),
    "cat": ([], ["Meow.", "MRAOW.", "*judges you*", "*sits exactly where you need to step*", "*knocks something off a shelf*"]),

    # ------------------------------------------------------------ the neighbours
    "karen": (["karen"], ["Do you have a PERMIT for that couch?", "I'm calling the building manager.", "This is a QUIET building.",
                          "You scuffed the wallpaper. I SAW it.", "In MY day, movers had manners.", "Is that couch even up to code?"]),
    "karen_shouted": (["karen"], ["Did you just RAISE YOUR VOICE at me?", "Unbelievable. UNBELIEVABLE.", "FINE. I'm getting the manager. Don't move."]),
    "karen_horn": (["karen"], ["Was that a HORN? At THIS hour?!"]),
    "ped_bump": (PEDS, ["HEY!", "I'm WALKING here!", "Excuse YOU.", "Watch it, furniture boy!", "My coffee!!", "Rude."]),
    "ped_hit": (PEDS, ["AAAAAA!", "MY HIP!", "I'M SUING!", "Not again...", "Worth it."]),
    "ped_thrown": (PEDS, ["WHO THREW THAT?!", "I'M CALLING THE COPS!", "WAS THAT A LAMP?!", "UNBELIEVABLE.", "THIS CITY, I SWEAR"]),
    "ped_honk": (PEDS, ["SORRY!", "I'M WALKING HERE!", "YEESH!", "OKAY OKAY!", "WHAT'S YOUR HURRY?!"]),
    "ped_house": (PEDS, ["THERE'S A TRUCK IN MY KITCHEN!", "MY HOUSE!", "Is this a prank show?"]),
    "driver_crash": (["ped_m", "ped_f"], ["MY CAR!!", "I JUST GOT IT DETAILED!", "ARE YOU KIDDING ME?!", "INSURANCE! INSURANCE!", "THAT'S A LEASE!"]),
    "chef_hit": (["man"], [["MON DIEU!", "Mon dieu!"], "MY BAGUETTE!", ["Zis is a CATASTROPHE!", "This is a catastrophe!"], "I am calling my mother!"]),
    "tourist_hit": (["oldman"], ["Is this part of the tour?!", "Honey! Get the camera!", "Five stars! Very authentic!", "Nobody told me about the trucks!"]),
    "courier_hit": (["ped_m"], ["Your order is going to be LATE!", "There goes my rating!", "That was somebody's SOUP!", "I'm not paid enough for this!"]),
    "worker_hit": (["man"], ["I'm on my BREAK!", "That's a safety violation!", "Good thing I wore the hat!", "I'm filing a report. Tomorrow."]),
    "skater_hit": (["young"], ["Sick! Again!", "BRO! BRO!", "Did you get that on camera?!", "Ten out of ten. Would get hit again."]),
    "parent_hit": (["woman"], ["Not in front of the BABY!", "I haven't slept in two YEARS!", "MY COFFEE!", "He's FINE! He's laughing!"]),
    "mime": ([], ["*screams silently*", "*mimes calling a lawyer*", "*is trapped in an invisible box*",
                  "*shakes a silent fist*", "*mimes a very rude gesture*", "*silently writes a bad review*"]),
    "potty": (["ped_m"], ["OCCUPIED!", "HEY! I'M IN HERE!", "SERIOUSLY?!", "KNOCK FIRST!"]),
    "shopkeeper": (["man"], ["MY WINDOW!!", "WE'RE CLOSED NOW. FOREVER.", "WHO TAUGHT YOU TO DRIVE?!", "I'M TELLING YELP!", "THAT WAS LOAD-BEARING GLASS!"]),
}

# how a client sounds, by name (anyone else: by the look of their model)
CLIENT_VOICE = {
    "Mrs. Higgins": "granny", "Dave": "young", "Mr. Pebble": "oldman", "The Patels": "man", "Captain Gill": "man",
    "Valentina": "woman", "Lars": "young", "Professor Tock": "oldman", "Madame Beaux": "woman", "Kevin's Cousin": "young",
    "Maestro Fortissimo": "man", "Yard Sale Yolanda": "granny", "Nina": "woman", "Mr. Grimsby": "man", "The Mayor": "man",
    "Sly Sid": "young", "The Strikers": "man", "Mrs. Whiskers": "granny", "Bubbles McGee": "woman",
    "Lady Featherstonehaugh": "woman", "Chef Boulanger": "man", "Gary & Linda": "woman", "Dr. Dusty": "oldman",
    "DJ Funkmeister": "man", "Chad": "young", "Big Earl": "oldman", "Señora Espina": "granny", "Tiffany": "woman",
    "Lord Fancypants III": "oldman", "Brody": "young",
}


def tts_text(s):
    """What the voice says: shouty caps read as words, numbers and abbreviations spelled out."""
    s = s.replace('"', "")
    s = re.sub(r"\bApt\b", "apartment", s)
    s = s.replace("1B", "one B").replace("Mrs.", "Missus").replace("Mr.", "Mister").replace("Dr.", "Doctor")
    s = s.replace("AAAAAA", "Aaaah").replace("PIVOOOT", "Pivoooot")
    s = re.sub(r"\s*\.\.\.\s*", ". ", s).replace("!!", "!").replace("?!", "?")
    s = re.sub(r"([!?])\s*\.", r"\1", s)
    s = re.sub(r"\b([A-Z][A-Z']*)\b", lambda m: m.group(1) if m.group(1) in ("I", "B", "TV") else m.group(1).lower(), s)
    s = re.sub(r"\bi'", "I'", s).strip()
    return s[:1].upper() + s[1:]


def shouty(s):
    caps = sum(1 for w in re.findall(r"[A-Za-z']+", s) if w.isupper() and len(w) > 1)
    return s.rstrip().endswith("!") or caps >= 2


def write_gd():
    lines = {}
    voices = {}
    for g, (vs, ls) in GROUPS.items():
        lines[g] = [l[0] if isinstance(l, list) else l for l in ls]
        voices[g] = vs
    with open(GD, "w") as f:
        f.write("## Generated by tools/make_voice.py: what every voice line says (for subtitles) and who can say it.\n")
        f.write("## Edit the table in the tool, not here.\nextends RefCounted\n\n")
        f.write("const LINES := " + json.dumps(lines, indent="\t", ensure_ascii=False) + "\n\n")
        f.write("const VOICES := " + json.dumps(voices, ensure_ascii=False) + "\n\n")
        f.write("const CLIENT_VOICE := " + json.dumps(CLIENT_VOICE, ensure_ascii=False) + "\n")


def ffmpeg_chain(v, loud):
    st = v["pitch"] + (1.0 if loud else 0.0)
    f = ["silenceremove=start_periods=1:start_threshold=-45dB:stop_periods=-1:stop_threshold=-45dB:stop_duration=0.3", "volume=0.7"]
    # (the old voices' wobble is added in level(): ffmpeg's vibrato next to rubberband can
    # blow up into NaNs, and the whole clip goes silent)
    if abs(st) > 0.01:
        f.append("rubberband=pitch=%.4f" % (2 ** (st / 12.0)))
    if v["fx"] == "radio":
        f.append("highpass=f=320,lowpass=f=3300,acompressor=threshold=-20dB:ratio=4:attack=5:release=60")
    else:
        f.append("highpass=f=70,acompressor=threshold=-18dB:ratio=3:attack=5:release=80")
    return ",".join(f)


def level(src, dst, target_db=-17.0, wobble=False):
    """Even loudness: RMS of the speech to target_db, peaks kept under -1 dBFS, a little tail.
    wobble: an old person's shaky voice (a slow vibrato and a touch of tremolo)."""
    import wave
    import numpy as np
    w = wave.open(src)
    sr, n = w.getframerate(), w.getnframes()
    a = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float32) / 32768.0
    a = np.nan_to_num(a)
    if wobble and len(a) > 0:
        t = np.arange(len(a), dtype=np.float64)
        # a delay that swings +-0.25 ms at 5.5 Hz = a pitch that wavers by about 1 %
        d = 0.0006 * sr + 0.00025 * sr * np.sin(2 * np.pi * 5.5 * t / sr)
        src_t = np.clip(t - d, 0, len(a) - 1)
        a = np.interp(src_t, t, a).astype(np.float32)
        a *= (1.0 + 0.05 * np.sin(2 * np.pi * 5.5 * t / sr + 0.7)).astype(np.float32)
    seg = int(0.02 * sr)
    frames = a[: (len(a) // seg) * seg].reshape(-1, seg) if len(a) >= seg else a.reshape(1, -1)
    rms = np.sqrt(np.mean(frames ** 2, axis=1))
    voiced = rms[rms > 10 ** (-40 / 20)]
    cur = float(np.sqrt(np.mean(voiced ** 2))) if len(voiced) else float(np.sqrt(np.mean(a ** 2)) + 1e-9)
    g = 10 ** (target_db / 20) / max(cur, 1e-6)
    pk = float(np.abs(a).max()) + 1e-9
    g = min(g, 0.89 / pk, 20.0)
    out = np.concatenate([a * g, np.zeros(int(0.12 * sr), np.float32)])
    o = wave.open(dst, "wb")
    o.setnchannels(1)
    o.setsampwidth(2)
    o.setframerate(sr)
    o.writeframes((np.clip(out, -1, 1) * 32767).astype(np.int16).tobytes())
    o.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--piper", required=True)
    ap.add_argument("--model", required=True)
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    write_gd()
    man_path = os.path.join(ROOT, "tools", "voice_manifest.json")
    manifest = json.load(open(man_path)) if os.path.exists(man_path) else {}
    jobs = {}  # voice -> [(out_path, text, loud, key)]
    for g, (vs, ls) in GROUPS.items():
        if a.only and g != a.only:
            continue
        for v in vs:
            for i, l in enumerate(ls):
                sub, say = (l[0], l[1]) if isinstance(l, list) else (l, tts_text(l))
                out = os.path.join(OUT, v, "%s_%d.ogg" % (g, i))
                loud = shouty(sub)
                key = hashlib.sha1(json.dumps([say, VOICES[v], loud, 6 if VOICES[v]["fx"] == "old" else 5]).encode()).hexdigest()
                rel = os.path.relpath(out, OUT)
                if not a.force and manifest.get(rel) == key and os.path.exists(out):
                    continue
                jobs.setdefault(v, []).append((out, say, loud, key, rel))
    total = sum(len(j) for j in jobs.values())
    print("%d lines to synthesize" % total)
    tmp = tempfile.mkdtemp()
    done = 0
    for v, js in jobs.items():
        p = VOICES[v]
        os.makedirs(os.path.join(OUT, v), exist_ok=True)
        for loud in (False, True):
            batch = [j for j in js if j[2] == loud]
            if not batch:
                continue
            inp = "\n".join(json.dumps({"text": j[1], "speaker_id": p["spk"], "output_file": os.path.join(tmp, "%s_%d.wav" % (v, k))})
                            for k, j in enumerate(batch))
            ls = p["length"] * (0.93 if loud else 1.0)
            subprocess.run([a.piper, "-m", a.model, "--json-input", "-q", "--length_scale", str(ls),
                            "--noise_scale", str(p["noise"] + (0.08 if loud else 0.0)), "--noise_w", "0.85",
                            "--sentence_silence", "0.12"], input=inp.encode(), check=True, capture_output=True)
            for k, j in enumerate(batch):
                wav = os.path.join(tmp, "%s_%d.wav" % (v, k))
                fx = wav + ".fx.wav"
                lv = wav + ".lv.wav"
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-af", ffmpeg_chain(p, loud), "-ar", "22050", "-ac", "1",
                                "-c:a", "pcm_s16le", fx], check=True)
                level(fx, lv, -15.0 if p["fx"] == "radio" else -17.0, p["fx"] == "old")
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", lv, "-c:a", "libvorbis", "-q:a", "2", j[0]], check=True)
                manifest[j[4]] = j[3]
                for t in (wav, fx, lv):
                    os.remove(t)
                done += 1
            print("  %s: %d/%d" % (v, done, total), flush=True)
            json.dump(manifest, open(man_path, "w"), indent=0, sort_keys=True)
    json.dump(manifest, open(man_path, "w"), indent=0, sort_keys=True)
    print("done")


if __name__ == "__main__":
    main()
