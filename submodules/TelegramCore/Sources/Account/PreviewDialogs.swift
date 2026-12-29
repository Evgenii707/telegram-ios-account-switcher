#if targetEnvironment(simulator)
extension OfflinePreview {
    static let personalDialogs = [
        Dialog("Emma Hayes", .person, 1, unread: 2, avatar: "🌻", [
            "Hey, fancy getting out of town on Saturday?",
            ">I'm in. Just say we're not leaving at six again 😅",
            "Haha promise",
            "There's a 10:12 train. Takes just over an hour",
            ">How do we get back?",
            "Train at 6:40 or 8:15. We could stay for dinner",
            ">Perfect. I'll bring my camera",
            "Bring the little one with the flash too!",
            ">Found it in my backpack yesterday. Still half a roll left",
            "Oh good! Let's shoot the whole trip on that one",
            "Got the tickets! Meet me under the clock at 9:50 🤍"
        ]),
        Dialog("Luke Bennett", .person, 4, avatar: "🎧", [
            "Had a chance to listen to our set from last night?",
            ">Played it all the way home. What's the track at 24 minutes?",
            "It's on a record Sam brought back from Tbilisi",
            "Hang on, I'll ask him",
            ">That'd be a great opener for the next mix",
            "Found it! Morning Light, side B",
            ">Nice, just added it to the playlist 🔥"
        ]),
        Dialog("Mom", .person, 8, unread: 1, [
            "Are you coming over on Sunday?",
            ">Yep, around two. Need anything from the store?",
            "We're all set. Dad just got back from the store",
            ">What if I bring that cherry pie you like?",
            "Come a little early and we'll bake one together ❤️"
        ]),
        Dialog("Weekend Hikers 🏔", .group, 15, unread: 3, avatar: "🏕️", [
            "Anyone remember how to get to the trail from the station?",
            ">Left just past the bridge. Follow the sign for the lake",
            "I've saved the map so we can use it offline",
            ">I'll bring a thermos of coffee and some cups",
            "Sandwiches are on me",
            "Looks like the sun will be out by lunch!",
            "Meet you all by the first carriage 🚃"
        ]),
        Dialog("Daniel Cole", .person, 36, [
            "Could I borrow your projector tonight?",
            ">Sure! Is the courtyard movie night happening?",
            "Yes! The neighbors found a white sheet and I've got speakers",
            ">Grab the extension cord too. It's in the case",
            "Thanks! Movie starts at eight. Bring friends!"
        ]),
        Dialog("City on Foot", .channel, 52, unread: 4, avatar: "🚋", [
            "The book kiosk by the pond is back. Bring a book on Sunday and swap it for a new read.",
            "Got an hour? Walk from the old city gates to the river through quiet courtyards and down the stone steps.",
            "A street photography show just opened at the old print shop. Enter through the courtyard. Open until 9 pm.",
            "Five rooftops with a view, all free to visit and a short walk from the subway.",
            "We're exploring the south bank this weekend. Meet at the fountain at noon for a 90-minute walk."
        ]),
        Dialog("Alice Morgan", .person, 88, avatar: "🐈", [
            "I found something for you 📚",
            ">Wait, that photo book?",
            "Yes! It was behind the counter at the used bookstore",
            ">You're a lifesaver. Coffee's on me tonight",
            "Our table by the window at seven?"
        ]),
        Dialog("Sam Parker", .person, 143, unread: 1, [
            "There's a court free for an hour on Thursday",
            ">I can't get there before eight after work",
            "They have 8:30. Should I book it?",
            ">Yes! Can you bring your spare racket?",
            "Booked! Court three 🎾"
        ]),
        Dialog("The Darkroom", .group, 226, avatar: "📸", [
            "Scanner's fixed! Bring your film in",
            "I've got two rolls of color and one black and white",
            ">I'll bring the roll from the beach too",
            "Perfect, we're developing film on Thursday",
            ">I'll be there when you open!"
        ]),
        Dialog("Lily Kim", .person, 371, [
            "Do you still have that pasta recipe?",
            ">It's easy. Fry the garlic in olive oil, then take it out",
            ">Add the tomatoes, a splash of pasta water and the basil right at the end",
            "What about the cheese?",
            ">As much as you like once it's on the plate 🧀"
        ]),
        Dialog("Corner Cinema", .channel, 1510, unread: 3, avatar: "🍿", [
            "Screen Two has new seats! We've moved the front row a little farther from the screen.",
            "Wednesday shorts are back. This week we're showing six short films about travel.",
            "Reserve a spot for a Q&A with the cinematographer after tonight's screening.",
            "This week's schedule is out. Join us on Friday for a midnight double feature with a coffee break ☕️"
        ]),
        Dialog("Ethan Miller", .person, 2940, [
            "Thanks for helping me move!",
            ">How was the first night in the new place?",
            "Quiet, apart from the cat inspecting every box at 3 am",
            ">Sounds like he's settled in 😄",
            "Now we just need a date for the housewarming!"
        ])
    ]

