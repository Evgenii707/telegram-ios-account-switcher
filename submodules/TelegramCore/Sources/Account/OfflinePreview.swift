import Foundation
import Postbox
import SwiftSignalKit

/// The preview has its own app group and only exists in the dedicated simulator bundle.
public enum OfflinePreview {
    #if targetEnvironment(simulator)
    public static let isEnabled = Bundle.main.bundleIdentifier == "org.telegaconcept.Preview"
    #else
    public static let isEnabled = false
    #endif

    /// Publish both records before SharedAccountContext can decide to start phone authorization.
    public static func prepareAccounts(accountManager: AccountManager<TelegramAccountManagerTypes>) -> Signal<Void, NoError> {
        #if targetEnvironment(simulator)
        if self.isEnabled {
            return accountManager.transaction { transaction in
                for (index, id) in [personal, work].enumerated() {
                    transaction.updateRecord(id, { record in
                        return record ?? AccountRecord(id: id, attributes: [
                            .environment(AccountEnvironmentAttribute(environment: .production)),
                            .sortOrder(AccountSortOrderAttribute(order: Int32(index)))
                        ], temporarySessionId: nil)
                    })
                }
                if transaction.getCurrent() == nil {
                    transaction.setCurrentId(personal)
                }
            }
        }
        #endif
        return .single(())
    }
}

#if targetEnvironment(simulator)
extension OfflinePreview {
    private static let personal = AccountRecordId(rawValue: 910000001)
    private static let work = AccountRecordId(rawValue: 920000002)
    // Bump when replacing the bundled avatars so both the peers and their cached images refresh.
    private static let profilePhotoVersion: Int64 = 2

    // The version and the demo content commit together, including on an existing preview install.
    static func prepareContent(id: AccountRecordId, state: PostboxCoding?, transaction: Transaction, appVersion: String) -> PostboxCoding? {
        guard id == personal || id == work else { return state }
        let newsVersion = id == work ? 2 : 1
        let version = JSON.string("en-1-avatars-\(profilePhotoVersion)-news-\(newsVersion)")
        var refresh = false
        updateAppConfiguration(transaction: transaction) { current in
            var data: [String: JSON] = [:]
            if case let .dictionary(existing)? = current.data {
                data = existing
            }
            data["news_feed"] = .string("enabled")
            refresh = data["preview_content"] != version
            data["preview_content"] = version
            return AppConfiguration(data: .dictionary(data), hash: current.hash)
        }
        if state != nil && !refresh { return state }
        return populate(id: id, state: state, transaction: transaction, appVersion: appVersion)
    }

    // Both feeds reference the profile's actual local channel messages.
    static func newsEntries(transaction: Transaction, query: String? = nil, limit: Int32) -> [EngineFeedEntry] {
        var channels = transaction.getChatListPeers(groupId: .root, filterPredicate: nil, additionalFilter: nil)
        if let state = transaction.getState() as? AuthorizedAccountState {
            let id = AccountRecordId(rawValue: state.peerId.id._internalGetInt64Value())
            for publication in publications(id) {
                if let channel = transaction.getPeer(publication.peerId(id)), !channels.contains(where: { $0.id == channel.id }) {
                    channels.append(channel)
                }
            }
        }
        let cloud = Namespaces.Message.Cloud
        var entries: [EngineFeedEntry] = []
        for case let channel as TelegramChannel in channels {
            guard case .broadcast = channel.info else { continue }
            let messages = transaction.getMessages(peerId: channel.id, namespace: cloud,
                from: .upperBound(peerId: channel.id, namespace: cloud), includeFrom: false,
                to: .lowerBound(peerId: channel.id, namespace: cloud), limit: Int(limit))
            for message in messages {
                if let query, !query.isEmpty, !message.text.localizedCaseInsensitiveContains(query) { continue }
                let position = EngineFeedPosition(date: message.timestamp, peerId: channel.id, id: message.id.id)
                entries.append(EngineFeedEntry(position: position, messageIds: [message.id], groupingKey: nil))
            }
        }
        entries.sort { $0.position > $1.position }
        return Array(entries.prefix(Int(limit)))
    }

