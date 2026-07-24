import SwiftUI

extension Animation {
    static let quokkaSpring = Animation.spring(response: 0.35, dampingFraction: 0.75)
    static let quokkaQuick  = Animation.easeOut(duration: 0.2)
    static let quokkaGentle = Animation.easeInOut(duration: 0.4)
}
