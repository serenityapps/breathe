import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/ui/core/pattern_labels.dart';
import 'package:breathe/ui/session/view_models/session_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_test/serenity_test.dart';

import '../../../testing/fakes/fake_dependencies.dart';

Future<void> _flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('labels, cycles and times through a sigh with a lead-in', () async {
    final clock = FakeClock();
    final d = fakeDependencies(clock: clock);
    final vm = SessionViewModel(
      d.sessions.start(Presets.sigh, const SessionLength.cycles(2)),
    );
    addTearDown(() {
      vm.dispose();
      vm.session.dispose();
    });
    var notified = 0;
    vm.addListener(() => notified++);
    expect(vm.pattern, Presets.sigh);
    expect(vm.label, PhaseLabel.getReady);
    expect(vm.cycle, isNull);
    expect(vm.cycles, 2);
    expect(vm.phaseDuration, const Duration(seconds: 3));
    expect(vm.running, isTrue);
    expect(vm.ended, isFalse);
    expect(vm.soundOn, isTrue);
    expect(vm.settings, const BreatheSettings());
    expect(vm.breathedAt(vm.position), Duration.zero);
    expect(vm.visible, isTrue);

    final labels = <PhaseLabel>[];
    for (final ms in [3000, 2000, 1000]) {
      clock.elapse(Duration(milliseconds: ms));
      await _flush();
      labels.add(vm.label);
    }
    expect(labels, [
      PhaseLabel.breatheIn,
      PhaseLabel.aLittleMore,
      PhaseLabel.breatheOut,
    ]);
    expect(vm.cycle, 1);
    expect(notified, greaterThanOrEqualTo(3));
    expect(vm.breathedAt(vm.position), const Duration(seconds: 3));

    vm.visible = false;
    expect(vm.session.visible, isFalse);
    vm.pause();
    expect(vm.status, const SessionPaused(PauseReason.user));
    vm
      ..resume()
      ..stop();
    expect(vm.ended, isTrue);
    vm.undoStop();
    expect(vm.running, isTrue);
    vm.close();
    expect(vm.status, const SessionClosed());
  });

  test('hold labels; Again from the end state; close when paused', () async {
    final clock = FakeClock();
    final d = fakeDependencies(clock: clock);
    await d.settings.save(const BreatheSettings(leadIn: false));
    final vm = SessionViewModel(
      d.sessions.start(Presets.box, const SessionLength.cycles(1)),
    );
    addTearDown(() {
      vm.dispose();
      vm.session.dispose();
    });
    clock.elapse(const Duration(seconds: 4));
    await _flush();
    expect(vm.label, PhaseLabel.hold);
    clock.elapse(const Duration(seconds: 8));
    await _flush();
    expect(vm.status, const SessionFinished());
    expect(vm.ended, isTrue);
    expect(vm.breathedAt(vm.position), const Duration(seconds: 12));
    vm.again();
    await _flush();
    expect(vm.running, isTrue);
    vm
      ..pause()
      ..close();
    expect(vm.status, const SessionClosed());
  });
}
