#if targetEnvironment(simulator)
import Foundation
import MtProtoKit
import SwiftSignalKit

/// No sockets, auth keys, retries or updates. Workers get the same inert session as the main DC.
final class PreviewNetworkEngine: NetworkEngine, NetworkEngineSession, NetworkEngineRequestService {
    let kind: NetworkEngineKind = .mtProtoKit
    let datacenterId: Int
    var requestService: NetworkEngineRequestService { return self }

    init(datacenterId: Int) {
        self.datacenterId = datacenterId
    }

    func makeSession(datacenterId: Int, role: NetworkEngineSessionRole, usageCalculationInfo: MTNetworkUsageCalculationInfo?, delegate: NetworkEngineSessionDelegate?) -> NetworkEngineSession {
        return PreviewNetworkEngine(datacenterId: datacenterId)
    }

    func setPaused(_ paused: Bool) {}
    func setOnline(_ online: Bool) {}
    func awaitLaunchLead() {}
    func addUpdateSink(_ sink: NetworkEngineUpdateSink) {}
    func stop() {}

    func movePendingRequests(to service: NetworkEngineRequestService, deadline: Double, completion: @escaping () -> Void) {
        completion()
    }

    func add(_ request: NetworkEngineRequest) -> Disposable {
        return EmptyDisposable
    }
}
#endif
