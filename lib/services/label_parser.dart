import 'dart:convert';

import '../models/courier_label.dart';

enum _Role { sender, receiver }

class _Header {
  final _Role role;
  final String rest;
  _Header(this.role, this.rest);
}

/// Turns raw OCR text + barcodes into the 12 courier tags.
class LabelParser {
  // ====================== sender / receiver split ======================
  static const _senderKw =
      r'sender|shipper|consignor|ship\s*from|return\s*address|return\s*to|rto|sold\s*by|from';
  static const _receiverKw =
      r'receiver|recipient|consignee|ship\s*to|deliver\s*to|delivery\s*address|customer|bill\s*to|dispatch\s*to|to';
  static const _longKw =
      r'sender|shipper|consignor|ship\s*from|return\s*address|sold\s*by|receiver|recipient|consignee|ship\s*to|deliver\s*to|delivery\s*address|bill\s*to';

  static final _hdrColon = RegExp(
      '^\\s*($_senderKw|$_receiverKw)\\s*(?:name|address|details)?\\s*[:\\-]\\s*(.*)\$',
      caseSensitive: false);
  static final _hdrBare = RegExp(
      '^\\s*($_senderKw|$_receiverKw)\\s*(?:name|address|details)?\\s*\$',
      caseSensitive: false);
  static final _hdrLoose =
  RegExp('^\\s*($_longKw)\\b\\s+(.*)\$', caseSensitive: false);
  static final _senderOnly = RegExp('^($_senderKw)\$', caseSensitive: false);
  static final _notHeader =
  RegExp(r'care|support|service|helpline', caseSensitive: false);

  /// Lines that start a tag field and therefore end an address section.
  static final _metaLine = RegExp(
      r'^\s*(awb|waybill|tracking|order|invoice|inv|weight|wt|cod|date|pcs|pieces|qty|dim|route|sort|hub|gstin|pan|value|declared|ref|service|payment|prepaid|barcode|pick\s*-?\s*up|delivery|instructions?|handling|return|rto|landmark|contents?|description|size|parcel|package|shipment|express|priority|fragile|remarks?|notes?)\b',
      caseSensitive: false);

  /// Newer tag labels. These need a ':' or '#' after the keyword so ordinary
  /// address lines like "Lot 5, Main Road" never end a sender/receiver block.
  static final _metaLine2 = RegExp(
      r'^\s*(?:sku|model|brand|batch|lot|mrp|serial|imei|colou?r|origin|destination|zone|branch|sub\s*-?\s*total|grand\s*total|discount|tax|gst|vat|hs|hsn|sac|iec|eori|commodity|country|insured|insurance|policy|customs|incoterms?|(?:ship(?:ping|ped)?|booking|dispatch|invoice|print|manifest|label)\s*date|booking|po|purchase\s*order|account|manifest|bag|seal|vehicle|helpline|toll\s*free|website|e-?way|customer\s*(?:id|care)|time)\b[^:\n]{0,20}[:#]',
      caseSensitive: false);

  static bool _isMeta(String s) =>
      _metaLine.hasMatch(s) || _metaLine2.hasMatch(s);

  // ====================== common patterns ======================
  static final _phoneRe = RegExp(
      r'(?:\+?977[\s-]?)?9[78]\d{8}|(?:\+?91[\s-]?)?[6-9]\d{9}|\+\d{1,3}[\s-]?\d[\d\s-]{7,12}\d');
  static final _emailRe = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');
  static final _postalRe = RegExp(r'(?<!\d)\d{5,6}(?!\d)');
  static final _gstinRe = RegExp(r'\b\d{2}[A-Z]{5}\d{4}[A-Z]\dZ[A-Z\d]\b');
  static final _panRe = RegExp(r'\b[A-Z]{5}\d{4}[A-Z]\b');
  static final _phoneLabel = RegExp(
      r'\b(ph|phone|mob|mobile|tel|contact|cell)\b\.?\s*(no\.?)?\s*[:\-]?',
      caseSensitive: false);

  // An ID must contain at least one digit so plain words are never captured.
  static const _id = r'((?=[A-Z0-9\-]*\d)[A-Z0-9][A-Z0-9\-]{5,24})';
  static RegExp _r(String p, {bool line = false}) =>
      RegExp(p, caseSensitive: false, multiLine: line);

