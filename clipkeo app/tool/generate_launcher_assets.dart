import 'dart:io';

import 'package:image/image.dart' as img;

/// Generate square launcher images from the exact Clipkeo logo mark.
///
/// Run from the Flutter project directory:
///   dart run tool/generate_launcher_assets.dart
///
/// The adaptive foreground is intentionally almost full-width here because
/// flutter_launcher_icons 0.13.1 applies its standard adaptive-icon inset.
Future<void> main() async {
  const sourcePath = 'assets/images/clipkeo_logo_mark.webp';
  const outputDirectory = 'assets/icon';
  const legacyOutputPath = '$outputDirectory/clipkeo_launcher.png';
  const foregroundOutputPath =
      '$outputDirectory/clipkeo_launcher_foreground.png';
  const canvasSize = 1024;

  final sourceFile = File(sourcePath);
  if (!await sourceFile.exists()) {
    throw StateError('Logo sumber tidak ditemukan: $sourcePath');
  }

  final decodedLogo = img.decodeImage(await sourceFile.readAsBytes());
  if (decodedLogo == null) {
    throw StateError(
      'Logo tidak dapat dibaca. Pastikan file WebP valid: $sourcePath',
    );
  }

  await Directory(outputDirectory).create(recursive: true);

  // Icon standar: latar hitam, logo hijau di tengah dengan ruang yang cukup.
  final legacyCanvas = img.Image(
    width: canvasSize,
    height: canvasSize,
    numChannels: 4,
  );
  img.fill(
    legacyCanvas,
    color: img.ColorRgba8(0, 0, 0, 255),
  );

  final legacyLogo = img.copyResize(
    decodedLogo,
    width: 760,
    interpolation: img.Interpolation.cubic,
  );
  img.compositeImage(
    legacyCanvas,
    legacyLogo,
    dstX: (canvasSize - legacyLogo.width) ~/ 2,
    dstY: (canvasSize - legacyLogo.height) ~/ 2,
  );

  await File(legacyOutputPath).writeAsBytes(img.encodePng(legacyCanvas));

  // Adaptive foreground: transparan. Android akan memasangkan layer ini
  // dengan background hitam dari konfigurasi flutter_launcher_icons.
  final foregroundCanvas = img.Image(
    width: canvasSize,
    height: canvasSize,
    numChannels: 4,
  );
  img.fill(
    foregroundCanvas,
    color: img.ColorRgba8(0, 0, 0, 0),
  );

  final adaptiveLogo = img.copyResize(
    decodedLogo,
    width: 980,
    interpolation: img.Interpolation.cubic,
  );
  img.compositeImage(
    foregroundCanvas,
    adaptiveLogo,
    dstX: (canvasSize - adaptiveLogo.width) ~/ 2,
    dstY: (canvasSize - adaptiveLogo.height) ~/ 2,
  );

  await File(foregroundOutputPath).writeAsBytes(
    img.encodePng(foregroundCanvas),
  );

  stdout.writeln('Berhasil membuat aset launcher Clipkeo:');
  stdout.writeln('- $legacyOutputPath');
  stdout.writeln('- $foregroundOutputPath');
  stdout.writeln(
    'Sumber: $sourcePath (${decodedLogo.width}x${decodedLogo.height})',
  );
}
