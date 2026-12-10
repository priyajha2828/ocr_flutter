import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/scan_bloc.dart';
import '../models/courier_label.dart';
import '../theme/app_theme.dart';
import '../widgets/scan_widgets.dart';

class ScanPage extends StatelessWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Courier Label Scanner'),
        actions: [
          BlocBuilder<ScanBloc, ScanState>(
            builder: (context, state) {
              if (state is! ScanSuccess) return const SizedBox.shrink();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Share',
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () => shareLabel(context, state.label),
                  ),
                  IconButton(
                    tooltip: 'Copy as JSON',
                    icon: const Icon(Icons.copy),
                    onPressed: () => copyToClipboard(
                      context,
                      const JsonEncoder.withIndent('  ')
                          .convert(state.label.toJson()),
                      message: 'JSON copied',
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<ScanBloc, ScanState>(
        listener: (context, state) {
          if (state is ScanFailure) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        builder: (context, state) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              const SourceButtons(),
              const SizedBox(height: 12),
              Expanded(child: _body(state)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(ScanState state) {
    if (state is ScanLoading) {
      return ListView(
        children: [
          LabelPreview(path: state.imagePath, height: 200),
          const SizedBox(height: 32),
          const Center(child: CircularProgressIndicator()),
        ],
      );
    }
    if (state is ScanSuccess) {
      return _ResultView(key: ValueKey(state.imagePath), state: state);
    }
    return const SingleChildScrollView(child: ScanHint());
  }
}

class _ResultView extends StatelessWidget {
  final ScanSuccess state;
  const _ResultView({super.key, required this.state});

  CourierLabel get label => state.label;

  TagGroup? _group(String title) {
    for (final g in label.groups) {
      if (g.title == title) return g;
    }
    return null;
  }

  bool _detected(String tab) {
    switch (tab) {
      case 'Summary':
      case 'Raw text':
        return true;
      case 'Sender':
        return !label.sender.isEmpty;
      case 'Receiver':
        return !label.receiver.isEmpty;
      default:
        return _group(tab)?.found ?? false;
    }
  }

  Widget _tabContent(String tab) {
    switch (tab) {
      case 'Summary':
        return SummaryTab(label: label);
      case 'Sender':
        return PartyTab(
            title: 'Sender', icon: kTabIcons['Sender']!, party: label.sender);
      case 'Receiver':
        return PartyTab(
            title: 'Receiver',
            icon: kTabIcons['Receiver']!,
            party: label.receiver);
      case 'Raw text':
        return RawTextTab(text: label.rawText);
      default:
        return GroupTab(tab: tab, group: _group(tab));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hint = cs.onSurfaceVariant;

    return DefaultTabController(
      length: kResultTabs.length,
      child: Column(
        children: [
          LabelPreview(path: state.imagePath, height: 160),
          const SizedBox(height: 8),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: cs.primary,
            unselectedLabelColor: hint,
            indicatorColor: cs.primary,
            dividerColor: cs.outlineVariant,
            labelStyle: Theme.of(context).textTheme.labelLarge,
            tabs: [
              for (final t in kResultTabs) _buildTab(context, t, hint),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                for (final t in kResultTabs)
                  SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 12, bottom: 24),
                    child: _tabContent(t),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Tab _buildTab(BuildContext context, String t, Color hint) {
    final on = _detected(t);
    final showDot = on && t != 'Summary' && t != 'Raw text';
    return Tab(
      height: 48,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(kTabIcons[t], size: 18, color: on ? null : hint),
          const SizedBox(width: 6),
          Text(t, style: TextStyle(color: on ? null : hint)),
          if (showDot)
            Container(
              margin: const EdgeInsets.only(left: 6),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  color: context.success.success, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}