  // ---- Tracking ----
  static final _rAwb = _r(
      r'(?:AWB|Waybill|Way\s*bill|Tracking|Consignment|Docket|LR)\s*(?:No|Number|ID|#)?\s*[:#\-]?\s*' +
          _id);
  static final _rShip =
  _r(r'Shipment\s*(?:ID|No|Number|#)\s*[:#\-]?\s*' + _id);
  static final _rOrder =
  _r(r'Order\s*(?:No|Number|ID|#)?\s*[:#\-]?\s*((?=[A-Z0-9\-]*\d)[A-Z0-9][A-Z0-9\-]{3,24})');
  static final _rInvoice = _r(
      r'Inv(?:oice)?\s*(?:No|Number|#)?\s*[:#\-]?\s*((?=[A-Z0-9\-/]*\d)[A-Z0-9][A-Z0-9\-/]{2,24})');
  static final _rRef = _r(
      r'(?:Ref(?:erence)?|Customer\s*Ref)\s*(?:No|#)?\s*[:#\-]\s*((?=[A-Z0-9\-/]*\d)[A-Z0-9\-/]{3,24})');

  // ---- Parcel ----
  static final _rParcelId =
  _r(r'(?:Parcel|Package|Pkg|Box|Item)\s*(?:ID|No|Number|#)\s*[:#\-]?\s*' + _id);
  static final _rWeight = _r(
      r'(\d+(?:\.\d+)?)\s*(kgs?|kilograms?|gms?|grams?|g|lbs?)\b');
  static final _rDim = _r(
      r'(\d+(?:\.\d+)?)\s*[x×*]\s*(\d+(?:\.\d+)?)\s*[x×*]\s*(\d+(?:\.\d+)?)\s*(cm|mm|in|inch)?');
  static final _rSize = _r(r'\bSize\s*[:\-]\s*([A-Za-z0-9 .xX×*]{1,20})');
  static final _rPieces =
  _r(r'(?:Pcs|Pieces|Qty|Quantity|No\.?\s*of\s*Pkgs?)\s*[:\-]?\s*(\d{1,4})');
  static final _rDeclared = _r(
      r'(?:Declared\s*Value|Invoice\s*Value|Value)[^\d\n]{0,12}((?:Rs\.?|NPR|INR|₹|\$)?\s*[\d,]+(?:\.\d+)?)');
  static final _rContents = _r(
      r'(?:Contents?|Description|Item\s*Desc(?:ription)?|Goods)\s*[:\-]\s*(.+)');

  // ---- Delivery ----
  static final _rInstr = _r(
      r'^\s*(?:Delivery\s*)?(?:Instructions?|Notes?|Remarks?)\s*[:\-]\s*(.+)',
      line: true);
  static final _rLandmark = _r(r'^\s*Landmark\s*[:\-]\s*(.+)', line: true);
  static final _rEta = _r(
      r'(?:Delivery\s*Date|EDD|ETA|Expected\s*Delivery|Deliver\s*By)\s*[:\-]?\s*([^\n]{3,30})');
  static final _rDeliveryFlags = _r(
      r'\b(office\s*hours|residential|commercial|signature\s*required|call\s*before\s*delivery|open\s*delivery|saturday\s*delivery|leave\s*at\s*door|no\s*contact)\b');

  // ---- Pickup ----
  static final _rPickLoc = _r(
      r'Pick\s*-?\s*up\s*(?:Address|Location|Point|From)\s*[:\-]\s*(.+)');
  static final _rPickContact = _r(
      r'Pick\s*-?\s*up\s*(?:Contact|Person|Name|Phone|Mobile|No\.?)\s*[:\-]\s*(.+)');
  static final _rPickDate =
  _r(r'Pick\s*-?\s*up\s*(?:Date|Time|Slot)\s*[:\-]\s*(.+)');

  // ---- COD ----
  static final _rCod = _r(
      r'(?:COD|Cash\s*on\s*Delivery|Collect\s*Amount|Amount\s*to\s*Collect|Amount\s*Payable)[^\d\n]{0,15}((?:Rs\.?|NPR|INR|₹|\$)?\s*[\d,]+(?:\.\d+)?)');
  static final _rPayMode =
  _r(r'\b(prepaid|cod|cash on delivery|to pay|paid)\b');

  // ---- Return ----
  static final _rReturnId = _r(
      r'(?:Return|RTO|Reverse)\s*(?:Shipment|AWB|Tracking|Docket|Pickup)?\s*(?:ID|No|Number|#)\s*[:#\-]?\s*' +
          _id);
  static final _rReturnType = _r(
      r'\b(return\s*(?:shipment|label|to\s*origin)|rto|reverse\s*(?:pickup|logistics))\b');

