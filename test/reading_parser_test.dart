import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:tension/ocr/ocr_types.dart';
import 'package:tension/ocr/reading_parser.dart';

/// Shorthand for an OCR element with an LTRB box (image pixels, 1153x2048).
OcrElement e(String text, double l, double t, double r, double b) =>
    OcrElement(text: text, box: Rect.fromLTRB(l, t, r, b));

const high = OcrConfidence.high;
const partial = OcrConfidence.partial;
const none = OcrConfidence.none;

OcrResult res(int? s, int? d, int? p, OcrConfidence c) =>
    OcrResult(systolic: s, diastolic: d, pulse: p, confidence: c);

/// Noise common to every photo of the Omron monitor (positions vary a bit
/// per photo but they are never near the big digits).
List<OcrElement> chrome({double dy = 0}) => [
  e('Intelli', 200, 1325 + dy, 262, 1345 + dy),
  e('sense', 200, 1347 + dy, 258, 1365 + dy),
  e('1', 120, 1705 + dy, 150, 1735 + dy), // user slider
  e('START', 600, 1680 + dy, 735, 1720 + dy),
  e('STOP', 610, 1750 + dy, 720, 1790 + dy),
];

// Photo 48cded7d: 110 / 74 / 78. ML Kit splits "110" into "1" + "10" because
// of the wide gap after the seven-segment "1", and reads "78" as "7B".
final photo110 = [
  e('OMRON', 370, 525, 640, 585),
  e('1', 205, 670, 235, 715), // user icon
  e('SYS', 185, 745, 272, 785),
  e('mmHg', 183, 792, 268, 815),
  e('1', 355, 755, 388, 905),
  e('10', 470, 755, 620, 910),
  e('DIA', 175, 940, 260, 980),
  e('mmHg', 173, 990, 260, 1015),
  e('74', 400, 955, 610, 1080),
  e('PULSE', 162, 1140, 272, 1170),
  e('/min', 210, 1178, 272, 1200),
  e('OK', 335, 1215, 380, 1255),
  e('7B', 450, 1150, 610, 1265),
  ...chrome(),
];

// Photo c3071729: 123 / 89 / 66, with the "SYS DIA" indicator box to the
// right of the systolic value; "89" misread as "B9" and "66" as "G6".
final photo123 = [
  e('OMRON', 350, 355, 710, 420),
  e('1', 165, 590, 200, 625),
  e('SYS', 145, 668, 255, 718),
  e('mmHg', 147, 730, 250, 760),
  e('123', 360, 660, 700, 865),
  e('SYS', 768, 670, 828, 695),
  e('DIA', 768, 697, 828, 722),
  e('DIA', 147, 918, 255, 970),
  e('mmHg', 148, 985, 255, 1012),
  e('B9', 430, 912, 700, 1120),
  e('PULSE', 148, 1172, 288, 1205),
  e('/min', 210, 1215, 290, 1240),
  e('0K', 358, 1260, 415, 1305),
  e('G6', 505, 1165, 700, 1315),
  ...chrome(dy: 80),
];

// Photo d9f4d986: 136 / 91 / 73. "136" read as "l36", "91" split in two
// elements ("9" and "1" are far apart), label read as "DlA".
final photo136a = [
  e('OMRON', 360, 265, 720, 350),
  e('1', 140, 455, 185, 520),
  e('SYS', 118, 565, 238, 615),
  e('mmHg', 115, 627, 232, 660),
  e('l36', 350, 580, 700, 800),
  e('SYS', 765, 612, 822, 635),
  e('DIA', 765, 640, 822, 663),
  e('DlA', 110, 830, 228, 880),
  e('mmHg', 108, 895, 226, 925),
  e('9', 415, 840, 535, 1050),
  e('1', 655, 840, 690, 1055),
  e('PULSE', 105, 1095, 250, 1130),
  e('/min', 145, 1140, 250, 1170),
  e('OK', 325, 1185, 410, 1245),
  e('73', 485, 1100, 690, 1255),
  ...chrome(dy: 20),
];

// Photo eb369110: 136 / 94 / 73, with the "-:--" clock, the indicator box
// returned as a single two-line element, and "PUL5E" / "5YS" misreads.
final photo136b = [
  e('OMRON', 410, 410, 700, 470),
  e('-:--', 565, 590, 685, 622),
  e('1', 235, 565, 275, 620),
  e('5YS', 228, 655, 320, 695),
  e('mmHg', 228, 705, 318, 732),
  e('136', 410, 662, 690, 830),
  e('SYS\nDIA', 738, 675, 790, 715),
  e('DIA', 225, 865, 318, 905),
  e('mmHg', 225, 912, 318, 940),
  e('94', 470, 865, 690, 1035),
  e('PUL5E', 222, 1070, 340, 1100),
  e('/min', 280, 1108, 342, 1132),
  e('OK', 398, 1135, 445, 1190),
  e('73', 525, 1070, 690, 1195),
  ...chrome(dy: -60),
];

