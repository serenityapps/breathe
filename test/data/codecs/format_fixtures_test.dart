import 'dart:convert';
import 'dart:io';

import 'package:breathe/data/codecs/pattern_codecs.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';

/// Frozen version 1 files (ARC-05): every build must read them forever.
Object? _fixture(String name) =>
    jsonDecode(File('test/fixtures/formats/$name').readAsStringSync());

void main() {
  test('breathe.v1.patterns fixture', () {
    final patterns = (patternsFromJson(
      _fixture('patterns.v1.json'),
    ) as Ok<List<BreathPattern>>).value;
    expect(patterns.map((p) => p.name), ['Slow 6', '']);
    expect(patterns.map((p) => p.cycleMs), [12000, 14500]);
    // Names (BRE-8) were part of version 1 from the start, so naming needs
    // no version 2: what this build writes is the frozen file, byte for
    // byte in meaning.
    expect(
      [for (final p in patterns) patternToJson(p)],
      _fixture('patterns.v1.json'),
    );
  });

  test('breathe.v1.lengths fixture', () {
    final lengths = (lengthsFromJson(
      _fixture('lengths.v1.json'),
    ) as Ok<Map<String, SessionLength>>).value;
    expect(lengths['box'], const SessionLength.minutes(4));
    expect(lengths['resonant'], const SessionLength.cycles(27));
    expect(lengths, hasLength(3));
  });
}
