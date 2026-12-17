import TelegramPresentationData
import UIKit
import AsyncDisplayKit
import Display
import Postbox
import TelegramCore
import ChatMessageBubbleItemNode
import AccountContext

private final class PhotoQuoteHighlight: UIView {
    init(color: UIColor) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        // Keep Telegram's quote hues with a stronger tint over detailed photos.
        backgroundColor = color.withAlphaComponent(0.36)
        layer.cornerCurve = .continuous
    }

    required init?(coder: NSCoder) { fatalError() }

    func update(_ rect: CGRect) {
        frame = rect
        layer.cornerRadius = min(10, min(rect.width, rect.height) * 0.25)
    }
}

// The media node supplies the full rendered image rect, including any clipped edges.
struct PhotoQuoteTarget {
    let bubble: ChatMessageBubbleItemNode
    let view: UIView
    let imageRect: CGRect
    let selectionColor: UIColor

    var visibleRect: CGRect { imageRect.intersection(view.bounds) }

    func rect(for region: CGRect) -> CGRect {
        let rect = region.applying(CGAffineTransform(scaleX: imageRect.width, y: imageRect.height))
        return rect.offsetBy(dx: imageRect.minX, dy: imageRect.minY).intersection(visibleRect)
    }

    func highlight(region: CGRect) {
        let frame = rect(for: region)
        guard !frame.isEmpty else { return }
        let fill = PhotoQuoteHighlight(color: bubble.quoteHighlightColor)
        fill.update(frame)
        bubble.animatePhotoQuoteHighlight(fill, in: view, rect: frame)
    }
}

final class PhotoQuoteSelection: UIView {
    private let target: PhotoQuoteTarget
    private let fill: PhotoQuoteHighlight
    private var start: CGPoint?
    private let finish: (CGRect) -> Void

    init(host: ChatControllerNode, target: PhotoQuoteTarget, finish: @escaping (CGRect) -> Void) {
        self.target = target
        self.fill = PhotoQuoteHighlight(color: target.selectionColor)
        self.finish = finish
        super.init(frame: host.view.bounds)
        target.view.addSubview(self.fill)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        // Claim the drag before the preview's scroll gesture can cancel it.
        let press = UILongPressGestureRecognizer(target: nil, action: nil)
        press.minimumPressDuration = 0
        press.cancelsTouchesInView = false
        addGestureRecognizer(press)
        host.view.addSubview(self)
        host.photoQuoteSelection = self
    }

    required init?(coder: NSCoder) { fatalError() }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        return target.visibleRect.contains(convert(point, to: target.view))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        start = touches.first?.location(in: target.view)
        fill.update(.zero)
    }

    private func update(to point: CGPoint) {
        guard let start else { return }
        let rect = CGRect(x: min(start.x, point.x), y: min(start.y, point.y),
                          width: abs(point.x - start.x), height: abs(point.y - start.y))
        fill.update(rect.intersection(target.visibleRect))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = touches.first { update(to: touch.location(in: target.view)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, start != nil else { return }
        update(to: touch.location(in: target.view))
        start = nil
        let rect = fill.frame
        guard rect.width >= 8, rect.height >= 8 else {
            fill.update(.zero)
            return
        }
        isUserInteractionEnabled = false
        let image = target.imageRect
        finish(CGRect(x: (rect.minX - image.minX) / image.width, y: (rect.minY - image.minY) / image.height,
                      width: rect.width / image.width, height: rect.height / image.height))
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        start = nil
        fill.update(.zero)
    }

    func cancel() {
        fill.removeFromSuperview()
        removeFromSuperview()
    }
}

extension ChatControllerImpl {
    func photoQuoteTarget(id: EngineMessage.Id) -> PhotoQuoteTarget? {
        var result: PhotoQuoteTarget?
        chatDisplayNode.historyNode.forEachItemNode { node in
            guard let bubble = node as? ChatMessageBubbleItemNode,
                  let item = bubble.item, item.message.id == id,
                  let photo = item.message.media.first as? TelegramMediaImage,
                  let (media, rect, _) = bubble.transitionNode(id: id, media: photo, adjustRect: false),
                  !rect.isEmpty else { return }
            let theme = item.presentationData.theme.theme.chat.message
            let incoming = item.message.effectivelyIncoming(item.context.account.peerId)
            result = PhotoQuoteTarget(bubble: bubble, view: media.view, imageRect: rect,
                selectionColor: incoming ? theme.incoming.textSelectionColor : theme.outgoing.textSelectionColor)
        }
        return result
    }

    func revealPhotoQuote(from replyId: EngineMessage.Id, original id: EngineMessage.Id) -> Bool {
        guard isNodeLoaded, id.peerId == chatLocation.peerId,
              let reply = chatDisplayNode.historyNode.messageInCurrentHistoryView(replyId)?._asMessage(),
              let attribute = reply.attributes.compactMap({ $0 as? ReplyMessageAttribute }).first(where: { $0.messageId == id }),
              let region = attribute.quote?.photoRegion else { return false }
        let history = chatDisplayNode.historyNode
        if let target = photoQuoteTarget(id: id), history.isMessageVisibleOnScreen(id),
           history.view.bounds.inset(by: history.insets).contains(target.view.convert(target.rect(for: region), to: history.view)) {
            target.highlight(region: region)
        } else {
            history.scrollToPhotoQuote(id) { [weak self] in
                self?.photoQuoteTarget(id: id)?.highlight(region: region)
            }
        }
        return true
    }
}