  // ---- Express ----
  static final _rLevel = _r(
      r'\b(express|priority|premium|urgent|same\s*day|next\s*day|overnight|economy|standard|surface|air)\b');
  static final _rPriority =
  _r(r'\b(express|priority|premium|urgent|same\s*day|next\s*day|overnight)\b');
  static final _rService =
  _r(r'^\s*Service\s*(?:Type|Code|Level)?\s*[:\-]\s*(.+)', line: true);

  // ---- Fragile / handling ----
  static final _rHandling = _r(
      r'\b(fragile|this\s*side\s*up|handle\s*with\s*care|do\s*not\s*bend|perishable|liquid|keep\s*dry|glass|hazmat|dangerous|keep\s*upright|do\s*not\s*stack)\b');
  static final _rHandlingLine =
  _r(r'^\s*Handling(?:\s*Instructions?)?\s*[:\-]\s*(.+)', line: true);

  // ---- Shared fragments ----
  // Captures only the number; the currency is reported separately.
  static const _amt =
      r'(?:(?:Rs\.?|NPR|INR|USD|EUR|GBP|₹|\$|€)\s*)?([\d,]+(?:\.\d{1,2})?)';
  static const _dateStr =
      r'(\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}|\d{4}-\d{2}-\d{2})';
  static const _refId = r'((?=[A-Z0-9\-/]*\d)[A-Z0-9][A-Z0-9\-/]{2,24})';

  // ---- Billing ----
  static final _rSubtotal = _r(r'Sub\s*-?\s*Total[^\d\n]{0,12}' + _amt);
  static final _rTaxRate = _r(
      r'\b(?:IGST|CGST|SGST|GST|VAT|Tax)\b[^\d\n]{0,8}(\d{1,2}(?:\.\d+)?)\s*%');
  static final _rTaxAmt = _r(
      r'\b(?:IGST|CGST|SGST|GST|VAT|Tax)\b\s*(?:Amount|Amt)\s*[:\-]?\s*' + _amt);
  static final _rShipChg = _r(
      r'(?:Shipping|Freight|Delivery|Handling)\s*(?:Charges?|Fee|Cost)[^\d\n]{0,10}' +
          _amt);
  static final _rDiscount = _r(r'Discount[^\d\n]{0,10}' + _amt);
  static final _rTotal = _r(
      r'(?:Grand\s*Total|Total\s*(?:Amount|Payable|Value|Price)|Net\s*(?:Amount|Payable)|Invoice\s*Total)[^\d\n]{0,12}' +
          _amt);
  static final _rHsn = _r(r'\b(?:HSN|SAC)\s*(?:Code|No)?\s*[:\-]?\s*(\d{4,8})\b');
  static final _rCurrency = RegExp(
      r'(?<![A-Za-z])(USD|EUR|GBP|INR|NPR|AUD|CAD|AED|CNY|JPY|Rs\.?|RS\.?|₹|\$|€|£)(?![A-Za-z])');

  // ---- Customs (international) ----
  static final _rHsCode =
  _r(r'\bHS\s*(?:Code|No)\s*[:\-]?\s*(\d[\d. ]{3,12}\d)');
  static final _rOriginCountry = _r(
      r'(?:Country\s*of\s*Origin|Made\s*in)\s*[:\-]?\s*([A-Za-z][A-Za-z ]{2,24})');
  static final _rDestCountry = _r(r'Destination\s*Country\s*[:\-]\s*(.+)');
  static final _rCustomsValue = _r(r'Customs\s*Value[^\d\n]{0,10}' + _amt);
  static final _rIncoterm =
  RegExp(r'\b(DDP|DAP|DDU|EXW|FOB|CIF|CIP|CPT|FCA|FAS|CFR)\b');
  static final _rIec = _r(r'\bIEC\s*(?:Code|No)?\s*[:\-]?\s*(\d{10})\b');
  static final _rEori =
  _r(r'\bEORI\s*(?:No)?\s*[:\-]?\s*([A-Z]{2}[A-Z0-9]{8,15})\b');
  static final _rCommodity = _r(
      r'(?:Commodity|Goods\s*Description|Nature\s*of\s*Goods)\s*[:\-]\s*(.+)');

