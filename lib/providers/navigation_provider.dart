import 'package:flutter/foundation.dart';

/// Which bottom tab is selected. Lets Home buttons switch tabs.
class NavigationProvider extends ChangeNotifier {
  int _index = 0;
  int get index => _index;

  static const home = 0, pantry = 1, recipes = 2, grocery = 3, profile = 4;

  void goTo(int index) {
    if (index == _index) return;
    _index = index;
    notifyListeners();
  }
}
