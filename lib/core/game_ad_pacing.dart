/// Count completed rounds, not lobby visits. Keep earned eligibility on no-fill.
class GameAdPacing {
  final Set<String> _rounds = {};
  int _pending = 0;

  void record(String round) {
    if (_rounds.add(round)) _pending++;
  }

  bool eligible(String round, DateTime now, DateTime? lastAd) =>
      _rounds.contains(round) &&
      _pending >= 2 &&
      (lastAd == null || now.difference(lastAd) >= const Duration(minutes: 3));

  void didShow() {
    _pending = 0;
  }
}