  // ---- Product ----
  static final _rSku = _r(r'\bSKU\s*[:#\-]?\s*([A-Z0-9][A-Z0-9\-_/]{2,24})');
  static final _rModel =
  _r(r'\bModel\s*(?:No|Number)?\s*[:#\-]\s*([A-Z0-9][A-Z0-9\-_/ ]{1,24})');
  static final _rBrand = _r(r'\bBrand\s*[:\-]\s*(.+)');
  static final _rBatch =
  _r(r'\b(?:Batch|Lot)\s*(?:No|Number|#)?\s*[:#\-]\s*([A-Z0-9\-/]{2,20})');
  static final _rMrp = _r(r'\bMRP[^\d\n]{0,10}' + _amt);
  static final _rSerial = _r(
      r'\b(?:Serial|S/N)\s*(?:No|Number|#)?\s*[:#\-]?\s*((?=[A-Z0-9\-]*\d)[A-Z0-9\-]{5,25})');
  static final _rImei = _r(r'\bIMEI\s*[:#\-]?\s*(\d{15})\b');
  static final _rColor = _r(r'\bColou?r\s*[:\-]\s*([A-Za-z][A-Za-z ]{1,20})');
  static final _rMfg = _r(
      r'\b(?:Mfg|Manufactur(?:ing|ed)?)\.?\s*(?:Date)?\s*[:\-]?\s*' + _dateStr);
  static final _rExp = _r(
      r'\b(?:Exp(?:iry)?|Best\s*Before)\.?\s*(?:Date)?\s*[:\-]?\s*' + _dateStr);

  // ---- Route ----
  static final _rOriginPt = _r(
      r'^\s*Origin(?:\s*(?:City|Hub|Station|Centre|Center))?\s*[:\-]\s*(.+)',
      line: true);
  static final _rDestPt = _r(
      r'^\s*Destination(?!\s*Country)(?:\s*(?:City|Hub|Station|Centre|Center))?\s*[:\-]\s*(.+)',
      line: true);
  static final _rSort =
  _r(r'\bSort\s*(?:Code|Bin)?\s*[:\-]\s*([A-Z0-9\-/]{2,15})');
  static final _rRouteCode =
  _r(r'\bRout(?:e|ing)\s*(?:Code|No)?\s*[:\-]\s*([A-Z0-9\-/]{2,15})');
  static final _rHub = _r(r'\bHub\s*(?:Code|Name)?\s*[:\-]\s*([^\n]{2,30})');
  static final _rZone = _r(r'\bZone\s*[:\-]\s*([A-Z0-9\-]{1,10})');
  static final _rBranch = _r(
      r'\b(?:Delivery\s*)?(?:Branch|Centre|Center|Station)\s*[:\-]\s*([^\n]{2,30})');

  // ---- Dates ----
  static final _rDate = _r(
      r'\b(?:\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}|\d{4}-\d{2}-\d{2}|\d{1,2}\s+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?,?\s+\d{2,4})\b');
  static final _rLabelDate = _r(
      r'\b(Ship(?:ping|ped)?|Booking|Dispatch|Order|Invoice|Print|Manifest|Label)\s*(?:Date|Dt)\s*[:\-]?\s*' +
          _dateStr);
  static final _rTime = _r(r'\b(?:[01]?\d|2[0-3]):[0-5]\d(?:\s?[AP]M)?\b');

  // ---- Insurance ----
  static final _rInsValue = _r(
      r'Insur(?:ed|ance)\s*(?:Value|Amount|Sum)[^\d\n]{0,12}' + _amt);
  static final _rPolicy = _r(
      r'\bPolicy\s*(?:No|Number|#)?\s*[:#\-]?\s*((?=[A-Z0-9\-/]*\d)[A-Z0-9][A-Z0-9\-/]{4,24})');
  static final _rInsFlag = _r(
      r'\b(not\s*insured|uninsured|insured|insurance\s*(?:covered|included|required|opted))\b');

  // ---- Contact ----
  static final _rWebsite = _r(r'\b(?:https?://|www\.)[^\s]+');
  static final _rCare = _r(
      r'(?:Customer\s*Care|Helpline|Support|Toll\s*Free|Call\s*Us)[^\d\n+]{0,15}(\+?\d[\d\s\-]{5,16}\d)');

