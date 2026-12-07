import 'package:flutter/services.dart';

class HapticFeedbackHelper {
  static bool enabled = true;
  static bool soundEnabled = true;

  static void lightImpact() {
    if (enabled) {
      HapticFeedback.lightImpact();
    }
  }

  static void tapClick() {
    if (soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  static void mediumImpact() {
    if (enabled) {
      HapticFeedback.mediumImpact();
    }
  }

  static void heavyImpact() {
    if (enabled) {
      HapticFeedback.heavyImpact();
    }
  }

  static void errorImpact() {
    if (enabled) {
      HapticFeedback.vibrate();
    }
  }
}
