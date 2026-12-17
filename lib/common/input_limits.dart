import 'package:flutter/services.dart';

abstract final class TextInputLimits {
  static const name = 64;
  static const url = 2048;
  static const uri = url;
  static const iconUrl = url;
  static const userName = 128;
  static const password = 512;
  static const userAgent = 512;
  static const fileName = 255;
  static const port = 5;
  static const interval = 10;

  /// Hours, which the resource timer turns into a Duration.
  static const resourceUpdateInterval = 6;
  static const domain = 512;

  static List<TextInputFormatter> limit(int maxLength) {
    return [LengthLimitingTextInputFormatter(maxLength)];
  }

  static List<TextInputFormatter> digitsOnly(int maxLength) {
    return [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }
}