  // ---- Reference ----
  static final _rPo = _r(
      r'\b(?:PO|Purchase\s*Order)\b\s*(?:(?:No|Number)\b\s*[:#\-]?|[:#\-])\s*' +
          _refId);
  static final _rCustId =
  _r(r'\bCustomer\s*(?:ID|No|Code)\s*[:#\-]?\s*' + _refId);
  static final _rAccount = _r(
      r'\b(?:Account|A/C|Acct)\s*(?:No|Number|#)?\s*[:#\-]?\s*((?=[A-Z0-9\-]*\d)[A-Z0-9\-]{5,20})');
  static final _rBooking =
  _r(r'\bBooking\s*(?:ID|No|Number|#)\s*[:#\-]?\s*' + _refId);
  static final _rManifest =
  _r(r'\bManifest\s*(?:ID|No|Number|#)\s*[:#\-]?\s*' + _refId);
  static final _rBag = _r(r'\bBag\s*(?:ID|No|Number|#)\s*[:#\-]?\s*' + _refId);
  static final _rSeal = _r(r'\bSeal\s*(?:ID|No|Number|#)\s*[:#\-]?\s*' + _refId);
  static final _rEway =
  _r(r'\bE-?Way\s*Bill\s*(?:No|Number)?\s*[:#\-]?\s*(\d{12})\b');
  static final _rVehicle =
  _r(r'\bVehicle\s*(?:No|Number|#)?\s*[:#\-]\s*([A-Z0-9][A-Z0-9\- ]{3,14})');

  static const _carriers = <String, String>{
    'dhl': 'DHL',
    'fedex': 'FedEx',
    'ups': 'UPS',
    'aramex': 'Aramex',
    'tnt': 'TNT',
    'delhivery': 'Delhivery',
    'bluedart': 'Blue Dart',
    'blue dart': 'Blue Dart',
    'dtdc': 'DTDC',
    'ecom express': 'Ecom Express',
    'xpressbees': 'XpressBees',
    'shadowfax': 'Shadowfax',
    'ekart': 'Ekart',
    'india post': 'India Post',
    'speed post': 'Speed Post',
    'nepal can move': 'Nepal Can Move',
    'ncm': 'NCM',
    'pathao': 'Pathao',
    'daraz': 'Daraz',
    'royal express': 'Royal Express',
    'sf express': 'SF Express',
    'china post': 'China Post',
    'usps': 'USPS',
    'royal mail': 'Royal Mail',
  };

  // ====================== public API ======================
  static CourierLabel parse(
      String raw, List<String> blocks, List<ScannedCode> codes) {
    final lines = raw
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final sections = <_Role, List<String>>{
      _Role.sender: [],
      _Role.receiver: [],
    };

    _Role? current;
    for (final line in lines) {
      final h = _header(line);
      if (h != null) {
        current = h.role;
        if (h.rest.isNotEmpty) sections[current]!.add(h.rest);
        continue;
      }
      if (_isMeta(line)) {
        current = null;
        continue;
      }
      if (current != null) sections[current]!.add(line);
    }

    // Fallback: first address block = sender, second = receiver.
    if (sections[_Role.sender]!.isEmpty || sections[_Role.receiver]!.isEmpty) {
      final addr = blocks
          .where((b) =>
      _postalRe.hasMatch(b.replaceAll(_phoneRe, '')) &&
          !_isMeta(b))
          .toList();
      if (addr.length >= 2) {
        if (sections[_Role.sender]!.isEmpty) {
          sections[_Role.sender] = _splitLines(addr[0]);
        }
        if (sections[_Role.receiver]!.isEmpty) {
          sections[_Role.receiver] = _splitLines(addr[1]);
        }
      } else if (addr.length == 1 && sections[_Role.receiver]!.isEmpty) {
        sections[_Role.receiver] = _splitLines(addr[0]);
      }
    }

    final sender = _party(sections[_Role.sender]!);
    final receiver = _party(sections[_Role.receiver]!);

    return CourierLabel(
      sender: sender,
      receiver: receiver,
      groups: _groups(raw, receiver, codes),
      rawText: raw,
    );
  }

  // ====================== helpers ======================
  static List<String> _splitLines(String s) => s
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  static String _normalise(String kw) => kw.replaceAll(RegExp(r'\s+'), '');

  static _Header? _header(String line) {
    if (_notHeader.hasMatch(line)) return null;
    for (final re in [_hdrColon, _hdrBare, _hdrLoose]) {
      final m = re.firstMatch(line);
      if (m != null) {
        final kw = _normalise(m.group(1)!.toLowerCase());
        final role = _senderOnly.hasMatch(kw) ? _Role.sender : _Role.receiver;
        final rest = m.groupCount >= 2 ? (m.group(2) ?? '').trim() : '';
        return _Header(role, rest);
      }
    }
    return null;
  }

