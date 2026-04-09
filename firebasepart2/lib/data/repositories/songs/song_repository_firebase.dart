import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../model/songs/song.dart';
import '../../dtos/song_dto.dart';
import 'song_repository.dart';

class SongRepositoryFirebase extends SongRepository {
  final Uri songsUri = Uri.parse(
    'https://fir-part2-6d2ae-default-rtdb.firebaseio.com/songs.json',
  );
  List<Song>? _cachedSong;

  Future<List<Song>> getSongs({bool forceFetch = false}) async {
    if (!forceFetch && _cachedSong != null) {
      return _cachedSong!;
    }

    final songs = await fetchSongs();

    _cachedSong = songs;

    return songs;
  }

  @override
  Future<List<Song>> fetchSongs() async {
    final http.Response response = await http.get(songsUri);

    if (response.statusCode == 200) {
      // 1 - Send the retrieved list of songs
      Map<String, dynamic> songJson = json.decode(response.body);

      List<Song> result = [];
      for (final entry in songJson.entries) {
        result.add(SongDto.fromJson(entry.key, entry.value));
      }
      return result;
    } else {
      // 2- Throw expcetion if any issue
      throw Exception('Failed to load posts');
    }
  }

  @override
  Future<Song?> fetchSongById(String id) async {
    Uri uri = Uri.parse(
      "https://fir-part2-6d2ae-default-rtdb.firebaseio.com/songs/$id.json",
    );
    final http.Response response = await http.get(uri);

    if (response.statusCode == 200) {
      Map<String, dynamic> songJson = json.decode(response.body);
      return Song(
        id: id,
        title: songJson[SongDto.titleKey],
        artistId: songJson[SongDto.artistIdKey],
        duration: Duration(milliseconds: songJson[SongDto.durationKey]),
        imageUrl: Uri.parse(songJson[SongDto.imageUrlKey]),
        like: songJson[SongDto.likeKey],
      );
    } else {
      throw Exception("Failed to Load Song Base On Id");
    }
  }
}
