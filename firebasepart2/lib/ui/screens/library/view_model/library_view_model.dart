import 'dart:convert';

import 'package:flutter/material.dart';
import '../../../../data/repositories/artist/artist_repository.dart';
import '../../../../data/repositories/songs/song_repository.dart';
import '../../../../model/artist/artist.dart';
import '../../../states/player_state.dart';
import '../../../../model/songs/song.dart';
import '../../../utils/async_value.dart';
import 'library_item_data.dart';
import 'package:http/http.dart' as http;

class LibraryViewModel extends ChangeNotifier {
  final SongRepository songRepository;
  final ArtistRepository artistRepository;

  final PlayerState playerState;

  AsyncValue<List<LibraryItemData>> data = AsyncValue.loading();

  LibraryViewModel({
    required this.songRepository,
    required this.playerState,
    required this.artistRepository,
  }) {
    playerState.addListener(notifyListeners);

    // init
    _init();
  }

  @override
  void dispose() {
    playerState.removeListener(notifyListeners);
    super.dispose();
  }

  void _init() async {
    fetchSong();
  }

  void fetchSong() async {
    // 1- Loading state
    data = AsyncValue.loading();
    notifyListeners();

    try {
      // 1- Fetch songs
      List<Song> songs = await songRepository.fetchSongs();

      // 2- Fethc artist
      List<Artist> artists = await artistRepository.fetchArtists();

      // 3- Create the mapping artistid-> artist
      Map<String, Artist> mapArtist = {};
      for (Artist artist in artists) {
        mapArtist[artist.id] = artist;
      }

      List<LibraryItemData> data = songs
          .map(
            (song) =>
                LibraryItemData(song: song, artist: mapArtist[song.artistId]!),
          )
          .toList();

      this.data = AsyncValue.success(data);
    } catch (e) {
      // 3- Fetch is unsucessfull
      data = AsyncValue.error(e);
    }
    notifyListeners();
  }

  Future<void> refreshSong() async {
    await songRepository.getSongs(forceFetch: true);

    List<Song> songs = await songRepository.getSongs();

          // 2- Fethc artist
    List<Artist> artists = await artistRepository.fetchArtists();

    // 3- Create the mapping artistid-> artist
    Map<String, Artist> mapArtist = {};
    for (Artist artist in artists) {
      mapArtist[artist.id] = artist;
    }

    List<LibraryItemData> data = songs
        .map(
          (song) =>
              LibraryItemData(song: song, artist: mapArtist[song.artistId]!),
        )
        .toList();
    this.data = AsyncValue.success(data);
    notifyListeners();
  }

  void likeSong(String id) async {
    Song? song = await songRepository.fetchSongById(id);

    if (song == null) return;

    final updatedSong = Song(
      id: song.id,
      title: song.title,
      artistId: song.artistId,
      duration: song.duration,
      imageUrl: song.imageUrl,
      like: song.like + 1,
    );

    final Uri uri = Uri.parse(
      "https://fir-part2-6d2ae-default-rtdb.firebaseio.com/songs/$id.json",
    );

    await http.patch(uri, body: jsonEncode({"like": updatedSong.like}));

    final current = data.data;

    if (current != null) {
      final updatedList = current.map((item) {
        if (item.song.id == id) {
          return LibraryItemData(song: updatedSong, artist: item.artist);
        }
        return item;
      }).toList();

      data = AsyncValue.success(updatedList);
      notifyListeners();
    }
  }

  bool isSongPlaying(Song song) => playerState.currentSong == song;

  void start(Song song) => playerState.start(song);
  void stop(Song song) => playerState.stop();
}
