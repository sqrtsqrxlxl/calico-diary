import 'dart:math';

import 'package:flutter/material.dart';

import 'cities.dart';
import 'journey.dart';
import 'model.dart' show hoursLabel, slotTime;
import 'place_list.dart';
import 'theme.dart';

/// Names of places: the accent colour, dark enough to read when small.
Color get travelInk => Color.lerp(accent, burgundy, .55)!;

IconData travelIcon(TravelMode mode) => switch (mode) {
  TravelMode.flight => Icons.flight_rounded,
  TravelMode.train => Icons.train_rounded,
  TravelMode.bus => Icons.directions_bus_rounded,
  TravelMode.boat => Icons.directions_boat_rounded,
  TravelMode.car => Icons.directions_car_rounded,
  TravelMode.other => Icons.more_horiz_rounded,
};

/// What stands in the block a journey leaves or arrives in.
IconData endIcon(TravelMode mode, {required bool leaving}) =>
    mode != TravelMode.flight
    ? travelIcon(mode)
    : leaving
    ? Icons.flight_takeoff_rounded
    : Icons.flight_land_rounded;

String travelName(TravelMode mode) => switch (mode) {
  TravelMode.flight => tr.travelFlight,
  TravelMode.train => tr.travelTrain,
  TravelMode.bus => tr.travelBus,
  TravelMode.boat => tr.travelBoat,
  TravelMode.car => tr.travelCar,
  TravelMode.other => tr.travelOther,
};

/// "18:00, Sun 27 Dec"
String momentLabel(int wall) => tr.travelInZone(
  place: slotTime(wall % 48),
  zone: shortDateWithWeekday(wallDay(wall)),
);

/// What was chosen for a journey: its new details, or that it should go.
class TransitChoice {
  const TransitChoice(this.journey);

  /// Null to remove it.
  final Journey? journey;
}

/// Sets up [journey]. [fits] says whether it leaves room for the others.
Future<TransitChoice?> showTransit(
  BuildContext context,
  Journey journey, {
  required bool Function(Journey) fits,
}) async {
  var latest = journey;
  final choice = await showModalBottomSheet<TransitChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: card,
    constraints: const BoxConstraints(maxWidth: 480),
    builder: (_) => _TransitSheet(
      journey: journey,
      fits: fits,
      onChanged: (journey) => latest = journey,
    ),
  );
  // Putting the panel away keeps what was set, as Done does.
  return choice ??
      (latest != journey && fits(latest) ? TransitChoice(latest) : null);
}

class _TransitSheet extends StatefulWidget {
  const _TransitSheet({
    required this.journey,
    required this.fits,
    required this.onChanged,
  });
  final Journey journey;
  final ValueChanged<Journey> onChanged;
  final bool Function(Journey) fits;
  @override
  State<_TransitSheet> createState() => _TransitSheetState();
}

class _TransitSheetState extends State<_TransitSheet> {
  late Journey journey = widget.journey;

  /// The end whose city is being chosen: true for where it leaves from.
  bool? choosing;

  void _set(Journey next) {
    widget.onChanged(next);
    setState(() => journey = next);
  }

  void _leave(int step) => _set(journey.copyWith(start: journey.start + step));

  void _minutes(num value) => _set(
    journey.copyWith(
      minutes: () =>
          ((value / 30).round() * 30).clamp(30, journey.mode.longest * 60),
    ),
  );

  void _difference(int minutes) => _set(
    journey.copyWith(
      to: () => Place(journey.from.offset + minutes.clamp(-26 * 60, 26 * 60)),
    ),
  );

  void _mode(TravelMode mode) => _set(
    journey.copyWith(
      mode: mode,
      minutes: () => journey.minutes == null
          ? null
          : min(journey.minutes!, mode.longest * 60),
    ),
  );

  void _open(bool from) => setState(() {
    choosing = from;
  });