  static Party _party(List<String> lines) {
    final phones = <String>[];
    String? email, postal, gstin, name;
    final addr = <String>[];

    for (final l in lines) {
      var rest = l;

      for (final m in _phoneRe.allMatches(rest)) {
        final p = m.group(0)!.trim();
        if (!phones.contains(p)) phones.add(p);
      }
      rest = rest.replaceAll(_phoneRe, ' ');

      final em = _emailRe.firstMatch(rest);
      if (em != null) {
        email ??= em.group(0);
        rest = rest.replaceAll(_emailRe, ' ');
      }
      final gs = _gstinRe.firstMatch(rest);
      if (gs != null) {
        gstin ??= gs.group(0);
        rest = rest.replaceAll(_gstinRe, ' ');
      }

      rest = rest
          .replaceAll(_phoneLabel, ' ')
          .replaceFirst(RegExp(r'^\s*name\s*[:\-]\s*', caseSensitive: false), '')
          .replaceAll(RegExp(r'^[,\-:\s]+|[,\-:\s]+$'), '')
          .trim();
      if (rest.isEmpty) continue;

      postal ??= _postalRe.firstMatch(rest)?.group(0);

      if (name == null && !rest.contains(RegExp(r'\d'))) {
        name = rest;
      } else {
        addr.add(rest);
      }
    }
    if (name == null && addr.isNotEmpty) name = addr.removeAt(0);

    return Party(
      name: name,
      phones: phones,
      email: email,
      address: addr.join(', '),
      postalCode: postal,
      gstin: gstin,
    );
  }

