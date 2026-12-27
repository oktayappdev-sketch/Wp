import SwiftUI
import UIKit

/// Basılı tutup sürükleme. UIKit'in kendi hareketi kullanılır: basılı tutma
/// tanınana kadar liste kayar, tanındıktan sonra kaymaz.
struct HoldDrag: UIGestureRecognizerRepresentable {
    /// Parmağın ekrandaki yüksekliği.
    let began: (CGFloat) -> Void
    let moved: (CGFloat) -> Void
    /// `true`: bırakıldı, `false`: yarıda kesildi.
    let ended: (Bool) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.35
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let y = recognizer.location(in: nil).y
        switch recognizer.state {
        case .began: began(y)
        case .changed: moved(y)
        case .ended: ended(true)
        case .cancelled, .failed: ended(false)
        default: break
        }
    }
}

/// Ekrandaki satırların yerleri. Değişince ekranı yeniden çizdirmesin diye sınıf.
final class RowFrames {
    var rows: [UUID: CGRect] = [:]
}

/// Sürüklenen görev.
struct Dragged {
    let item: Item
    /// Satırın ortasıyla parmak arasındaki fark.
    let grab: CGFloat
    var y: CGFloat
    /// Bırakılırsa gideceği sıra.
    var target: Int
    var middle: CGFloat { y - grab }
}