    static let workDialogs = [
        Dialog("Nina Reed", .person, 2, unread: 1, avatar: "🦊", [
            "Morning! Did you get a chance to try the new profile menu?",
            ">Just did. The switch feels a lot faster now.",
            "How about the long names? I only tested my own.",
            ">They fit on the small phone too. I moved the badge a few points.",
            "Nice. Could we see the two accounts side by side?",
            ">I have a recording of both switches. Want it in the deck?",
            "Yes please, right after the first prototype.",
            ">Done. I left a second at the end so you can see it settle.",
            "Perfect. Let's use this version for the review 🙌"
        ]),
        Dialog("Alex Chen", .person, 6, [
            "Are you free for a quick call?",
            ">Give me ten minutes, just finishing the export.",
            "Sure. I want to check one thing on the small screen.",
            ">The navigation title?",
            "Exactly. The last letter gets clipped in German.",
            ">Got it. I'll bring the smaller phone."
        ]),
        Dialog("Studio North", .group, 13, unread: 2, avatar: "🪐", [
            "I booked the big room for the review.",
            "Can we move it half an hour later? The research session runs until two.",
            ">Works for me. I'll update the invite.",
            "Thanks! I'll take notes today.",
            ">Let's start with the live demo, then look at the numbers.",
            "The speaker is ready and the projector works.",
            "See you all at 2:30 in the library 👋"
        ]),
        Dialog("Sofia Costa", .person, 41, [
            "The type samples arrived!",
            ">How does the condensed cut look in print?",
            "Better than expected. The numerals still need a little room.",
            ">Could you leave a copy on my desk?",
            "Already there. Look under the blue notebook."
        ]),
        Dialog("Product Notes", .channel, 67, unread: 2, avatar: "📒", [
            "The latest research notes are in the shared folder, sorted by interview date.",
            "We've added a small device to the lab. Please return it to the charging shelf after testing.",
            "Friday demo slots are open. Bring something you can show in under five minutes.",
            "This week's build includes the revised account menu and an updated search field.",
            "Design review moved to 2:30. We'll start with the mobile walkthrough."
        ]),
        Dialog("Tom Baker", .person, 161, [
            "Which photos made the final cut?",
            ">The two street shots and the portrait by the window.",
            "I'll export the originals. Do you need crops as well?",
            ">Just the square versions for the team page.",
            "All three are in the folder now ✨"
        ]),
        Dialog("Mobile Design", .group, 305, avatar: "🧑‍🎨", [
            "Small detail: the icon looks heavier on a dark background.",
            ">Good catch. I'll try a thinner stroke.",
            "Could you also check it at large text sizes?",
            ">Tested at 135% and 160%. No overlaps.",
            "Looks good to me!",
            ">Updated the component in the library."
        ]),
        Dialog("Maya Brooks", .person, 1580, [
            "Do we have a plan for the workshop yet?",
            ">First hour for sketches, then we'll pair up and make two prototypes.",
            "I'll bring sticky notes and markers.",
            ">Thanks! I booked the space by the terrace.",
            "Great, that room gets the best light."
        ])
    ]
}
#endif
