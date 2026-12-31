import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Texts on screen that break a line inside a word ("Breath / e in"): the
/// plain text of every paragraph with a line break between two characters
/// of one word. A break after a space, a hyphen, a slash, a
/// middle dot or a closing bracket (where two pseudo-locale strings meet) is
/// a word boundary. Offstage and clipped-out paragraphs count too, so scroll
/// nothing into view first. The kit's toasts count too: since kit `57db07c`
/// the toast stacks its action when the message has no room.
List<String> midWordBreaks(WidgetTester tester) {
  final found = <String>[];
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.hasSize) continue;
    final text = paragraph.text.toPlainText(includeSemanticsLabels: false);
    double? topOf(int i) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: i + 1),
      );
      return boxes.isEmpty ? null : boxes.first.top;
    }

    final codeUnits = text.codeUnits;
    for (var i = 1; i < codeUnits.length; i++) {
      final before = String.fromCharCode(codeUnits[i - 1]);
      final at = String.fromCharCode(codeUnits[i]);
      if (_boundary.hasMatch(before) || _space.hasMatch(at)) continue;
      // Low surrogates belong to the character before.
      if (codeUnits[i] >= 0xDC00 && codeUnits[i] <= 0xDFFF) continue;
      final a = topOf(i - 1);
      final b = topOf(i);
      if (a != null && b != null && b > a + 0.5) {
        found.add(text);
        break;
      }
    }
  }
  return found;
}

final _space = RegExp(r'\s');
final _boundary = RegExp(r'[\s\-/–—·\]]');
