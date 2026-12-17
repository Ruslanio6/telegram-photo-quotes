from pathlib import Path

def stage(work):
    ui=work/'submodules/TelegramUI'
    base=ui/'Sources'
    p=ui/'Components/Chat/ChatMessageBubbleItemNode/Sources/ChatMessageBubbleItemNode.swift'
    s=p.read_text()
    a=s.index('        var offset: CGFloat = 0.0',s.index('@objc private func swipeToReplyGesture'))
    b=s.index('    private var absoluteRect:',a)
    sw=s[a:b].replace('recognizer.state','state').replace('recognizer.translation(in: self.view)','displacement').replace('recognizer.allowBothDirections','bothDirections')
    s=s[:a]+'''        self.motionSwipe(recognizer.state, displacement: recognizer.translation(in: self.view), bothDirections: recognizer.allowBothDirections)
    }

    public var motionReply: UIView? { self.replyInfoNode?.view }

    public func motionSwipe(_ state: UIGestureRecognizer.State, displacement: CGPoint, bothDirections: Bool = false) {
        if state == .began && ProcessInfo.processInfo.arguments.contains("-FilmPhotoQuote") {
            self.currentSwipeAction = .reply
        }
'''+sw+s[b:]
    p.write_text(s)
    p=base/'ChatControllerNode.swift'
    s=p.read_text()
    a=s.index('                        return message\n', s.index('let replyAccountPeerSignal ='))
    s=s[:a]+"""                        if PhotoReel.active, message.id.peerId == QuickAttachDemo.chatPeerId {
                            return message.withUpdatedTimestamp(PhotoReel.stamp)
                        }
"""+s[a:]
    a=s.index('            source = .custom(messages: messages, messageId: nil',s.index('let messages = view.entries.reversed()'))
    s=s[:a]+'''            let timeline = PhotoReel.active && peerId == QuickAttachDemo.chatPeerId ? PhotoReel.timeline(messages) : messages
'''+s[a:].replace('source = .custom(messages: messages, messageId: nil','source = .custom(messages: timeline, messageId: nil',1)
    i=s.index('                    self.sendMessages(messages, silentPosting, scheduleTime, repeatPeriod, messages.count > 1, postpone)',s.index('func sendCurrentMessage('))
    s=s[:i]+'''                    if PhotoReel.active, self.chatLocation.peerId == QuickAttachDemo.chatPeerId {
                        if let message = messages.first { PhotoReel.send(message) }
                        return
                    }
'''+s[i:]
    p.write_text(s)
    p=base/'ChatController.swift'
    s=p.read_text().replace('        super.viewDidAppear(animated)','''        super.viewDidAppear(animated)
        if PhotoReel.active, self.chatLocation.peerId == QuickAttachDemo.chatPeerId, case .standard(.default) = self.presentationInterfaceState.mode {
            PhotoReel.run(self)
        }''')
    p.write_text(s)
    p=base/'Chat/ChatMessageActionOptions.swift'
    s=p.read_text()
    i=s.index('        var canReplyInAnotherChat = true',s.index('text: "Select Photo Area"'))
    s=s[:i]+'''        if PhotoReel.active, case let .action(action) = items.last, action.text == "Select Photo Area" {
            PhotoReel.select = action
        }
'''+s[i:]
    s=s.replace('    selfController.presentInGlobalOverlay(contextController)\n\n    if initialId == .forward {','''    selfController.presentInGlobalOverlay(contextController)
    if PhotoReel.active { PhotoReel.menu = contextController }

    if initialId == .forward {''')
    p.write_text(s)
    p=base/'PhotoQuoteSelection.swift'
    s=p.read_text().replace('        host.photoQuoteSelection = self','''        host.photoQuoteSelection = self
        if PhotoReel.active { PhotoReel.selection = self }''')
    a=s.index('        start = nil\n        let rect = fill.frame')
    s=s[:a]+'''        self.endGesture()
    }

    func filmDrag() {
        let r = target.rect(for: CGRect(x: 0.55, y: 0.008, width: 0.445, height: 0.36))
        let a = CGPoint(x: r.minX, y: r.maxY)
        let b = CGPoint(x: r.maxX, y: r.minY)
        self.start = a
        let dot = PhotoReel.touch(target.view, a)
        PhotoReel.move(duration: 0.84, update: { f in
            let p = CGPoint(x: a.x + f * (b.x-a.x), y: a.y + f * (b.y-a.y) - 5*sin(.pi*f))
            self.update(to: p)
            dot.center = self.target.view.convert(p, to: dot.superview)
        }, completion: {
            PhotoReel.after(0.18) {
                PhotoReel.lift(dot)
                self.endGesture()
            }
        })
    }

    private func endGesture() {
'''+s[a:]
    s += Path(__file__).with_name('PhotoReel.swift').read_text()
    p.write_text(s)
