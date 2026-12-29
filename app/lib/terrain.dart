import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'day_map.dart';
import 'tracking.dart';

typedef Download = Future<Uint8List> Function(Uri url);

/// Doplní výšky terénu trasám bez barometra. Server vidí len dlaždice široké asi 6 km, trasu nie.
class Terrain {
  Terrain({this.download = _download});

  final Download download;

  static const _pause = Duration(minutes: 15);

  /// Dlaždice okolia, kde sa chodí, stačí stiahnuť raz.
  static const _kept = 30;

  bool _busy = false;

  /// Po neúspechu sa čaká, aby telefón bez internetu neskúšal server pri každom obnovení.
  DateTime? _after;

  /// Vráti, či sa nejaká trasa zmenila. Vypína ho ten istý prepínač ako mapu z internetu.
  Future<bool> fill(String tracksDir, List<Track> tracks) async {
    final app = Directory(tracksDir).parent.path;
    if (_busy || (_after?.isAfter(DateTime.now()) ?? false) || !MapBase(app).enabled) return false;
    final missing = [
      for (final t in tracks)
        if (t.kind == TrackKind.walk && t.byHand == null && t.outside && t.climbing == null) t,
    ];
    var changed = false;
    _busy = true;
    try {
      for (final t in missing) {
        final whole = t.whole ?? t;
        // Výšky už má, len v orezanej časti sa stálo na mieste. Zapisovať ich znova by sa opakovalo donekonečna.
        if (whole.climbing != null) continue;
        final path = whole.path;
        final tiles = {for (final tile in terrainTiles(path)) tile: await _tile(app, tile)};
        final heights = terrainAlong(path, (tile, x, y) {
          final p = tiles[tile]!.getPixel(x, y);
          return p.r * 256 + p.g + p.b / 256 - 32768;
        });
        if (heights.length < 2) continue;
        changed |= Tracking.addTerrain(tracksDir, t.id, heights);
      }
    } on Exception catch (e) {
      debugPrint('Výšky terénu: $e');
      _after = DateTime.now().add(_pause);
    } finally {
      _busy = false;
    }
    return changed;
  }

  Future<img.Image> _tile(String app, TerrainTile t) async {
    final dir = '$app/terrain';
    final file = File('$dir/${t.x}_${t.y}.png');
    if (file.existsSync()) {
      if (_decode(await file.readAsBytes()) case final known?) return known;
    }
    final bytes = await download(
      Uri.parse('https://s3.amazonaws.com/elevation-tiles-prod/terrarium/$terrainZoom/${t.x}/${t.y}.png'),
    );
    final tile = _decode(bytes);
    if (tile == null) throw const FormatException('dlaždica sa nedá prečítať');
    // Úplné vymazanie počas sťahovania: v telefóne nesmie zostať ani stopa po mieste.
    if (!Directory('$app/tracks').existsSync()) return tile;
    final all = (await Directory(dir).create()).listSync().whereType<File>().toList()
      ..sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
    for (final old in all.take(all.length - _kept + 1 < 0 ? 0 : all.length - _kept + 1)) {
      old.deleteSync();
    }
    await file.writeAsBytes(bytes);
    return tile;
  }

  static img.Image? _decode(Uint8List bytes) {
    try {
      final tile = img.decodePng(bytes);
      return tile != null && tile.width == 256 && tile.height == 256 ? tile : null;
    } on Exception {
      return null; // Nedopísaná po páde.
    }
  }

  static Future<Uint8List> _download(Uri url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5)
      ..userAgent = 'Befitting (github.com/pietrobb)';
    try {
      return await () async {
        final response = await (await client.getUrl(url)).close();
        if (response.statusCode != 200) throw HttpException('${response.statusCode}');
        return consolidateHttpClientResponseBytes(response);
      }().timeout(const Duration(seconds: 15));
    } finally {
      client.close(force: true);
    }
  }
}
