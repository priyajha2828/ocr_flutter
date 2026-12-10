import '../models/courier_label.dart';

class LabelFormatter {
  const LabelFormatter._();

  static String toTable(CourierLabel label) {
    final buffer = StringBuffer();
    buffer.writeln('COURIER LABEL DETAILS');

    _writeParty(buffer, 'Sender', label.sender);
    _writeParty(buffer, 'Receiver', label.receiver);

    for (final title in kTagOrder) {
      final group = _group(label, title);
      if (group != null) _writeFields(buffer, title, group.fields);
    }

    for (final group in label.groups) {
      if (group.title == 'Sender' || group.title == 'Receiver') continue;
      if (kTagOrder.contains(group.title)) continue;
      _writeFields(buffer, group.title, group.fields);
    }

    return buffer.toString().trimRight();
  }

  static TagGroup? _group(CourierLabel label, String title) {
    for (final group in label.groups) {
      if (group.title == title && group.found) return group;
    }
    return null;
  }

  static void _writeParty(StringBuffer buffer, String title, Party party) {
    final rows = <MapEntry<String, String>>[
      if (party.name != null && party.name!.isNotEmpty)
        MapEntry('Name', party.name!),
      if (party.phones.isNotEmpty) MapEntry('Phone', party.phones.join(', ')),
      if (party.email != null && party.email!.isNotEmpty)
        MapEntry('Email', party.email!),
      if (party.address.isNotEmpty) MapEntry('Address', party.address),
      if (party.postalCode != null && party.postalCode!.isNotEmpty)
        MapEntry('Postal code', party.postalCode!),
      if (party.gstin != null && party.gstin!.isNotEmpty)
        MapEntry('GSTIN', party.gstin!),
    ];
    _writeSection(buffer, title, rows);
  }

  static void _writeFields(
    StringBuffer buffer,
    String title,
    Map<String, List<String>> fields,
  ) {
    final rows = <MapEntry<String, String>>[
      for (final entry in fields.entries)
        if (entry.value.isNotEmpty)
          MapEntry(entry.key, entry.value.join(', ')),
    ];
    _writeSection(buffer, title, rows);
  }

  static void _writeSection(
    StringBuffer buffer,
    String title,
    List<MapEntry<String, String>> rows,
  ) {
    if (rows.isEmpty) return;

    var width = 0;
    for (final row in rows) {
      if (row.key.length > width) width = row.key.length;
    }

    buffer
      ..writeln()
      ..writeln(title.toUpperCase())
      ..writeln('-' * title.length);
    for (final row in rows) {
      buffer.writeln('${row.key.padRight(width)}  ${row.value}');
    }
  }
}
