import Foundation
import MediaPlayer
import AVFoundation

extension MPMediaItem {
    // Cloud-only and DRM tracks have no file that AVAudioPlayer can open
    var isPlayableHere: Bool { assetURL != nil && !hasProtectedAsset }
}

private func indexLetter(_ text: String?) -> String {
    guard let first = text?.first else { return "#" }
    return String(first).uppercased()
}

private func playableCollections() -> [MPMediaItemCollection] {
    return (MPMediaQuery.albums().collections ?? []).filter { $0.items.contains { $0.isPlayableHere } }
}

final class Player: NSObject, AVAudioPlayerDelegate {
    static let shared = Player()
    static let didChange = Notification.Name("PlayerDidChange")

    private var queue = [MPMediaItem]()
    private var index = 0
    private var audio: AVAudioPlayer?

    var item: MPMediaItem? { return queue.indices.contains(index) ? queue[index] : nil }
    var isPlaying: Bool { return audio?.isPlaying ?? false }
    var currentTime: TimeInterval {
        get { return audio?.currentTime ?? 0 }
        set { audio?.currentTime = newValue }
    }

    func play(_ items: [MPMediaItem], at start: Int) {
        queue = items
        jump(to: start)
    }

    func toggle() {
        if isPlaying { audio?.pause() } else { audio?.play() }
    }

    func next() { jump(to: index + 1) }
    func previous() { jump(to: index - 1) }
    func shuffle() { jump(to: Int.random(in: 0 ..< max(queue.count, 1))) }

    private func jump(to position: Int) {
        guard !queue.isEmpty else { return }
        index = (position + queue.count) % queue.count
        audio?.stop()
        if let url = item?.assetURL {
            audio = try? AVAudioPlayer(contentsOf: url)
        } else {
            audio = nil
        }
        audio?.delegate = self
        audio?.play()
        NotificationCenter.default.post(name: Player.didChange, object: nil)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        next()
    }
}

struct SongItem {
    var songID: NSNumber
    var artistID: NSNumber
    var albumID: NSNumber
    var albumArtistID: NSNumber
    var composerID: NSNumber
    var genreID: NSNumber
    
    var songTitle: String
    var artist: String
    
    var composer: String
    var genre: String
    
    var trackNumber: NSNumber
    var trackCount: NSNumber
    
    var albumTitle: String
    var albumArtist: String
    var artwork: String
    
    var discNumber: NSNumber
    var discCount: NSNumber
    
    var duration: NSNumber
    var playCount: NSNumber
    var skipCount: NSNumber
    var rating: NSNumber
    var bpm: NSNumber
    var lastPlayed: String
    var dateAdded: Date
    
    var isCompilation: Bool
    
    var lyrics: String
    var grouping: String
    var comments: String
    
    var url: URL
    
    func info() -> String {
        var info = ""
        
        info.append("Disc \(discNumber) of \(discCount)\n")
        info.append("Track \(trackNumber) of \(trackCount)\n\n")
        
        info.append("From the \(genre) album \"\(albumTitle)\" by \(albumArtist)\n\n")
        
        info.append("Performed by \(artist)\n")
        info.append("Written by \(getComposers().1)\n\n")
        info.append("\(comments)")
        
        return info
    }
    
    func getDuration() -> String {
        return Nostalgic_Music_Player.getDuration(value: duration.doubleValue)
    }
    
    func getComposers() -> ([Substring.SubSequence], String) {
        if composer.contains("Arranged by") {
            let a = composer.replacingOccurrences(of: "Arranged by", with: "*")
            let b = a.split(separator: "*")[0]
            
            var composers = b.split(separator: "•")
            
            for i in 0 ..< composers.count {
                if composers[i].last == " " {
                    composers[i].removeLast()
                }
                
                if composers[i].first == " " {
                    composers[i].removeFirst()
                }
            }
            
            var string = ""
            
            for i in 0 ..< composers.count {
                switch i {
                case 0:
                    string = "\(composers[i])"
                case composers.count - 1:
                    string = "\(string) & \(composers[i])"
                default:
                    string = "\(string), \(composers[i])"
                }
            }
            
            return (composers, string)
        } else {
            var composers = composer.split(separator: "•")
            
            for i in 0 ..< composers.count {
                if composers[i].last == " " {
                    composers[i].removeLast()
                }
                
                if composers[i].first == " " {
                    composers[i].removeFirst()
                }
            }
            
            var string = ""
            
            for i in 0 ..< composers.count {
                switch i {
                case 0:
                    string = "\(composers[i])"
                case composers.count - 1:
                    string = "\(string) & \(composers[i])"
                default:
                    string = "\(string), \(composers[i])"
                }
            }
            
            return (composers, string)
        }
    }
}

struct SongGroup {
    var title: String
    var songs: [MPMediaItem]
}

enum SongGrouping {
    case artist, album, letters
}

