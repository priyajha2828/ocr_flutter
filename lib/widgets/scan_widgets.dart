import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../bloc/scan_bloc.dart';
import '../../models/courier_label.dart';
import '../../services/label_formatter.dart';
import '../../theme/app_theme.dart';

// =====================================================================
// Constants
// =====================================================================

/// Result tabs, in display order (14 tabs).
const kResultTabs = <String>[
  'Summary',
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
  'Raw text',
];

const kTabIcons = <String, IconData>{
  'Summary': Icons.dashboard_outlined,
  'Sender': Icons.outbox,
  'Receiver': Icons.move_to_inbox,
  'Tracking': Icons.local_shipping_outlined,
  'Parcel': Icons.inventory_2_outlined,
  'Delivery': Icons.home_outlined,
  'Pickup': Icons.pin_drop_outlined,
  'COD': Icons.payments_outlined,
  'Return': Icons.assignment_return_outlined,
  'Express': Icons.bolt,
  'Fragile': Icons.warning_amber,
  'QR': Icons.qr_code_2,
  'Barcode': Icons.view_week_outlined,
  'Billing': Icons.receipt_long_outlined,
  'Customs': Icons.public,
  'Product': Icons.category_outlined,
  'Route': Icons.alt_route,
  'Dates': Icons.event_outlined,
  'Insurance': Icons.verified_user_outlined,
  'Contact': Icons.contact_phone_outlined,
  'Reference': Icons.tag,
  'Raw text': Icons.notes,
  'Other': Icons.sell_outlined,
};

// =====================================================================
// Helpers
// =====================================================================
/// Copies [text]. Long text (like the JSON) shows a short message instead of
/// echoing the whole content in the snackbar.
void copyToClipboard(BuildContext context, String text, {String? message}) {
  Clipboard.setData(ClipboardData(text: text));
  final msg = message ??
      (text.length > 40 ? 'Copied to clipboard' : 'Copied $text');
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

/// Opens the system share sheet with the label as an organised, table-style text.
Future<void> shareLabel(BuildContext context, CourierLabel label) async {
  final text = LabelFormatter.toTable(label);

  String? awb;
  for (final g in label.groups) {
    if (g.title == 'Tracking') {
      final v = g.fields['Tracking Number (AWB)'];
      if (v != null && v.isNotEmpty) awb = v.first;
    }
  }

  // needed on iPad so the share popover knows where to appear
  final box = context.findRenderObject() as RenderBox?;
  await Share.share(
    text,
    subject: awb == null ? 'Courier label details' : 'Courier label - $awb',
    sharePositionOrigin:
    box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  );
}

// =====================================================================
// Top-level page pieces
// =====================================================================

/// Camera + Gallery buttons (equal width).
class SourceButtons extends StatelessWidget {
  const SourceButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: () => context
                .read<ScanBloc>()
                .add(const ScanRequested(ImageSource.camera)),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Camera'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context
                .read<ScanBloc>()
                .add(const ScanRequested(ImageSource.gallery)),
            icon: const Icon(Icons.photo_outlined),
            label: const Text('Gallery'),
          ),
        ),
      ],
    );
  }
}

