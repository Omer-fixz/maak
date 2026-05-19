import 'package:flutter/material.dart';
import 'package:flutter_overlay_loader/flutter_overlay_loader.dart';
import 'package:maak/theme/app_theme.dart';

class AppLoader {
  static void show(BuildContext context) {
    Loader.show(
      context,
      progressIndicator: const CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
      ),
      themeData: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSwatch().copyWith(secondary: AppTheme.accentColor),
      ),
      overlayColor: Colors.black26,
    );
  }

  static void hide() {
    Loader.hide();
  }
}
