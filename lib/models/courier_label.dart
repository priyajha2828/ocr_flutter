import 'package:equatable/equatable.dart';

/// The tag names the app reports (20 tags), in display order.
const kTagOrder = <String>[
  'Sender',
  'Receiver',
  'Tracking',
  'Parcel',
  'Delivery',
  'Pickup',
  'COD',
  'Return',
  'Express',
  'Fragile',
  'QR',
  'Barcode',
  'Billing',
  'Customs',
  'Product',
  'Route',
  'Dates',
  'Insurance',
  'Contact',
  'Reference',
];

class ScannedCode extends Equatable {
  final String format; // qrCode, code128, ...
  final String value;
  const ScannedCode(this.format, this.value);

  bool get isQr => format.toLowerCase().contains('qr');

  @override
  List<Object?> get props => [format, value];
}

class Party extends Equatable {
  final String? name;
  final List<String> phones;
  final String? email;
  final String address;
  final String? postalCode;
  final String? gstin;

  const Party({
    this.name,
    this.phones = const [],
    this.email,
    this.address = '',
    this.postalCode,
    this.gstin,
  });

  bool get isEmpty =>
      name == null && phones.isEmpty && email == null && address.isEmpty;

  Map<String, dynamic> toJson() => {
    'name': name,
    'phones': phones,
    'email': email,
    'address': address,
    'postalCode': postalCode,
    'gstin': gstin,
  };

  @override
  List<Object?> get props => [name, phones, email, address, postalCode, gstin];
}

/// One tag (Tracking, Parcel, COD ...) with its extracted fields.
class TagGroup extends Equatable {
  final String title;
  final Map<String, List<String>> fields;
  const TagGroup(this.title, this.fields);

  bool get found => fields.isNotEmpty;

  @override
  List<Object?> get props => [title, fields];
}

class CourierLabel extends Equatable {
  final Party sender;
  final Party receiver;

  /// Tracking, Parcel, Delivery, Pickup, COD, Return, Express, Fragile, QR,
  /// Barcode (+ "Other" for dates, GSTIN, PAN ...).
  final List<TagGroup> groups;
  final String rawText;

  const CourierLabel({
    required this.sender,
    required this.receiver,
    required this.groups,
    required this.rawText,
  });

  /// Which of the tags were detected on this label.
  Map<String, bool> get coverage => {
    'Sender': !sender.isEmpty,
    'Receiver': !receiver.isEmpty,
    for (final g in groups)
      if (kTagOrder.contains(g.title)) g.title: g.found,
  };

  Map<String, dynamic> toJson() => {
    'sender': sender.toJson(),
    'receiver': receiver.toJson(),
    for (final g in groups)
      if (g.found) g.title.toLowerCase(): g.fields,
  };

  @override
  List<Object?> get props => [sender, receiver, groups, rawText];
}