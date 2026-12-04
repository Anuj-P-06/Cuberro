//
//  LoopingHeroVideo.swift
//  cuberro
//

import AVFoundation
import AVKit
import SwiftUI
import UIKit

/// Muted, looping hero video — same behaviour as the website `HeroSection`.
struct LoopingHeroVideo: View {
    let url: URL

    @Environment(\.scenePhase) private var scenePhase
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var isReady = false

    var body: some View {
        ZStack {
            Color(red: 26 / 255, green: 26 / 255, blue: 26 / 255)

            if let player {
                PlayerLayerView(player: player)
                    .opacity(isReady ? 1 : 0)
                    .animation(.easeInOut(duration: 0.45), value: isReady)
            }
        }
        .onAppear { configure(with: url) }
        .onChange(of: url) { _, newValue in
            configure(with: newValue)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                player?.play()
            } else {
                player?.pause()
            }
        }
        .onDisappear {
            player?.pause()
        }
    }

    private func configure(with url: URL) {
        isReady = false
        player?.pause()
        looper = nil

        let template = AVPlayerItem(url: url)
        let queue = AVQueuePlayer()
        queue.isMuted = true
        looper = AVPlayerLooper(player: queue, templateItem: template)
        player = queue
        queue.play()

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 400_000_000)
            isReady = true
        }
    }
}

private struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {
        uiView.playerLayer.player = player
    }
}

private final class PlayerUIView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}
