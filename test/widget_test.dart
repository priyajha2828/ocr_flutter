// Unit tests for the label parsing / OCR result model logic.
//
// The original template counter test was removed because the app has no
// counter; these tests exercise the pure Dart logic in
// lib/services/label_parser.dart and lib/models/courier_label.dart.

import 'package:flutter_test/flutter_test.dart';

import 'package:tag_reader/models/courier_label.dart';
import 'package:tag_reader/services/label_parser.dart';

const kSampleLabelText = '''
Sender: Ramesh Kumar
Sender Phone: 9876543210
Receiver: Sita Devi
Receiver Address: Kathmandu, Nepal
AWB: 1234567890123
Tracking Number (AWB): 1234567890123
Parcel: Pkg 1
COD: Rs 500
Fragile: handle with care
''';

void main() {
  group('LabelParser.parse with sample text', () {
    late CourierLabel label;

    setUp(() {
      label = LabelParser.parse(kSampleLabelText, <String>[], <ScannedCode>[]);
    });

    test('parses sender and receiver', () {
      expect(label.sender.name, 'Ramesh Kumar');
      expect(label.sender.phones, ['9876543210']);
      expect(label.receiver.name, 'Sita Devi');
      expect(label.receiver.address, 'Kathmandu, Nepal');
    });

    test('extracts tracking numbers', () {
      final tracking = label.groups
          .firstWhere((g) => g.title == 'Tracking' && g.found);
      expect(
        tracking.fields['Tracking Number (AWB)'],
        contains('1234567890123'),
      );
    });

    test('extracts COD amount and payment mode', () {
      final cod = label.groups.firstWhere((g) => g.title == 'COD' && g.found);
      expect(cod.fields['COD Amount'], ['500']);
      expect(cod.fields['Payment Mode'], ['COD']);
    });

    test('extracts fragile handling instructions', () {
      final fragile = label.groups.firstWhere((g) => g.title == 'Fragile' && g.found);
      expect(fragile.fields['Handling'], contains('handle with care'));
    });

    test('coverage reports detected tags', () {
      expect(label.coverage['Sender'], isTrue);
      expect(label.coverage['Receiver'], isTrue);
      expect(label.coverage['Tracking'], isTrue);
      expect(label.coverage['COD'], isTrue);
      expect(label.coverage['Fragile'], isTrue);
      expect(label.coverage['Parcel'], isFalse);
    });
  });

  group('LabelParser.parse with QR codes', () {
    test('decodes QR payload into a tracking number', () {
      final label = LabelParser.parse(
        '',
        <String>[],
        <ScannedCode>[const ScannedCode('qrCode', 'AWB: 123456')],
      );
      final tracking = label.groups
          .firstWhere((g) => g.title == 'Tracking' && g.found);
      expect(
        tracking.fields['Tracking Number (AWB)'],
        contains('123456'),
      );
    });
  });

  group('LabelParser.parse with empty input', () {
    test('returns an empty label', () {
      final label = LabelParser.parse('', <String>[], <ScannedCode>[]);
      expect(label.sender.isEmpty, isTrue);
      expect(label.receiver.isEmpty, isTrue);
      expect(label.groups.every((g) => !g.found), isTrue);
      expect(label.coverage.values.where((v) => v), isEmpty);
    });
  });
}
