import Foundation
import Observation

@Observable
final class DeepLinkState {
    static let shared = DeepLinkState()
    private init() {}

    var pendingWordID: UUID? = nil
}
