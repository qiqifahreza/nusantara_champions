import 'package:flutter/services.dart';

class DesktopNav {
  static bool isUp(KeyEvent e) =>
      e is KeyDownEvent &&
      (e.logicalKey == LogicalKeyboardKey.keyW ||
          e.logicalKey == LogicalKeyboardKey.arrowUp);

  static bool isDown(KeyEvent e) =>
      e is KeyDownEvent &&
      (e.logicalKey == LogicalKeyboardKey.keyS ||
          e.logicalKey == LogicalKeyboardKey.arrowDown);

  static bool isLeft(KeyEvent e) =>
      e is KeyDownEvent &&
      (e.logicalKey == LogicalKeyboardKey.keyA ||
          e.logicalKey == LogicalKeyboardKey.arrowLeft);

  static bool isRight(KeyEvent e) =>
      e is KeyDownEvent &&
      (e.logicalKey == LogicalKeyboardKey.keyD ||
          e.logicalKey == LogicalKeyboardKey.arrowRight);

  static bool isConfirm(KeyEvent e) =>
      e is KeyDownEvent &&
      (e.logicalKey == LogicalKeyboardKey.enter ||
          e.logicalKey == LogicalKeyboardKey.numpadEnter ||
          e.logicalKey == LogicalKeyboardKey.space);

  static bool isBack(KeyEvent e) =>
      e is KeyDownEvent &&
      (e.logicalKey == LogicalKeyboardKey.escape ||
          e.logicalKey == LogicalKeyboardKey.backspace);
}
