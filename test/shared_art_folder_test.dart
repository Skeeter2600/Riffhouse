import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/offline/app_image_cache.dart';

void main() {
  test('Android may read art from the folder it is cached in', () {
    final provider = File('android/app/src/main/kotlin/com/riffhouse/'
            'mobile_music_player/PublicFileProvider.kt')
        .readAsStringSync();
    expect(provider,
        contains('IMAGE_CACHE_DIR = "${AppImageCache.folder}"'));
  });
}
