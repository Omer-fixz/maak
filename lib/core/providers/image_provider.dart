import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/services/image_service.dart';

final imageServiceProvider = Provider<ImageService>((ref) => ImageService());
