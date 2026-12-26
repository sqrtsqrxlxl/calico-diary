import 'dart:math';

import 'package:flutter/material.dart';

import 'cities.dart';
import 'journey.dart';
import 'theme.dart';

/// Every city with its clock, found by typing any of its names.
class PlaceList extends StatefulWidget {
  const PlaceList({
    super.key,
    required this.title,
    required this.wall,
    required this.onChosen,
    this.from,
    this.without,
    this.elsewhere,
  });
  final String title;

  /// The time on the wall there, which decides on summer time.
  final int wall;

  /// Shows how far each clock is from this one, or from UTC when null.
  final int? from;

  /// The name of a city to leave out.
  final String? without;

  /// The clock for a place that is not listed, which can then be named.
  final int? elsewhere;
  final ValueChanged<Place> onChosen;

  @override
  State<PlaceList> createState() => _PlaceListState();
}

class _PlaceListState extends State<PlaceList> {
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typed = query.text.trim();
    final found = [
      for (final city in cities)
        if (city.name != widget.without && city.matches(typed)) city,
    ];
    final exact = cities.any(
      (city) => city.label.toLowerCase() == typed.toLowerCase(),
    );
    final height =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return SizedBox(
      height: min(560, max(200, height * .8)),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            sliver: SliverList.list(
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('travel-search'),
                  controller: query,
                  maxLength: 40,
                  decoration: InputDecoration(
                    hintText: tr.travelCity,
                    counterText: '',
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList.list(
              children: [
                for (final city in found) _row(city),
                if (widget.elsewhere case final offset?
                    when typed.isNotEmpty && !exact)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(Icons.add_rounded, color: accent),
                    title: Text(tr.travelUse(name: typed)),
                    onTap: () => widget.onChosen(Place(offset, name: typed)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(City city) {
    final place = city.at(widget.wall), from = widget.from;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      title: Text(
        city.label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      trailing: Text(
        from == null
            ? utcLabel(place.offset)
            : place.offset == from
            ? tr.travelSameTime
            : differenceLabel(place.offset - from),
        style: TextStyle(fontSize: 14, color: muted),
      ),
      onTap: () => widget.onChosen(place),
    );
  }
}

/// Asks which clock a time is on.
Future<Place?> choosePlace(BuildContext context, int wall) =>
    showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: PlaceList(
            title: tr.travelTimeZone,
            wall: wall,
            onChosen: (place) => Navigator.pop(context, place),
          ),
        ),
      ),
    );
