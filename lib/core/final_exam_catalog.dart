import 'package:flutter/services.dart';

abstract final class FinalExamCatalog {
  static Future<AssetManifest>? _assetManifest;

  static Future<List<String>> filesFor(
    String department,
    String subject,
  ) async {
    final manifest = await (_assetManifest ??=
        AssetManifest.loadFromAssetBundle(rootBundle));
    final prefix = 'assets/finals/$department/$subject/';
    final files =
        manifest
            .listAssets()
            .where(
              (path) =>
                  path.startsWith(prefix) &&
                  path.toLowerCase().endsWith('.pdf'),
            )
            .toList()
          ..sort(
            (first, second) =>
                first.toLowerCase().compareTo(second.toLowerCase()),
          );
    return files;
  }

  static String titleFor(String assetPath) {
    final fileName = assetPath.substring(assetPath.lastIndexOf('/') + 1);
    return fileName.toLowerCase().endsWith('.pdf')
        ? fileName.substring(0, fileName.length - 4)
        : fileName;
  }
}
