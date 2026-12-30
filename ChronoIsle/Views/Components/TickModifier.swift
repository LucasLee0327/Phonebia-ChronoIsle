import Combine
import SwiftUI

/// 固定間隔回報現在時間，給倒數畫面用。
///
/// 計時器必須存在 `@State`：若寫成 View 的 `let`，上層每重畫一次就會換一個新計時器並重新起算；
/// 上層剛好也是每秒重畫時，這裡的計時器永遠等不到第一次觸發，倒數就停住了。
private struct TickModifier: ViewModifier {
    @State private var timer: Publishers.Autoconnect<Timer.TimerPublisher>
    private let action: (Date) -> Void

    init(interval: TimeInterval, action: @escaping (Date) -> Void) {
        _timer = State(initialValue: Timer.publish(every: interval, on: .main, in: .common).autoconnect())
        self.action = action
    }

    func body(content: Content) -> some View {
        content.onReceive(timer, perform: action)
    }
}

extension View {
    func onTick(every interval: TimeInterval = 1.0, perform action: @escaping (Date) -> Void) -> some View {
        modifier(TickModifier(interval: interval, action: action))
    }
}
