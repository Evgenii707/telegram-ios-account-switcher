#if targetEnvironment(simulator)
import Postbox

extension OfflinePreview {
    // These are feed-only subscriptions. Keep their ids separate from chat and avatar ids.
    enum Publication: Int64 {
        // IDs 1...3 belonged to the old studio channels and are still cached on existing installs.
        case field = 4, screening, city
        case pixel, indie, desk, render, motion, gameArt, tools, sound

        var identity: (title: String, icon: String) {
            switch self {
            case .pixel: return ("Pixel Daily", "🌇")
            case .indie: return ("Indie Watch", "🎮")
            case .desk: return ("Desk Setup", "⌨️")
            case .render: return ("Render Club", "🪴")
            case .motion: return ("Motion Archive", "🎬")
            case .gameArt: return ("Game Art", "🎨")
            case .tools: return ("Creative Tools", "✏️")
            case .sound: return ("Sound Room", "🎧")
            case .field: return ("Field Notes", "⛰️")
            case .screening: return ("Late Show", "🎞️")
            case .city: return ("Street Level", "🚋")
            }
        }

        func fileId(_ account: AccountRecordId) -> Int64 {
            return account.int64 + 1000 + self.rawValue
        }

        func peerId(_ account: AccountRecordId) -> PeerId {
            return PeerId(namespace: Namespaces.Peer.CloudChannel, id: ._internalFromInt64Value(fileId(account)))
        }
    }

    struct Post {
        let publication: Publication
        let minutesAgo: Int32
        let views: Int
        let image: String?
        let text: String

        init(_ publication: Publication, _ minutesAgo: Int32, _ views: Int, image: String? = nil, _ text: String) {
            self.publication = publication
            self.minutesAgo = minutesAgo
            self.views = views
            self.image = image
            self.text = text
        }
    }

    static let studioPosts: [Post] = [
        Post(.pixel, 4, 824, image: "night-train",
            "Tokyo at dusk, one pixel at a time. Look closely at the train windows and you can just make out the passengers on their way home."),
        Post(.indie, 11, 1420, image: "moss-cafe",
            "The Moss Café demo is out. You play a fox who runs a tea shop inside an old oak. Your first regular brings her own cup."),
        Post(.desk, 19, 2156, image: "lilac-keys",
            "A first look at the lilac prototype. The orange dial scrubs through a timeline. Press it once to switch to brush size."),
        Post(.render, 36, 3704, image: "tiny-studio",
            "This week's miniature studio has a tiny copy of the same landscape on the wall, the monitor and the drawing tablet. The cat got the warmest spot."),
        Post(.motion, 52, 4208,
            "We slowed down six save animations. In our favourite, the corner of the page folds over and turns into a check mark."),
        Post(.gameArt, 87, 2930,
            "The first sketches for Tide Post are up. The fishing village has two street maps, one for low tide and one for the hours when you need a boat."),
        Post(.tools, 128, 5744,
            "Our new brush set is ready for the iPad. Try the dry pencil on its side for soft shadows, then use the tip to bring back the edges."),
        Post(.sound, 174, 6110,
            "Four covers from the Osaka tape fair. The artist cut every skyline from the same sheet of silver paper and kept the offcuts for the spines."),
        Post(.pixel, 223, 4812,
            "Friday's pixel challenge is a vending machine at midnight. You get a 48 × 48 canvas and eight colours, including the glow."),
        Post(.indie, 316, 8740,
            "The new two-player build of Night Ferry is here. One player steers while the other reads the lighthouse signals from a paper chart."),
        Post(.render, 437, 9721,
            "We’ve shared the lighting file for the attic scene. Turn off the desk lamp to see how much of the room is lit by the monitor."),
        Post(.desk, 596, 7301,
            "The little wooden stand from last month now comes in two heights. The lower one leaves enough space to slide a tablet under the display.")
    ]

    static let personalPosts: [Post] = [
        Post(.field, 6, 1253, image: "coast",
            "We took the long way back from the lighthouse. Just past the last stone wall, the path drops towards the water and you can see both coves at once."),
        Post(.screening, 15, 2671, image: "cinema",
            "The late show is back. On Friday we're running a pair of 35 mm prints with a twenty-minute break between them. The café next door is staying open until midnight."),
        Post(.city, 24, 3050, image: "tram",
            "For a view of the yellow trams, take the steps across the valley. We waited here for half an hour before one came round the bend in the last patch of sun."),
        Post(.field, 37, 4940, image: "pool",
            "First swim of the season. At eight the whole pool was in the shade. By half past, the sun had reached the ladder and the first lane was full."),
        Post(.city, 47, 5476,
            "The bookstall under the railway arches has moved two doors down. There's a long table in the back where you can spread out the old maps."),
        Post(.screening, 74, 3590,
            "Tonight's short was filmed entirely from the front seat of a night bus. The director kept the sound of the doors opening at every stop."),
        Post(.field, 93, 6012,
            "The early ferry has an open deck behind the cabin. Sit on the left on the way out for a look at the fishing boats coming home."),
        Post(.city, 148, 9410,
            "A bakery on the old market square still sells warm bread through a little side window. Look for the blue tiles just past the flower stalls."),
        Post(.screening, 226, 6319,
            "We've put a box of old programmes by the ticket desk. Help yourself. Someone has pencilled a one-line review on the back of nearly every one."),
        Post(.field, 310, 9501,
            "The last train home gave us an extra hour at the beach. Next time we're packing a thermos and leaving the heavy tripod at home."),
        Post(.city, 469, 11259,
            "The library roof opens on Sunday mornings again. The tables fill up early, but the long bench facing the river usually has a spare seat."),
        Post(.screening, 689, 8500,
            "A small change to the Sunday matinee. The pianist will play a few themes before the film and show how the same scene changes with the tempo.")
    ]
}
#endif
