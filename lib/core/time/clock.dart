/// Controllable clock so simulated 15-minute arrival windows and 2-hour stays
/// can be tested deterministically during live demonstrations and unit tests.
class SimulationClock {
  Duration _offset = Duration.zero;

  Duration get offset => _offset;

  DateTime now() => DateTime.now().add(_offset);

  void advance(Duration delta) {
    _offset += delta;
  }

  void reset() {
    _offset = Duration.zero;
  }
}