  void _choose(Place place) => setState(() {
    if (choosing!) {
      // The other end is worked out again when it was given as a difference.
      final to = journey.to, shift = journey.shift;
      journey = journey.copyWith(
        from: place,
        to: () =>
            to == null || to.name.isNotEmpty ? to : Place(place.offset + shift),
      );
    } else {
      journey = journey.copyWith(to: () => place);
    }
    choosing = null;
    widget.onChanged(journey);
  });

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: choosing == null,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) setState(() => choosing = null);
    },
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: choosing == null ? _settings() : _list(choosing!),
      ),
    ),
  );

  Widget _settings() {
    final flying = journey.mode == TravelMode.flight;
    final fits = widget.fits(journey);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _modes(),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _EndButton(
                    key: const ValueKey('travel-from'),
                    label: tr.travelFrom,
                    value: placeLabel(journey.from),
                    onTap: () => _open(true),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: accent,
                  ),
                ),
                Expanded(
                  child: _EndButton(
                    key: const ValueKey('travel-to'),
                    label: journey.to == null ? null : tr.travelTo,
                    value: journey.to == null
                        ? tr.travelWhereTo
                        : placeLabel(journey.end),
                    onTap: () => _open(false),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _Moment(
            key: const ValueKey('travel-leaving'),
            label: tr.travelLeaves,
            wall: journey.start,
            onStep: _leave,
          ),
          const SizedBox(height: 16),
          _Dial(
            key: const ValueKey('travel-difference'),
            label: tr.travelDifference,
            value: differenceLabel(journey.shift),
            at: journey.shift / 60,
            least: -26,
            most: 26,
            onStep: (step) => _difference(journey.shift + step * 30),
            onSlide: (hours) => _difference(hours.round() * 60),
          ),
          const SizedBox(height: 12),
          _Dial(
            key: const ValueKey('travel-time'),
            label: flying ? tr.travelFlightTime : tr.travelTime,
            value: journey.ready ? hoursLabel(journey.blocks) : tr.travelNotSet,
            faded: !journey.ready,
            at: (journey.minutes ?? 0) / 60,
            least: 0,
            most: journey.mode.longest.toDouble(),
            onStep: (step) => _minutes((journey.minutes ?? 0) + step * 30),
            onSlide: (hours) => _minutes(hours * 60),
          ),
          if (journey.ready) ...[
            const SizedBox(height: 14),
            _Moment(
              key: const ValueKey('travel-arrival'),
              label: flying ? tr.travelLands : tr.travelArrives,
              wall: journey.arrival,
              onStep: (step) => _minutes(journey.minutes! + step * 30),
            ),
          ],
          if (!fits)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                tr.travelClash,
                style: TextStyle(color: danger, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(context, const TransitChoice(null)),
                  child: FittedBox(child: Text(tr.travelRemove)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: fits
                      ? () => Navigator.pop(context, TransitChoice(journey))
                      : null,
                  child: Text(tr.travelDone),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modes() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: sand,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        for (final mode in TravelMode.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: mode == journey.mode,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _mode(mode),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: mode == journey.mode ? card : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: mode == journey.mode ? cardShadow : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Icon(
                          travelIcon(mode),
                          size: 22,
                          color: mode == journey.mode ? burgundy : muted,
                        ),
                        Text(
                          travelName(mode),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: mode == journey.mode ? burgundy : muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _list(bool from) => PlaceList(
    title: from ? tr.travelWhereFrom : tr.travelWhereTo,
    // Its clock on the day. The hour hardly matters.
    wall: from ? journey.start : journey.start + journey.blocks,
    from: from ? null : journey.from.offset,
    without: (from ? journey.to : journey.from)?.name,
    // Anywhere else goes by its own name, on the clock already set.
    elsewhere: from ? journey.from.offset : journey.end.offset,
    onChosen: _choose,
  );
}

class _EndButton extends StatelessWidget {
  const _EndButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  /// Null while there is nothing chosen, which makes it the main thing to tap.
  final String? label;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: label == null ? accent : sand,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null)
              Text(label!, style: TextStyle(fontSize: 13, color: muted)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: label == null ? palette.onAccent : ink,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A time with a button to move it half an hour either way.
class _Moment extends StatelessWidget {
  const _Moment({
    super.key,
    required this.label,
    required this.wall,
    required this.onStep,
  });
  final String label;
  final int wall;
  final ValueChanged<int> onStep;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: sand,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        _Step(
          icon: Icons.remove_rounded,
          tooltip: tr.travelEarlier,
          color: card,
          onTap: () => onStep(-1),
        ),
        Expanded(
          child: Column(
            children: [
              Text(label, style: TextStyle(fontSize: 13, color: muted)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  momentLabel(wall),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        _Step(
          icon: Icons.add_rounded,
          tooltip: tr.travelLater,
          color: card,
          onTap: () => onStep(1),
        ),
      ],
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: color ?? sand,
      foregroundColor: burgundy,
      fixedSize: const Size(44, 44),
      minimumSize: const Size(44, 44),
    ),
    icon: Icon(icon, size: 21),
  );
}

/// A value with a slider to get near it and buttons to get it exactly.
class _Dial extends StatelessWidget {
  const _Dial({
    super.key,
    required this.label,
    required this.value,
    required this.at,
    required this.least,
    required this.most,
    required this.onStep,
    required this.onSlide,
    this.faded = false,
  });
  final String label, value;
  final bool faded;
  final double at, least, most;

  /// One half-hour down or up.
  final ValueChanged<int> onStep;
  final ValueChanged<double> onSlide;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: faded ? muted : ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          _Step(
            icon: Icons.remove_rounded,
            tooltip: tr.travelLess,
            onTap: () => onStep(-1),
          ),
          Expanded(
            child: Slider(
              value: at.clamp(least, most),
              min: least,
              max: most,
              label: label,
              semanticFormatterCallback: (_) => value,
              onChanged: onSlide,
            ),
          ),
          _Step(
            icon: Icons.add_rounded,
            tooltip: tr.travelMore,
            onTap: () => onStep(1),
          ),
        ],
      ),
    ],
  );
}
