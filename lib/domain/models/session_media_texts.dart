import 'package:breathe/domain/models/breath_pattern.dart';

/// The words the lock screen and the media notification show for a
/// session (breathe.md F9, §8.1): the app's strings in the device's
/// language, supplied by the composition root so the session stays free of
/// UI code.
abstract interface class SessionMediaTexts {
  /// The first line: "Box breathing · Breathe out". [tag] is the current
  /// segment's tag (`PhaseTag`, or the lead-in's).
  String title(BreathPattern pattern, Object tag);

  /// The second line: "2:10 left".
  String left(Duration remaining);
}