/// Empty-state hint.
class ScanHint extends StatelessWidget {
  const ScanHint({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl + AppSpacing.lg),
      child: Column(
        children: [
          Icon(Icons.qr_code_scanner, size: 96, color: cs.primary),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Take or choose a photo of a courier label.\n'
                'Sender, Receiver, Tracking, Parcel, Delivery, Pickup, COD, '
                'Return, Express, Fragile, QR, Barcode, Billing, Customs, Product, '
                'Route, Dates, Insurance, Contact and Reference tags are extracted.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Rounded label photo preview.
class LabelPreview extends StatelessWidget {
  final String path;
  final double height;
  const LabelPreview({super.key, required this.path, required this.height});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: Image.file(
      File(path),
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
    ),
  );
}

// =====================================================================
// Tab contents
// =====================================================================

/// "Tags detected: x / 12" + chips that jump to the matching tab.
class SummaryTab extends StatelessWidget {
  final CourierLabel label;
  const SummaryTab({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final cov = label.coverage;
    final found = cov.values.where((v) => v).length;
    final controller = DefaultTabController.of(context);
    final other = label.groups.where((g) => g.title == 'Other' && g.found);
    final ok = context.success;
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        SectionCard(
          title: 'Tags detected: $found / ${cov.length}',
          icon: Icons.dashboard_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: cov.isEmpty ? 0 : found / cov.length,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final e in cov.entries)
                    ActionChip(
                      backgroundColor:
                      e.value ? ok.container : cs.surfaceContainerLowest,
                      avatar: Icon(
                        e.value
                            ? Icons.check_circle
                            : Icons.remove_circle_outline,
                        size: 18,
                        color: e.value ? ok.success : cs.onSurfaceVariant,
                      ),
                      label: Text(
                        e.key,
                        style: TextStyle(
                          color: e.value ? ok.onContainer : cs.onSurfaceVariant,
                        ),
                      ),
                      onPressed: () {
                        final i = kResultTabs.indexOf(e.key);
                        if (i >= 0) controller.animateTo(i);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        for (final g in other)
          SectionCard(
            title: 'Other details',
            icon: kTabIcons['Other']!,
            child: FieldsView(fields: g.fields),
          ),
      ],
    );
  }
}

/// Sender or Receiver details.
class PartyTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final Party party;
  const PartyTab({
    super.key,
    required this.title,
    required this.icon,
    required this.party,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <MapEntry<String, String>>[
      if (party.name != null) MapEntry('Name', party.name!),
      if (party.phones.isNotEmpty) MapEntry('Phone', party.phones.join(', ')),
      if (party.email != null) MapEntry('Email', party.email!),
      if (party.address.isNotEmpty) MapEntry('Address', party.address),
      if (party.postalCode != null) MapEntry('Postal code', party.postalCode!),
      if (party.gstin != null) MapEntry('GSTIN', party.gstin!),
    ];

    return SectionCard(
      title: title,
      icon: icon,
      child: rows.isEmpty
          ? EmptyTag(tag: title)
          : Column(
        children: [
          for (final r in rows) KeyValueRow(label: r.key, value: r.value),
        ],
      ),
    );
  }
}

/// Tab for one tag group (Tracking, Parcel, COD ...).
class GroupTab extends StatelessWidget {
  final String tab;
  final TagGroup? group;
  const GroupTab({super.key, required this.tab, required this.group});

  @override
  Widget build(BuildContext context) {
    final g = group;
    return SectionCard(
      title: '$tab tag',
      icon: kTabIcons[tab] ?? Icons.sell_outlined,
      child: (g == null || !g.found)
          ? EmptyTag(tag: tab)
          : FieldsView(fields: g.fields),
    );
  }
}

/// Raw OCR text tab.
class RawTextTab extends StatelessWidget {
  final String text;
  const RawTextTab({super.key, required this.text});

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Raw OCR text',
    icon: Icons.notes,
    child: SelectableText(
      text,
      style: AppText.mono(context),
    ),
  );
}

// =====================================================================
// Building blocks
// =====================================================================

/// White rounded card with icon + title + divider.
class SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const SectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    color: Theme.of(context).colorScheme.surfaceContainerLowest,
    elevation: 1,
    shadowColor: Colors.black12,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
          ]),
          const Divider(height: 24),
          child,
        ],
      ),
    ),
  );
}

/// "No <tag> info found on this label."
class EmptyTag extends StatelessWidget {
  final String tag;
  const EmptyTag({super.key, required this.tag});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      'No $tag info found on this label.',
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class FieldsView extends StatelessWidget {
  final Map<String, List<String>> fields;
  const FieldsView({super.key, required this.fields});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in fields.entries) ...[
          Text(
            e.key,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          for (final v in e.value)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Row(
                children: [
                  Expanded(child: SelectableText(v)),
                  IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () => copyToClipboard(context, v),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}


/// One "label: value" row with a copy icon.
class KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  const KeyValueRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(label,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
        Expanded(child: SelectableText(value)),
        InkWell(
          onTap: () => copyToClipboard(context, value),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.copy, size: 18),
          ),
        ),
      ],
    ),
  );
}