void main() {
  group('sample photos', () {
    test('110/74/78', () {
      expect(parseReading(photo110), res(110, 74, 78, high));
    });
    test('123/89/66', () {
      expect(parseReading(photo123), res(123, 89, 66, high));
    });
    test('136/91/73', () {
      expect(parseReading(photo136a), res(136, 91, 73, high));
    });
    test('136/94/73', () {
      expect(parseReading(photo136b), res(136, 94, 73, high));
    });
    test('element order does not matter', () {
      expect(parseReading(photo110.reversed.toList()), res(110, 74, 78, high));
    });
  });

  group('normalizeDigits', () {
    test('seven-segment confusables', () {
      expect(normalizeDigits('1l0'), '110');
      expect(normalizeDigits('B9'), '89');
      expect(normalizeDigits('7B'), '78');
      expect(normalizeDigits('l36'), '136');
      expect(normalizeDigits('OD'), '00');
      expect(normalizeDigits('|!i'), '111');
      expect(normalizeDigits('Zz'), '22');
      expect(normalizeDigits('Ss'), '55');
      expect(normalizeDigits('Gb'), '66');
      expect(normalizeDigits('T'), '7');
      expect(normalizeDigits('gq'), '99');
    });
    test('spaces and edge punctuation', () {
      expect(normalizeDigits('1 10'), '110');
      expect(normalizeDigits('74.'), '74');
      expect(normalizeDigits("'78"), '78');
    });
    test('rejects words and long numbers', () {
      expect(normalizeDigits('OMRON'), isNull);
      expect(normalizeDigits('OK'), isNull);
      expect(normalizeDigits('mmHg'), isNull);
      expect(normalizeDigits('/min'), isNull);
      expect(normalizeDigits('STOP'), isNull);
      expect(normalizeDigits('-:--'), isNull);
      expect(normalizeDigits('1234'), isNull);
      expect(normalizeDigits(''), isNull);
    });
  });

  group('labels', () {
    test('fuzzy labels SY5 / D1A / PULSE/min in one element', () {
      final r = parseReading([
        e('SY5', 100, 100, 200, 140),
        e('120', 300, 90, 600, 290),
        e('D1A', 100, 340, 200, 380),
        e('80', 380, 330, 600, 520),
        e('PULSE/min', 100, 560, 240, 600),
        e('60', 380, 560, 600, 700),
      ]);
      expect(r, res(120, 80, 60, high));
    });

    test('label and number in a single element', () {
      final r = parseReading([
        e('SYS 1 10', 100, 100, 600, 280),
        e('DIA 74', 100, 320, 600, 480),
        e('PULSE 78', 100, 520, 600, 660),
      ]);
      expect(r, res(110, 74, 78, high));
    });

    test('number left of its label is ignored for that label', () {
      // Only the indicator "SYS DIA" box (right of the digits) has labels.
      final r = parseReading([
        e('136', 410, 662, 690, 830),
        e('SYS', 738, 675, 790, 695),
        e('DIA', 738, 695, 790, 715),
        e('94', 470, 865, 690, 1035),
        e('73', 525, 1070, 690, 1195),
      ]);
      expect(r, res(136, 94, 73, partial));
    });
  });

  group('layout fallback', () {
    test('no labels at all -> values by vertical order, partial', () {
      final r = parseReading([
        e('OMRON', 370, 525, 640, 585),
        e('1', 205, 670, 235, 715),
        e('74', 400, 955, 610, 1080),
        e('1l0', 355, 755, 620, 910),
        e('mmHg', 183, 792, 268, 815),
        e('78', 450, 1150, 610, 1265),
        e('OK', 335, 1215, 380, 1255),
      ]);
      expect(r, res(110, 74, 78, partial));
    });

    test('tiny numbers are discarded (< 40% of tallest)', () {
      final r = parseReading([
        e('12', 100, 50, 130, 80), // small printed text
        e('120', 300, 100, 600, 300),
        e('80', 380, 340, 600, 520),
        e('60', 380, 560, 600, 700),
      ]);
      expect(r, res(120, 80, 60, partial));
    });

    test('one missing label is filled by layout, partial', () {
      final r = parseReading([
        e('SYS', 185, 745, 272, 785),
        e('110', 355, 755, 620, 910),
        e('DIA', 175, 940, 260, 980),
        e('74', 400, 955, 610, 1080),
        e('78', 450, 1150, 610, 1265),
      ]);
      expect(r, res(110, 74, 78, partial));
    });

    test('several lines in one element', () {
      final r = parseReading([e('136\n94\n73', 400, 650, 700, 1200)]);
      expect(r, res(136, 94, 73, partial));
    });

    test('only two numbers -> SYS and DIA', () {
      final r = parseReading([
        e('130', 300, 100, 600, 300),
        e('85', 380, 340, 600, 520),
      ]);
      expect(r, res(130, 85, null, partial));
    });
  });

  group('merging split digits', () {
    test('three single digits on one line', () {
      final r = parseReading([
        e('SYS', 100, 100, 200, 140),
        e('1', 300, 90, 330, 290),
        e('4', 380, 90, 480, 290),
        e('2', 500, 90, 600, 290),
        e('DIA', 100, 340, 200, 380),
        e('8', 380, 330, 480, 520),
        e('8', 500, 330, 600, 520),
        e('PULSE', 100, 560, 240, 600),
        e('6', 380, 560, 480, 700),
        e('5', 500, 560, 600, 700),
      ]);
      expect(r, res(142, 88, 65, high));
    });

    test('does not merge into four digits nor across lines', () {
      final r = parseReading([
        e('SYS', 100, 100, 200, 140),
        e('120', 300, 90, 600, 290),
        e('8', 620, 90, 700, 290), // would make "1208"
        e('DIA', 100, 340, 200, 380),
        e('80', 380, 330, 600, 520),
        e('PULSE', 100, 560, 240, 600),
        e('60', 380, 560, 600, 700),
      ]);
      expect(r, res(120, 80, 60, high));
    });

    test('OK badge is not merged into the pulse', () {
      final r = parseReading([
        e('SYS', 185, 745, 272, 785),
        e('110', 355, 755, 620, 910),
        e('DIA', 175, 940, 260, 980),
        e('74', 400, 955, 610, 1080),
        e('PULSE', 162, 1140, 272, 1170),
        e('O', 335, 1215, 380, 1255),
        e('78', 450, 1150, 610, 1265),
      ]);
      expect(r, res(110, 74, 78, high));
    });
  });

  group('plausibility', () {
    test('implausible systolic is dropped', () {
      final r = parseReading([
        e('SYS', 100, 100, 200, 140),
        e('320', 300, 90, 600, 290),
        e('DIA', 100, 340, 200, 380),
        e('80', 380, 330, 600, 520),
        e('PULSE', 100, 560, 240, 600),
        e('60', 380, 560, 600, 700),
      ]);
      expect(r, res(null, 80, 60, partial));
    });

    test('implausible pulse is dropped', () {
      final r = parseReading([
        e('SYS', 100, 100, 200, 140),
        e('120', 300, 90, 600, 290),
        e('DIA', 100, 340, 200, 380),
        e('80', 380, 330, 600, 520),
        e('PULSE', 100, 560, 240, 600),
        e('17', 380, 560, 600, 700),
      ]);
      expect(r, res(120, 80, null, partial));
    });

    test('SYS <= DIA drops both', () {
      final r = parseReading([
        e('SYS', 100, 100, 200, 140),
        e('80', 300, 90, 600, 290),
        e('DIA', 100, 340, 200, 380),
        e('90', 380, 330, 600, 520),
        e('PULSE', 100, 560, 240, 600),
        e('70', 380, 560, 600, 700),
      ]);
      expect(r, res(null, null, 70, partial));
    });

    test('all implausible -> none', () {
      final r = parseReading([
        e('999', 300, 90, 600, 290),
        e('10', 380, 330, 600, 520),
      ]);
      expect(r, const OcrResult.empty());
    });
  });

  group('degenerate input', () {
    test('empty', () {
      expect(parseReading(const []), const OcrResult.empty());
    });

    test('noise only', () {
      expect(
        parseReading([
          e('OMRON', 370, 525, 640, 585),
          e('SYS', 185, 745, 272, 785),
          e('mmHg', 183, 792, 268, 815),
          e('/min', 210, 1178, 272, 1200),
          e('OK', 335, 1215, 380, 1255),
          e('-:--', 565, 590, 685, 622),
          e('1', 205, 670, 235, 715),
          e('', 0, 0, 0, 0),
          e('   \n ', 0, 0, 10, 10),
          ...chrome(),
        ]),
        const OcrResult.empty(),
      );
    });
  });
}