    enum Kind {
        case person
        case group
        case channel
    }

    struct Dialog {
        let title: String
        let kind: Kind
        let minutesAgo: Int32
        let unread: Int32
        let avatar: String?
        let lines: [String]

        // An outgoing line starts with ">". The final unread lines are always incoming.
        init(_ title: String, _ kind: Kind, _ minutesAgo: Int32, unread: Int32 = 0, avatar: String? = nil, _ lines: [String]) {
            self.title = title
            self.kind = kind
            self.minutesAgo = minutesAgo
            self.unread = unread
            self.avatar = avatar
            self.lines = lines
        }
    }

    private static func photo(_ fileId: Int64, dimensions: PixelDimensions = PixelDimensions(width: 256, height: 256)) -> [TelegramMediaImageRepresentation] {
        return [TelegramMediaImageRepresentation(dimensions: dimensions,
            resource: LocalFileMediaResource(fileId: fileId), progressiveSizes: [], immediateThumbnailData: nil)]
    }

    private static func profilePhoto(_ id: AccountRecordId) -> (fileId: Int64, name: String, dimensions: PixelDimensions) {
        let fileId = id.int64 + profilePhotoVersion
        if id == work {
            return (fileId, "NimbleFox.png", PixelDimensions(width: 512, height: 512))
        }
        return (fileId, "EvgeniiGorbach.jpg", PixelDimensions(width: 1086, height: 1448))
    }

    /// Load only missing files, including after a cache clear. UIKit stays in the app.
    public static func loadPreviewMedia(for account: Account, render: (String, Int) -> Data?) {
        guard isEnabled, account.id == personal || account.id == work else { return }
        let isWork = account.id == work
        let box = account.postbox.mediaBox
        func store(_ fileId: Int64, load: () -> Data?) {
            let resource = LocalFileMediaResource(fileId: fileId)
            if box.completedResourcePath(resource) == nil, let data = load() {
                box.storeResourceData(resource.id, data: data, synchronous: true)
            }
        }
        let profile = profilePhoto(account.id)
        store(profile.fileId) {
            guard let url = Bundle.main.url(forResource: profile.name, withExtension: nil) else { return nil }
            return try? Data(contentsOf: url)
        }
        for (index, dialog) in (isWork ? workDialogs : personalDialogs).enumerated() {
            if let avatar = dialog.avatar {
                store(account.id.int64 + 100 + Int64(index)) { render(avatar, index) }
            }
        }
        for publication in publications(account.id) {
            store(publication.fileId(account.id)) { render(publication.identity.icon, Int(publication.rawValue)) }
        }
        for (index, post) in (isWork ? studioPosts : personalPosts).enumerated() {
            guard let name = post.image else { continue }
            store(newsPhotoId(account.id, index)) {
                guard let url = Bundle.main.url(forResource: name, withExtension: "jpg") else { return nil }
                return try? Data(contentsOf: url)
            }
        }
    }

    private static func publications(_ id: AccountRecordId) -> Set<Publication> {
        return Set((id == work ? studioPosts : personalPosts).map(\.publication))
    }

    private static func newsPhotoId(_ id: AccountRecordId, _ index: Int) -> Int64 {
        return id.int64 + (id == work ? 3000 : 2000) + Int64(index)
    }

