
import SwiftSignalKit
import ContextUI
import ChatInterfaceState
import ChatControllerInteraction
import ChatPresentationInterfaceState

enum PhotoReel {
    static let active = QuickAttachDemo.isEnabled && ProcessInfo.processInfo.arguments.contains("-FilmPhotoQuote")
    static var started = false
    static let step = ValuePromise<Int32>(108)
    static var sent: [Int32: (String, [MessageAttribute])] = [:]
    static var select: ContextMenuActionItem?
    static weak var menu: ContextController?
    static weak var selection: PhotoQuoteSelection?
    static let stamp = Int32(Date().timeIntervalSince1970)

    static func timeline(_ messages: Signal<([Message], Int32, Bool), NoError>) -> Signal<([Message], Int32, Bool), NoError> {
        return combineLatest(queue: .mainQueue(), messages, step.get())
        |> map { pair, n -> ([Message], Int32, Bool) in
            var result: [Message] = []
            for message in pair.0 where message.id.namespace == Namespaces.Message.Cloud && message.id.id >= 109 && message.id.id <= n {
                var item = message.withUpdatedTimestamp(stamp)
                if let (text, attrs) = sent[message.id.id] {
                    item = item.withUpdatedText(text).withUpdatedAttributes(attrs)
                }
                result.append(item)
            }
            return (result, Int32(result.count), false)
        }
    }

    static func send(_ message: EnqueueMessage) {
        guard case let .message(text, _, _, _, _, reply, _, _, correlation, _) = message else { return }
        let id: Int32 = sent[109] == nil ? 109 : (sent[112] == nil ? 112 : 116)
        var attrs: [MessageAttribute] = [OutgoingMessageInfoAttribute(uniqueId: Int64(id), flags: [], acknowledged: true, correlationId: correlation, bubbleUpEmojiOrStickersets: [], partialReference: nil)]
        if let reply {
            attrs.append(ReplyMessageAttribute(messageId: reply.messageId, threadMessageId: nil, quote: reply.quote, isQuote: true, innerSubject: nil))
        }
        sent[id] = (text, attrs)
        step.set(id)
    }

