//
//  AlbumInfoVC.swift
//  Nostalgic Music Player
//
//  Created by Yusif Aliyev on 28.05.22.
//

import UIKit
import MediaPlayer

class AlbumInfoVC: PrototypeVC {
    
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var nowPlayingButtonView: UIStackView!
    @IBOutlet weak var nowPlayingButton: UIButton!
    
    var songsVC: SongsVC!
    var albumsVC: AlbumsVC!
    var items = [[MPMediaItem]]()
    var discCount: Int = 0
    var songCount: Int = 0
    var thisAlbumId: MPMediaEntityPersistentID!
    var totalDuration: TimeInterval = 0
    var selectedRow = 0
    var selectedSection = 0
    
    let appDelegate = UIApplication.shared.delegate as! AppDelegate
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        appDelegate.activeVC = self
        
        tableView.sectionHeaderTopPadding = 0
        
        getSongs()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        checkNowPlayingButton()
    }
    
    func getSongs() {
let songs = (MPMediaQuery.songs().items ?? []).filter { $0.albumPersistentID == thisAlbumId && $0.isPlayableHere }
        songCount = songs.count
        totalDuration = songs.reduce(0) { $0 + $1.playbackDuration }
        
        // Group by the disc numbers that exist: many files have disc 0 or no disc count
        let discs = Dictionary(grouping: songs) { max($0.discNumber, 1) }
        items = discs.keys.sorted().map { disc in
            discs[disc]!.sorted { $0.albumTrackNumber < $1.albumTrackNumber }
        }
        discCount = items.count
        
        tableView.reloadData()
    }
    
    @IBAction func nowPlayingButtonPressed(_ sender: Any) {
        generateHapticFeedback()
        performSegue(withIdentifier: "to_PlaybackVC", sender: self)
    }
    
}

extension AlbumInfoVC: UITableViewDelegate, UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        return discCount + 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if section == 0 {
            return 1
        } else {
            return items[section - 1].count
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.section {
        case 0:
            let cell = tableView.dequeueReusableCell(withIdentifier: "AlbumMainCell") as! AlbumMainCell
            let song = items.first?.first
            cell.artworkView.image = song?.artwork?.image(at: CGSize(width: 300, height: 300))
            cell.titleLabel.text = song?.albumTitle
            cell.artistLabel.text = song?.albumArtist
            cell.genreLabel.text = song?.genre
            let duration = getDuration(value: totalDuration)
            if duration.split(separator: ":").count == 3 {
                cell.durationLabel.text = "\(songCount) songs, \(duration) hours"
            } else {
                cell.durationLabel.text = "\(songCount) songs, \(duration) minutes"
            }
            return cell
        default:
            let cell = tableView.dequeueReusableCell(withIdentifier: "AlbumSongCell") as! AlbumSongCell
            let song = items[indexPath.section - 1][indexPath.row]
            cell.durationLabel.text = getDuration(value: song.playbackDuration)
            cell.titleLabel.text = song.title
            cell.trackNumber.text = "\(song.albumTrackNumber)"
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        if section == 0 {
            return nil
        } else {
            let cell = tableView.dequeueReusableCell(withIdentifier: "CategoryCell") as! CategoryCell
            cell.labelTitle.text = "Disc \(max(items[section - 1].first?.discNumber ?? 1, 1))"
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.section > 0 {
            selectedSection = indexPath.section - 1
            selectedRow = indexPath.row
            
            playSong()
        }
    }
    
    func playSong() {
        generateHapticFeedback()
        let start = items[..<selectedSection].reduce(0) { $0 + $1.count } + selectedRow
        Player.shared.play(items.flatMap { $0 }, at: start)
        
        songsVC.checkNowPlayingButton()
        
        if albumsVC != nil {
            albumsVC.checkNowPlayingButton()
        }
        
        checkNowPlayingButton()
        
        DispatchQueue.main.async {
            self.performSegue(withIdentifier: "to_PlaybackVC", sender: self)
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.section == 0 {
            return 150
        }
        
        return 60
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        if section == 0 {
            return 0
        } else {
            return 32
        }
    }
    
    func checkNowPlayingButton() {
        if Player.shared.item != nil {
            nowPlayingButtonView.isHidden = false
            nowPlayingButton.isEnabled = true
        } else {
            nowPlayingButtonView.isHidden = true
            nowPlayingButton.isEnabled = false
        }
    }
}
