import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  print('Loading assets/rushup_app_icon.png...');
  final file = File('assets/rushup_app_icon.png');
  if (!file.existsSync()) {
    print('Error: assets/rushup_app_icon.png does not exist.');
    return;
  }
  
  final bytes = file.readAsBytesSync();
  final image = img.decodeImage(bytes);
  if (image == null) {
    print('Error: Failed to decode image.');
    return;
  }
  
  // Helper to resize and save as PNG
  void resizeAndSave(String outputPath, int width, int height) {
    final parentDir = Directory(outputPath).parent;
    if (!parentDir.existsSync()) {
      parentDir.createSync(recursive: true);
    }
    
    final resized = img.copyResize(image, width: width, height: height);
    File(outputPath).writeAsBytesSync(img.encodePng(resized));
    print('Generated $outputPath ($width x $height)');
  }

  // Generate web favicon and manifest icons
  resizeAndSave('web/favicon.png', 32, 32);
  resizeAndSave('web/icons/Icon-192.png', 192, 192);
  resizeAndSave('web/icons/Icon-512.png', 512, 512);
  resizeAndSave('web/icons/Icon-maskable-192.png', 192, 192);
  resizeAndSave('web/icons/Icon-maskable-512.png', 512, 512);
  
  print('Web icons generation completed successfully.');
}
