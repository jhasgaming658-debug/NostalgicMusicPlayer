//
//  PlaybackVC.swift
//  Nostalgic Music Player
//
//  Created by Yusif Aliyev on 27.05.22.
//

import UIKit
import MediaPlayer
import AVFoundation
import Haptico

class PlaybackVC: PrototypeVC {
    
    @IBOutlet weak var albumCoverView: UIImageView!
    @IBOutlet weak var playButtonImageView: UIImageView!
    @IBOutlet weak var songProgressSlider: UISlider!
    @IBOutlet weak var artistLabel: UILabel!
    @IBOutlet weak var songTitleLabel: UILabel!
    @IBOutlet weak var albumTitleLabel: UILabel!
    @IBOutlet weak var songProgressLabel: UILabel!
    @IBOutlet weak var durationLabel: UILabel!
    @IBOutlet weak var lyricsView: UIVisualEffectView!
    @IBOutlet weak var lyricsTextView: UITextView!
    
    var tabVC: CustomTabBarVC!
    var duration: Double!
    var timer: Timer!

    override func viewDidLoad() {
        super.viewDidLoad()
        
        songProgressSlider.minimumValue = 0
        songProgressSlider.minimumTrackTintColor = .white
        
        lyricsTextView.textContainerInset = UIEdgeInsets(top: 25, left: 0, bottom: 25, right: 0)
        
        let originalImage = UIImage(named: "slider-thumb-image")
        let size = CGSize(width: 24, height: 24)

        let renderer = UIGraphicsImageRenderer(size: size)
        let resizedImage = renderer.image { (context) in
            originalImage?.draw(in: CGRect(origin: .zero, size: size))
        }

        songProgressSlider.setThumbImage(resizedImage, for: .normal)
        
        NotificationCenter.default.addObserver(self, selector: #selector(updateUI), name: Player.didChange, object: nil)
        updateUI()
    }
    
    @IBAction func toggleLyrics(_ sender: Any) {
        generateHapticFeedback()
        lyricsView.isHidden.toggle()
    }
    
    @IBAction func toggleInfo(_ sender: Any) {
        generateHapticFeedback()
        
        if let customAlert = UIStoryboard(name: "Main", bundle: .main).instantiateViewController(withIdentifier: "CustomAlert") as? CustomAlert {
            customAlert.songItem = Player.shared.item!.convertToSongItem()
            self.present(customAlert, animated: false)
        }
    }
    
    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if motion == .motionShake {
                Haptico.shared().generate(.success)
                Player.shared.shuffle()
            }
        }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        startTimer()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        timer?.invalidate()
    }
    
    func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.songProgressSlider.value = Float(Player.shared.currentTime)
            self.updateProgress()
        }
    }
    
    func updateProgress() {
        self.songProgressLabel.text = getDuration(value: Player.shared.currentTime)
        self.durationLabel.text = getDuration(value: self.duration - Player.shared.currentTime)
    }
    
    @objc func updateUI() {
        guard let item = Player.shared.item else { return }
        checkPlayButton()
        lyricsTextView.text = item.lyrics ?? ""
        songTitleLabel.text = item.title ?? ""
        albumTitleLabel.text = item.albumTitle ?? ""
        artistLabel.text = item.artist ?? ""
        durationLabel.text = item.convertToSongItem().getDuration()
        albumCoverView.image = item.artwork?.image(at: CGSize(width: 500, height: 500))
        songProgressSlider.value = Float(Player.shared.currentTime)
        songProgressLabel.text = getDuration(value: Player.shared.currentTime)
        duration = item.playbackDuration
        durationLabel.text = getDuration(value: duration - Player.shared.currentTime)
        songProgressSlider.maximumValue = Float(duration)
    }
    
    func checkPlayButton() {
        if Player.shared.isPlaying {
            playButtonImageView.image = UIImage(named: "pause")!
        } else {
            playButtonImageView.image = UIImage(named: "play")!
        }
    }
    
    @IBAction func playButtonPressed(_ sender: Any) {
        generateHapticFeedback()
        Player.shared.toggle()
        
        checkPlayButton()
    }
    
    @IBAction func nextButtonPressed(_ sender: Any) {
        generateHapticFeedback()
        Player.shared.next()
    }
    
    @IBAction func previousButtonPressed(_ sender: Any) {
        generateHapticFeedback()
        if Player.shared.currentTime > 1 {
            Player.shared.currentTime = 0
        } else {
            Player.shared.previous()
        }
    }
    
    @IBAction func songProgressSliderChangedValue(_ sender: Any) {
        if let slider = sender as? UISlider {
            if slider.isTracking {
                if timer.isValid { timer.invalidate() }
                
                Player.shared.currentTime = TimeInterval(slider.value)
                updateProgress()
            } else {
                Player.shared.currentTime = TimeInterval(slider.value)
                startTimer()
            }
        }
    }
    
}