    static func after(_ delay: Double, _ action: @escaping () -> Void) {
        if delay < 0.25 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: action)
        } else {
            let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
            timer.schedule(deadline: .now() + delay, leeway: .milliseconds(2))
            timer.setEventHandler {
                timer.cancel()
                action()
            }
            timer.resume()
        }
    }

    static func move(duration: Double, update: @escaping (CGFloat) -> Void, completion: @escaping () -> Void) {
        let start = CACurrentMediaTime()
        func tick() {
            let f = min(1.0, (CACurrentMediaTime()-start)/duration)
            update(CGFloat(f*f*(3-2*f)))
            if f < 1 { after(1.0 / 120.0, tick) } else { completion() }
        }
        tick()
    }

    static func touch(_ view: UIView, _ p: CGPoint) -> UIView {
        let host = view.window ?? view
        let dot = UIView(frame: CGRect(x: 0,y: 0,width: 32,height: 32))
        dot.isUserInteractionEnabled = false
        dot.layer.cornerRadius = 16
        dot.backgroundColor = UIColor.white.withAlphaComponent(0.48)
        dot.layer.borderWidth = 1.2
        dot.layer.borderColor = UIColor.white.withAlphaComponent(0.93).cgColor
        dot.layer.shadowColor = UIColor.black.cgColor
        dot.layer.shadowOpacity = 0.38
        dot.layer.shadowRadius = 4
        dot.layer.shadowOffset = CGSize(width: 0,height: 1)
        dot.center = view.convert(p, to: host)
        host.addSubview(dot)
        dot.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
        dot.alpha = 0
        UIView.animate(withDuration: 0.1) { dot.alpha = 1; dot.transform = .identity }
        return dot
    }
    static func lift(_ dot: UIView) {
        UIView.animate(withDuration: 0.22, animations: {
            dot.alpha = 0
            dot.transform = CGAffineTransform(scaleX: 1.28, y: 1.28)
        }, completion: { _ in dot.removeFromSuperview() })
    }
    static func tap(_ view: UIView, _ p: CGPoint, _ action: @escaping () -> Void) {
        let dot = touch(view,p)
        after(0.145) {
            lift(dot)
            action()
        }
    }
    static func find(_ view: UIView) -> UIView? {
        if view.accessibilityLabel == "Select Photo Area" { return view }
        for child in view.subviews {
            if let match = find(child) { return match }
        }
        return nil
    }
    static func type(_ chat: ChatControllerImpl, text: String, duration: Double) {
        var value = ""
        let weights = text.enumerated().map { i,c in
            return c == " " ? 1.5 : (c.isASCII ? [0.8,1.1,0.95,0.72,1.12][i % 5] : 2.2)
        }
        let total = weights.reduce(0,+)
        var t = 0.0
        for (index, c) in text.enumerated() {
            t += duration * weights[index] / total
            value.append(c)
            let next = value
            after(t) { chat.chatDisplayNode.textInputPanelNode?.text = next }
        }
        after(duration + 0.38) {
            let host = chat.chatDisplayNode
            guard let button = host.textInputPanelNode?.sendActionButtons.view else { return }
            tap(button, CGPoint(x:button.bounds.midX,y:button.bounds.midY)) {
                host.sendCurrentMessage()
            }
        }
    }
    static func run(_ chat: ChatControllerImpl) {
        guard !started else { return }
        started = true
        let host = chat.chatDisplayNode
        let photo = MessageId(peerId: QuickAttachDemo.chatPeerId, namespace: Namespaces.Message.Cloud, id: 115)
        let reply = MessageId(peerId: QuickAttachDemo.chatPeerId, namespace: Namespaces.Message.Cloud, id: 116)
        after(1.8) {
            guard let panel = host.textInputPanelNode?.view else { return }
            tap(panel, CGPoint(x: panel.bounds.midX-28,y:panel.bounds.midY)) { host.ensureInputViewFocused() }
        }
        after(2.55) { type(chat, text: "how was girls’ night? 👀", duration: 1.43) }
        after(5.48) { step.set(110) }
        after(6.46) { step.set(111) }
        after(7.25) { type(chat, text: "please tell me you took pics", duration: 1.55) }
        after(9.82) { host.dismissInput() }
        after(10.43) { step.set(113) }
        after(11.1) { step.set(114) }
        after(11.98) { step.set(115) }
        after(13.5) {
            guard let target = chat.photoQuoteTarget(id: photo) else { return }
            let bubble = target.bubble
            let origin = CGPoint(x: target.view.bounds.width*0.78,y:target.view.bounds.height*0.53)
            let dot = touch(target.view, origin)
            let start = dot.center
            bubble.motionSwipe(.began, displacement: .zero)
            after(0.10) {
                move(duration: 0.42, update: { f in
                    dot.center = CGPoint(x:start.x-115*f, y:start.y-3*f)
                    bubble.motionSwipe(.changed, displacement: CGPoint(x: -115*f, y: 0))
                }, completion: {
                    after(0.09) {
                        lift(dot)
                        bubble.motionSwipe(.ended, displacement: CGPoint(x:-115,y:0))
                    }
                })
            }
        }
        after(15.18) {
            guard let panel = host.textInputPanelNode?.accessoryPanelView else { return }
            tap(panel, CGPoint(x:panel.bounds.width * 0.38, y:panel.bounds.midY)) {
                presentChatReplyOptions(selfController: chat, sourceView: panel)
            }
        }
        after(16.55) {
            guard let menu, let select else { return }
            let view = menu.view!
            let row = find(view)
            let point = row.map { $0.convert(CGPoint(x: $0.bounds.midX,y:$0.bounds.midY),to:view) } ?? CGPoint(x:view.bounds.width*0.72,y:view.bounds.height*0.765)
            tap(view,point) {
                select.action?(ContextMenuActionItem.Action(controller: menu, dismissWithResult: { _ in }, updateAction: { _, _ in }))
            }
        }
        after(18.08) { selection?.filmDrag() }
        after(20.05) { type(chat, text: "wait WHAT is that behind you guys 😭", duration: 2.18) }
        after(23.46) { host.dismissInput() }
        after(24.51) {
            var anchor: UIView?
            host.historyNode.forEachItemNode { node in
                if let bubble = node as? ChatMessageBubbleItemNode, bubble.item?.message.id == reply {
                    anchor = bubble.motionReply
                }
            }
            guard let anchor else { return }
            tap(anchor,CGPoint(x:anchor.bounds.width*0.30,y:anchor.bounds.midY)) {
                chat.controllerInteraction?.navigateToMessage(reply, photo, NavigateToMessageParams(timestamp: nil,quote: nil))
            }
        }
        after(26.96) { step.set(117) }
        after(27.96) { step.set(118) }
    }
}
