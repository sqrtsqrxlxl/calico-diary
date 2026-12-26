import 'package:calico/calendar.dart';

/// A clock that stands still until it is moved, in a zone of its own: UTC, or
/// whatever [offset] says an instant's offset is.
class FakeClock extends LocalClock {
  FakeClock(this.instant, {this.offset});
  DateTime instant;
  Duration Function(DateTime instant)? offset;
  @override
  DateTime now() => instant;
  @override
  DateTime local(DateTime instant) {
    final utc = instant.toUtc();
    return utc.add(offset?.call(utc) ?? Duration.zero);
  }

  void pass(Duration time) => instant = instant.add(time);
}

/// London: an hour ahead from the last Sunday of March to that of October.
/// 28 March 2027 has 23 hours there, and 31 October 2027 has 25.
Duration london(DateTime utc) =>
    !utc.isBefore(DateTime.utc(2027, 3, 28, 1)) &&
        utc.isBefore(DateTime.utc(2027, 10, 31, 1))
    ? const Duration(hours: 1)
    : Duration.zero;