class MediaProvider {
    
    func getSongs() -> [[String : [MPMediaItem]]] {
        var group = [[String : [MPMediaItem]]]()
        let songs: [MPMediaItem] = (MPMediaQuery.songs().items ?? []).filter { $0.isPlayableHere }
        
        var firstLetters: [String] = []
        
        for song in songs {
            let firstLetter = indexLetter(song.title)
            
            if firstLetters.contains(where: { letter in return letter.uppercased() == firstLetter }) == false {
                firstLetters.append(firstLetter)
            }
        }
        
        firstLetters.sort { a, b in
            return a < b
        }
        
        var specialSongArray = [MPMediaItem]()
        
        for letter in firstLetters {
            var songArray = [MPMediaItem]()
            
            for song in songs {
                if indexLetter(song.title) == letter {
                    if letter.isLetter() {
                        songArray.append(song)
                    } else {
                        specialSongArray.append(song)
                    }
                }
            }
            
            if letter.isLetter() {
                group.append([letter : songArray])
            }
        }
        
        if specialSongArray.count > 0 {
            group.append(["#" : specialSongArray])
        }
        
        return group
    }
    
    func getAlbums() -> [[String : [MPMediaItemCollection]]] {
        var group = [[String : [MPMediaItemCollection]]]()
        let albums: [MPMediaItemCollection] = playableCollections()
        
        var firstLetters: [String] = []
        
        for album in albums {
            let firstLetter = indexLetter(album.items.first?.albumTitle)
            
            if firstLetters.contains(where: { letter in return letter.uppercased() == firstLetter }) == false {
                firstLetters.append(firstLetter)
            }
        }
        
        firstLetters.sort { a, b in
            return a < b
        }
        
        var specialAlbumArray = [MPMediaItemCollection]()
        
        for letter in firstLetters {
            var albumArray = [MPMediaItemCollection]()
            
            for album in albums {
                if indexLetter(album.items.first?.albumTitle) == letter {
                    if letter.isLetter() {
                        albumArray.append(album)
                    } else {
                        specialAlbumArray.append(album)
                    }
                }
            }
            
            if letter.isLetter() {
                group.append([letter : albumArray])
            }
        }
        
        if specialAlbumArray.count > 0 {
            group.append(["#" : specialAlbumArray])
        }
        
        return group
    }
    
    func getAlbums(albumArtist: String) -> [MPMediaItemCollection] {
        var albums = playableCollections()
        
        albums = albums.filter { a in
            return a.items.first?.albumArtist ?? "" == albumArtist
        }
        
        return albums
    }
    
    func getItem(songId: NSNumber) -> MPMediaItem {
        let property: MPMediaPropertyPredicate = MPMediaPropertyPredicate(value: songId, forProperty: MPMediaItemPropertyPersistentID)
        let query: MPMediaQuery = MPMediaQuery()
        query.addFilterPredicate(property)
        
        let items: [MPMediaItem] = query.items! as [MPMediaItem]
        return items.last!
    }
    
    func getAlbumArtists() -> [[String : [String]]] {
        var group = [[String : [String]]]()
        let albumCollections = playableCollections()
        var albumArtists: [String] = []
        
        for albumCollection in albumCollections {
            if let albumArtist = albumCollection.items.first?.albumArtist {
                if albumArtists.contains(where: { temp in
                    return temp == albumArtist
                }) == false {
                    albumArtists.append(albumArtist)
                }
            }
        }
        
        albumArtists.removeAll { $0.isEmpty }
        albumArtists.sort { a, b in
            return a < b
        }
        
        var firstLetters: [String] = []
        
        for albumArtist in albumArtists {
            if albumArtist != "" {
                let firstLetter = albumArtist.first!.uppercased()
                
                if firstLetters.contains(where: { letter in return letter.uppercased() == firstLetter }) == false {
                    firstLetters.append(firstLetter)
                }
            }
        }
        
        firstLetters.sort { a, b in
            return a < b
        }
        
        var specialAlbumArtistArray = [String]()
        
        for letter in firstLetters {
            var albumArtistArray = [String]()
            
            for albumArtist in albumArtists {
                if albumArtist.first!.uppercased() == letter.uppercased() {
                    if letter.isLetter() {
                        if albumArtistArray.contains(where: { a in
                            return a == albumArtist
                        }) == false {
                            albumArtistArray.append(albumArtist)
                        }
                    } else {
                        if specialAlbumArtistArray.contains(where: { a in
                            return a == albumArtist
                        }) == false {
                            specialAlbumArtistArray.append(albumArtist)
                        }
                    }
                }
            }
            
            if letter.isLetter() {
                group.append([letter : albumArtistArray])
            }
        }
        
        if specialAlbumArtistArray.count > 0 {
            group.append(["#" : specialAlbumArtistArray])
        }
        
        return group
    }

    
}
