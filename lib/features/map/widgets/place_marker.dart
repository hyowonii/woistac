import 'package:material_ui/material_ui.dart';

import '../../places/domain/place.dart';

/// A round pin colored by AC status. Unknown places get an outline only.
class PlaceMarker extends StatelessWidget {
  const PlaceMarker({super.key, required this.place, required this.onTap});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = place.acStatus;
    final outlined = status == AcStatus.unknown;
    return Semantics(
      button: true,
      label: '${place.name}, ${status.label}',
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: outlined ? Colors.white : status.color,
            border: Border.all(
              color: outlined ? status.color : Colors.white,
              width: 2,
            ),
            boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black26)],
          ),
          child: Icon(
            place.category.icon,
            size: 18,
            color: outlined ? status.color : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// The blue dot for the user's own position.
class UserLocationDot extends StatelessWidget {
  const UserLocationDot({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).colorScheme.primary,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black38)],
      ),
    );
  }
}
