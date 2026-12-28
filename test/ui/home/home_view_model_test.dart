import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/ui/home/view_models/home_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

import '../../../testing/fakes/fake_dependencies.dart';

BreathPattern _custom(String id, {int inMs = 6000}) => BreathPattern.custom(
  id: id,
  name: '',
  inMs: inMs,
  holdFullMs: 0,
  outMs: 6000,
  holdEmptyMs: 0,
);

HomeViewModel _vm(AppDependencies d) {
  final vm = HomeViewModel(
    patterns: d.patterns,
    settings: d.settings,
    sessions: d.sessions,
    ids: d.ids,
    clock: d.clock,
  );
  addTearDown(vm.dispose);
  return vm;
}

void main() {
  test('first launch: Box, 4 min, 15 cycles · 3:56 (D01, F1)', () {
    final vm = _vm(fakeDependencies());
    expect(vm.pattern, Presets.box);
    expect(vm.length, const SessionLength.minutes(4));
    expect(vm.plan.cycles, 15);
    expect(vm.plan.breathing, const Duration(minutes: 3, seconds: 56));
    expect(vm.presets, Presets.all);
    expect(vm.custom, isEmpty);
    expect(vm.atCustomLimit, isFalse);
    expect((vm.minValue, vm.maxValue), (1, 60));
  });

  test('picking a preset brings its saved length and is remembered', () async {
    final d = fakeDependencies();
    final vm = _vm(d);
    var notified = 0;
    vm
      ..addListener(() => notified++)
      ..select(Presets.resonant);
    expect(vm.length, const SessionLength.minutes(5));
    expect(vm.plan.cycles, 27);
    expect(d.patterns.last, Presets.resonant);
    vm.select(Presets.resonant);
    expect(notified, 1);
    // A later launch opens on it.
    expect(_vm(d).pattern, Presets.resonant);
  });

  test('Minutes ↔ Cycles keeps the session; the value is saved per pattern '
      '(F2)', () {
    final d = fakeDependencies();
    final vm = _vm(d)
      ..select(Presets.resonant)
      ..setMode(LengthMode.cycles);
    expect(vm.length, const SessionLength.cycles(27));
    expect((vm.minValue, vm.maxValue), (1, 200));
    vm
      ..setMode(LengthMode.cycles)
      ..setValue(30);
    expect(vm.plan.cycles, 30);
    vm.setValue(500);
    expect(vm.length.value, 200);
    vm.setMode(LengthMode.minutes);
    expect(vm.length.mode, LengthMode.minutes);
    expect(d.patterns.lengthFor(Presets.resonant), vm.length);
    expect(d.patterns.lengthFor(Presets.box), const SessionLength.minutes(4));
  });

  test('cycles are capped so a session stays within 2 h', () async {
    final d = fakeDependencies();
    final long = BreathPattern.custom(
      id: 'long',
      name: '',
      inMs: 20000,
      holdFullMs: 20000,
      outMs: 20000,
      holdEmptyMs: 20000,
    );
    await d.patterns.replaceCustom([long]);
    final vm = _vm(d)
      ..select(long)
      ..setMode(LengthMode.cycles);
    expect(vm.maxValue, 90);
  });

  test('the lead-in setting changes the plan', () async {
    final d = fakeDependencies();
    final vm = _vm(d);
    expect(vm.plan.leadIn, const Duration(seconds: 3));
    await d.settings.save(const BreatheSettings(leadIn: false));
    expect(vm.plan.leadIn, Duration.zero);
  });

  test(
    'a saved custom pattern is selected; removing it goes back to Box',
    () async {
      final d = fakeDependencies();
      final vm = _vm(d);
      final id = vm.newId();
      expect(id, isNot(vm.newId()));
      await vm.saveCustom.execute(_custom(id));
      expect(vm.saveCustom.completed, isTrue);
      expect(vm.custom, [_custom(id)]);
      expect(vm.pattern, _custom(id));
      expect(vm.length, const SessionLength.minutes(4));
      await d.patterns.replaceCustom(const []);
      expect(vm.pattern, Presets.box);
    },
  );

  test('a failed save is an error, and the pattern is still picked', () async {
    final stores = memoryKeyValueStores();
    final vm = _vm(
      fakeDependencies(
        prefs: Prefs(appKey: appKey, stores: stores),
      ),
    );
    (stores.backedUp as MemoryKeyValueStore).writeError = Exception('full');
    await vm.saveCustom.execute(_custom('x'));
    expect(vm.saveCustom.error, isTrue);
    expect(vm.pattern, _custom('x'));
  });

  test('ten patterns is the limit', () async {
    final d = fakeDependencies();
    await d.patterns.replaceCustom([
      for (var i = 0; i < 10; i++) _custom('p$i'),
    ]);
    expect(_vm(d).atCustomLimit, isTrue);
  });

  test('Start starts the session shown; nothing to restore at first', () {
    final vm = _vm(fakeDependencies())..select(Presets.sigh);
    final session = vm.start();
    addTearDown(session.dispose);
    expect(session.plan, vm.plan);
    expect(session.status.value, const SessionRunning());
    // Its snapshot is what a relaunch would restore.
    final restored = vm.restoreSaved();
    addTearDown(() => restored?.dispose());
    expect(restored?.plan, vm.plan);
  });

  test('nothing to restore on a fresh install', () {
    expect(_vm(fakeDependencies()).restoreSaved(), isNull);
  });

  test('idle after 2 s without a tap, never while covered', () {
    final clock = FakeClock();
    final vm = _vm(fakeDependencies(clock: clock));
    expect(vm.idle.value, isFalse);
    clock.elapse(const Duration(milliseconds: 1999));
    expect(vm.idle.value, isFalse);
    vm.touched();
    clock.elapse(const Duration(milliseconds: 1999));
    expect(vm.idle.value, isFalse);
    clock.elapse(const Duration(milliseconds: 1));
    expect(vm.idle.value, isTrue);
    vm.covered = true;
    expect(vm.covered, isTrue);
    expect(vm.idle.value, isFalse);
    clock.elapse(const Duration(seconds: 10));
    expect(vm.idle.value, isFalse);
    vm
      ..covered = true
      ..covered = false;
    clock.elapse(const Duration(seconds: 2));
    expect(vm.idle.value, isTrue);
  });
}