    private static func populateNews(_ id: AccountRecordId, transaction: Transaction, now: Int32) {
        let posts = id == work ? studioPosts : personalPosts
        let peers = publications(id).map { source in
            TelegramChannel(id: source.peerId(id), accessHash: localAccessHash, title: source.identity.title,
                username: nil, photo: photo(source.fileId(id)), creationDate: now - 864000, version: 1,
                participationStatus: .left, info: .broadcast(TelegramChannelBroadcastInfo(flags: [])),
                flags: [], restrictionInfo: nil, adminRights: nil, bannedRights: nil, defaultBannedRights: nil,
                usernames: [], storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil,
                profileBackgroundEmojiId: nil, emojiStatus: nil, approximateBoostLevel: nil,
                subscriptionUntilDate: nil, verificationIconFileId: nil, sendPaidMessageStars: nil, linkedMonoforumId: nil)
        }
        transaction.updatePeersInternal(peers, update: { _, peer in peer })
        var messages: [StoreMessage] = []
        for (index, post) in posts.enumerated() {
            let channel = post.publication.peerId(id)
            let messageId = MessageId(peerId: channel, namespace: Namespaces.Message.Cloud, id: Int32(posts.count - index))
            let file = newsPhotoId(id, index)
            var media: [Media] = []
            if post.image != nil {
                media.append(TelegramMediaImage(imageId: MediaId(namespace: Namespaces.Media.LocalImage, id: file),
                    representations: photo(file, dimensions: PixelDimensions(width: 1536, height: 1024)),
                    immediateThumbnailData: nil, reference: nil, partialReference: nil, flags: []))
            }
            messages.append(StoreMessage(id: messageId, customStableId: nil, globallyUniqueId: nil, groupingKey: nil,
                threadId: nil, timestamp: now - post.minutesAgo * 60, flags: [.Incoming],
                tags: media.isEmpty ? [] : [.photoOrVideo], globalTags: [], localTags: [], forwardInfo: nil,
                authorId: channel, text: post.text, attributes: [ViewCountMessageAttribute(count: post.views)], media: media))
        }
        let _ = transaction.addMessages(messages, location: .UpperHistoryBlock)
        for peer in peers {
            transaction.removeHole(peerId: peer.id, threadId: nil, namespace: Namespaces.Message.Cloud,
                space: .everywhere, range: 1 ... (Int32.max - 1))
        }
    }

    // PeerReference requires an access hash for the chat list's image cache, even for
    // local media. TelegramUser decodes zero as nil on a cold start, so use a nonzero sentinel.
    private static let localAccessHash = TelegramPeerAccessHash.personal(1)

    private static func user(_ id: PeerId, _ name: String, photo: [TelegramMediaImageRepresentation], color: PeerNameColor? = nil) -> TelegramUser {
        let parts = name.split(separator: " ", maxSplits: 1).map(String.init)
        return TelegramUser(id: id, accessHash: localAccessHash, firstName: parts.first, lastName: parts.count > 1 ? parts.last : nil,
            username: nil, phone: nil, photo: photo, botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: nil,
            usernames: [], storiesHidden: nil, nameColor: color.map { .preset($0) }, backgroundEmojiId: nil,
            profileColor: nil, profileBackgroundEmojiId: nil, subscriberCount: nil, verificationIconFileId: nil)
    }