  static String _cap(String s) {
    final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1).toLowerCase();
  }

  /// Decode QR payloads: JSON, URL (+ query params) or "key:value|key=value".
  static Map<String, String> _decodeQr(String v) {
    final out = <String, String>{};
    try {
      final j = jsonDecode(v);
      if (j is Map) {
        j.forEach((k, val) => out['$k'] = '$val');
        return out;
      }
    } catch (_) {}

    final uri = Uri.tryParse(v);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      out['URL'] = '${uri.scheme}://${uri.host}${uri.path}';
      uri.queryParameters.forEach((k, val) => out[k] = val);
      if (uri.pathSegments.isNotEmpty && uri.pathSegments.last.isNotEmpty) {
        out['Path ID'] = uri.pathSegments.last;
      }
      return out;
    }

    for (final part in v.split(RegExp(r'[|;\n]'))) {
      final i = part.indexOf(RegExp(r'[:=]'));
      if (i > 0) out[part.substring(0, i).trim()] = part.substring(i + 1).trim();
    }
    return out;
  }

  // ====================== tag groups ======================
  static List<TagGroup> _groups(
      String raw, Party receiver, List<ScannedCode> codes) {
    const order = [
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
      'Other',
    ];
    final data = {for (final k in order) k: <String, List<String>>{}};

    void add(String group, String field, String? value) {
      final v = (value ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (v.isEmpty) return;
      final list = data[group]!.putIfAbsent(field, () => []);
      if (!list.any((e) => e.toLowerCase() == v.toLowerCase())) list.add(v);
    }

    void each(RegExp re, void Function(RegExpMatch m) f) {
      for (final m in re.allMatches(raw)) {
        f(m);
      }
    }

    // ---- Return (computed first so we can keep it out of Tracking) ----
    final returnIds = <String>{};
    each(_rReturnId, (m) {
      returnIds.add(m.group(1)!.toUpperCase());
      add('Return', 'Return Shipment ID', m.group(1));
    });
    each(_rReturnType, (m) => add('Return', 'Return Type', _cap(m.group(1)!)));

    // ---- Tracking ----
    each(_rAwb, (m) {
      if (!returnIds.contains(m.group(1)!.toUpperCase())) {
        add('Tracking', 'Tracking Number (AWB)', m.group(1));
      }
    });
    each(_rShip, (m) => add('Tracking', 'Shipment ID', m.group(1)));
    each(_rOrder, (m) => add('Tracking', 'Order ID', m.group(1)));
    each(_rInvoice, (m) => add('Tracking', 'Invoice No', m.group(1)));
    each(_rRef, (m) => add('Tracking', 'Reference No', m.group(1)));
    final lower = raw.toLowerCase();
    _carriers.forEach((k, v) {
      if (lower.contains(k)) add('Tracking', 'Carrier', v);
    });

    // ---- Parcel ----
    each(_rParcelId, (m) => add('Parcel', 'Parcel ID', m.group(1)));
    each(_rWeight,
            (m) => add('Parcel', 'Weight', '${m.group(1)} ${m.group(2)!.toLowerCase()}'));
    each(
        _rDim,
            (m) => add('Parcel', 'Size (L x W x H)',
            '${m.group(1)} x ${m.group(2)} x ${m.group(3)} ${m.group(4) ?? ''}'));
    each(_rSize, (m) => add('Parcel', 'Size', m.group(1)));
    each(_rPieces, (m) => add('Parcel', 'Pieces', m.group(1)));
    each(_rDeclared, (m) => add('Parcel', 'Declared Value', m.group(1)));
    each(_rContents, (m) => add('Parcel', 'Contents', m.group(1)));

    // ---- Delivery ----
    if (!receiver.isEmpty && receiver.address.isNotEmpty) {
      add('Delivery', 'Delivery Address', receiver.address);
    }
    if (receiver.postalCode != null) {
      add('Delivery', 'Postal Code', receiver.postalCode);
    }
    each(_rInstr, (m) => add('Delivery', 'Delivery Instructions', m.group(1)));
    each(_rDeliveryFlags,
            (m) => add('Delivery', 'Delivery Instructions', _cap(m.group(1)!)));
    each(_rLandmark, (m) => add('Delivery', 'Landmark', m.group(1)));
    each(_rEta, (m) => add('Delivery', 'Expected Delivery', m.group(1)));

    // ---- Pickup ----
    each(_rPickLoc, (m) => add('Pickup', 'Pickup Location', m.group(1)));
    each(_rPickContact, (m) => add('Pickup', 'Pickup Contact', m.group(1)));
    each(_rPickDate, (m) => add('Pickup', 'Pickup Time', m.group(1)));

    // ---- COD ----
    each(_rCod, (m) => add('COD', 'COD Amount', m.group(1)));
    each(_rPayMode, (m) => add('COD', 'Payment Mode', m.group(1)!.toUpperCase()));

    // ---- Express ----
    each(_rLevel, (m) => add('Express', 'Service Level', _cap(m.group(1)!)));
    each(_rService, (m) => add('Express', 'Service Type', m.group(1)));
    if (_rPriority.hasMatch(raw)) add('Express', 'Priority Delivery', 'Yes');

    // ---- Fragile ----
    each(_rHandling, (m) => add('Fragile', 'Handling', _cap(m.group(1)!)));
    each(_rHandlingLine, (m) => add('Fragile', 'Handling Instructions', m.group(1)));

    // ---- QR / Barcode ----
    for (final c in codes) {
      if (c.isQr) {
        add('QR', 'Encoded Data', c.value);
        _decodeQr(c.value).forEach((k, v) {
          add('QR', 'Decoded: $k', v);
          final kl = k.toLowerCase();
          if (RegExp(r'awb|track|waybill').hasMatch(kl) &&
              !data['Tracking']!.containsKey('Tracking Number (AWB)')) {
            add('Tracking', 'Tracking Number (AWB)', v);
          }
        });
      } else {
        add('Barcode', 'Shipment Identifier (${c.format})', c.value);
        if (!data['Tracking']!.containsKey('Tracking Number (AWB)') &&
            RegExp(r'^[A-Z0-9]{8,22}$', caseSensitive: false)
                .hasMatch(c.value)) {
          add('Tracking', 'Tracking Number (AWB)', c.value);
        }
      }
    }

    // ---- Billing ----
    each(_rSubtotal, (m) => add('Billing', 'Subtotal', m.group(1)));
    each(_rTaxRate, (m) => add('Billing', 'Tax Rate', '${m.group(1)}%'));
    each(_rTaxAmt, (m) => add('Billing', 'Tax Amount', m.group(1)));
    each(_rShipChg, (m) => add('Billing', 'Shipping Charges', m.group(1)));
    each(_rDiscount, (m) => add('Billing', 'Discount', m.group(1)));
    each(_rTotal, (m) => add('Billing', 'Total Amount', m.group(1)));
    each(_rHsn, (m) => add('Billing', 'HSN / SAC Code', m.group(1)));
    each(_gstinRe, (m) => add('Billing', 'GSTIN', m.group(0)));
    each(_panRe, (m) => add('Billing', 'PAN', m.group(0)));
    each(_rCurrency, (m) => add('Billing', 'Currency', m.group(1)));

    // ---- Customs ----
    each(_rHsCode, (m) => add('Customs', 'HS Code', m.group(1)));
    each(_rOriginCountry, (m) => add('Customs', 'Country of Origin', m.group(1)));
    each(_rDestCountry, (m) => add('Customs', 'Destination Country', m.group(1)));
    each(_rCustomsValue, (m) => add('Customs', 'Customs Value', m.group(1)));
    each(_rIncoterm, (m) => add('Customs', 'Incoterm', m.group(1)));
    each(_rIec, (m) => add('Customs', 'IEC Code', m.group(1)));
    each(_rEori, (m) => add('Customs', 'EORI No', m.group(1)));
    each(_rCommodity, (m) => add('Customs', 'Commodity', m.group(1)));

    // ---- Product ----
    each(_rSku, (m) => add('Product', 'SKU', m.group(1)));
    each(_rModel, (m) => add('Product', 'Model', m.group(1)));
    each(_rBrand, (m) => add('Product', 'Brand', m.group(1)));
    each(_rBatch, (m) => add('Product', 'Batch / Lot', m.group(1)));
    each(_rMrp, (m) => add('Product', 'MRP', m.group(1)));
    each(_rSerial, (m) => add('Product', 'Serial No', m.group(1)));
    each(_rImei, (m) => add('Product', 'IMEI', m.group(1)));
    each(_rColor, (m) => add('Product', 'Color', m.group(1)));
    each(_rMfg, (m) => add('Product', 'Manufacture Date', m.group(1)));
    each(_rExp, (m) => add('Product', 'Expiry Date', m.group(1)));

    // ---- Route ----
    each(_rOriginPt, (m) => add('Route', 'Origin', m.group(1)));
    each(_rDestPt, (m) => add('Route', 'Destination', m.group(1)));
    each(_rRouteCode, (m) => add('Route', 'Route Code', m.group(1)));
    each(_rSort, (m) => add('Route', 'Sort Code', m.group(1)));
    each(_rHub, (m) => add('Route', 'Hub', m.group(1)));
    each(_rZone, (m) => add('Route', 'Zone', m.group(1)));
    each(_rBranch, (m) => add('Route', 'Branch / Centre', m.group(1)));

    // ---- Dates ----
    final seenDates = <String>{};
    each(_rLabelDate, (m) {
      add('Dates', '${_cap(m.group(1)!)} Date', m.group(2));
      seenDates.add(m.group(2)!);
    });
    each(_rDate, (m) {
      final v = m.group(0)!;
      if (!seenDates.contains(v)) add('Dates', 'Date', v);
    });
    each(_rTime, (m) => add('Dates', 'Time', m.group(0)));

    // ---- Insurance ----
    each(_rInsValue, (m) => add('Insurance', 'Insured Value', m.group(1)));
    each(_rPolicy, (m) => add('Insurance', 'Policy No', m.group(1)));
    each(_rInsFlag, (m) => add('Insurance', 'Insurance Status', m.group(1)));

    // ---- Contact ----
    final careNumbers = <String>{};
    each(_rCare, (m) {
      careNumbers.add(m.group(1)!.trim());
      add('Contact', 'Customer Care', m.group(1));
    });
    each(_phoneRe, (m) {
      final v = m.group(0)!.trim();
      if (!careNumbers.contains(v)) add('Contact', 'Phone', v);
    });
    each(_emailRe, (m) => add('Contact', 'Email', m.group(0)));
    each(_rWebsite, (m) => add('Contact', 'Website', m.group(0)));

    // ---- Reference ----
    each(_rPo, (m) => add('Reference', 'PO Number', m.group(1)));
    each(_rCustId, (m) => add('Reference', 'Customer ID', m.group(1)));
    each(_rAccount, (m) => add('Reference', 'Account No', m.group(1)));
    each(_rBooking, (m) => add('Reference', 'Booking ID', m.group(1)));
    each(_rManifest, (m) => add('Reference', 'Manifest No', m.group(1)));
    each(_rBag, (m) => add('Reference', 'Bag No', m.group(1)));
    each(_rSeal, (m) => add('Reference', 'Seal No', m.group(1)));
    each(_rEway, (m) => add('Reference', 'E-Way Bill No', m.group(1)));
    each(_rVehicle, (m) => add('Reference', 'Vehicle No', m.group(1)));

    return [for (final k in order) TagGroup(k, data[k]!)];
  }
}