    private static func populate(id: AccountRecordId, state: PostboxCoding?, transaction: Transaction, appVersion: String) -> PostboxCoding? {
        let isWork = id == work
        let me = PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(id.int64))
        let dialogs = isWork ? workDialogs : personalDialogs
        let now = Int32(Date().timeIntervalSince1970)
        let profile = profilePhoto(id)
        var peers: [Peer] = [user(me, isWork ? "Nimble Fox" : "Evgenii Gorbach",
            photo: photo(profile.fileId, dimensions: profile.dimensions), color: isWork ? .orange : .blue)]
        let contacts: [PeerId] = dialogs.enumerated().compactMap { index, dialog in
            guard dialog.kind == .person else { return nil }
            return PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(id.int64 + 100 + Int64(index)))
        }
        var presences: [PeerId: PeerPresence] = [:]
        var messages: [StoreMessage] = []
        var readStates: [PeerId: [MessageId.Namespace: PeerReadState]] = [:]
        let cloud = Namespaces.Message.Cloud
        for (index, dialog) in dialogs.enumerated() {
            let fileId = id.int64 + 100 + Int64(index)
            let number = PeerId.Id._internalFromInt64Value(fileId)
            let avatar = dialog.avatar == nil ? [] : photo(fileId)
            let peerId: PeerId
            switch dialog.kind {
            case .person:
                peerId = PeerId(namespace: Namespaces.Peer.CloudUser, id: number)
                peers.append(user(peerId, dialog.title, photo: avatar))
                presences[peerId] = TelegramUserPresence(status: index % 3 == 0 ? .present(until: Int32.max) : .recently(isHidden: false), lastActivity: now - 60 * dialog.minutesAgo)
            case .group:
                peerId = PeerId(namespace: Namespaces.Peer.CloudGroup, id: number)
                peers.append(TelegramGroup(id: peerId, title: dialog.title, photo: avatar, participantCount: contacts.count + 1, role: .member,
                    membership: .Member, flags: [], defaultBannedRights: nil, migrationReference: nil, creationDate: now - 864000, version: 1))
            case .channel:
                peerId = PeerId(namespace: Namespaces.Peer.CloudChannel, id: number)
                peers.append(TelegramChannel(id: peerId, accessHash: localAccessHash, title: dialog.title, username: nil, photo: avatar,
                    creationDate: now - 864000, version: 1, participationStatus: .member, info: .broadcast(TelegramChannelBroadcastInfo(flags: [])),
                    flags: [], restrictionInfo: nil, adminRights: nil, bannedRights: nil, defaultBannedRights: nil, usernames: [],
                    storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil, profileBackgroundEmojiId: nil,
                    emojiStatus: nil, approximateBoostLevel: nil, subscriptionUntilDate: nil, verificationIconFileId: nil,
                    sendPaidMessageStars: nil, linkedMonoforumId: nil))
            }
            let top = Int32((index + 1) * 1000 + dialog.lines.count)
            for (offset, line) in dialog.lines.enumerated() {
                let outgoing = line.hasPrefix(">")
                let author = dialog.kind == .group && !contacts.isEmpty ? contacts[offset % contacts.count] : peerId
                let distance = Int32(dialog.lines.count - 1 - offset)
                let messageId = MessageId(peerId: peerId, namespace: cloud, id: top - distance)
                let text = outgoing ? String(line.dropFirst()) : line
                if state != nil {
                    // The fixture IDs are stable. Keep timestamps, read state and any deletions on upgrade.
                    transaction.updateMessage(messageId) { message in
                        guard message.text != text else { return .skip }
                        return .update(StoreMessage(updating: message.withUpdatedText(text), attributes: message.attributes, tags: message.tags))
                    }
                    continue
                }
                messages.append(StoreMessage(
                    id: messageId, customStableId: nil,
                    globallyUniqueId: nil, groupingKey: nil, threadId: nil, timestamp: now - dialog.minutesAgo * 60 - distance * 98,
                    flags: outgoing ? [] : [.Incoming], tags: [], globalTags: [], localTags: [], forwardInfo: nil,
                    authorId: outgoing ? me : author, text: text, attributes: [], media: []
                ))
            }
            readStates[peerId] = [cloud: .idBased(maxIncomingReadId: top - dialog.unread, maxOutgoingReadId: top,
                maxKnownId: top, count: dialog.unread, markedUnread: false)]
        }
        transaction.updatePeersInternal(peers, update: { _, peer in peer })
        populateNews(id, transaction: transaction, now: now)
        if let state { return state }
        transaction.updatePeerPresencesInternal(presences: presences, merge: { _, value in value })
        transaction.replaceContactPeerIds(Set(contacts))
        for group in [PeerGroupId.root, Namespaces.PeerGroup.archive] {
            for hole in transaction.allChatListHoles(groupId: group) {
                transaction.replaceChatListHole(groupId: group, index: hole.index, hole: nil)
            }
        }
        let _ = transaction.addMessages(messages, location: .UpperHistoryBlock)
        for peerId in readStates.keys {
            transaction.removeHole(peerId: peerId, threadId: nil, namespace: cloud, space: .everywhere, range: 1 ... (Int32.max - 1))
            transaction.updatePeerChatListInclusion(peerId, inclusion: .ifHasMessagesOrOneOf(groupId: .root, pinningIndex: nil, minTimestamp: nil))
        }
        transaction.resetIncomingReadStates(readStates)
        initializedAppSettingsAfterLogin(transaction: transaction, appVersion: appVersion, syncContacts: false)
        let state = AuthorizedAccountState(isTestingEnvironment: false, masterDatacenterId: 2, peerId: me, state: nil, invalidatedChannels: [])
        transaction.setState(state)
        return state
    }
}
#endif
