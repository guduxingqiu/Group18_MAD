import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../models/outbreak_report.dart';

String reporterLabel(BuildContext context, OutbreakReport report) {
  if (report.isAnonymous) return tr(context, 'Anonymous user');
  final name = report.reporterName?.trim();
  return name == null || name.isEmpty || name == report.userId
      ? tr(context, 'Name unavailable')
      : name;
}

class ReportQuery {
  const ReportQuery(
    this.text,
    this.category,
    this.days, [
    this.range,
    this.disease,
  ]);
  final String? disease;
  bool accepts(String? value) => disease == null || disease == value;
  final String text;
  final String? category;
  final int? days;
  final DateTimeRange? range;

  bool matches(String value, DateTime? date, Iterable<String?> fields) {
    if (category != null && category != value) return false;
    if (range case final selected?) {
      final end = selected.end;
      if (date == null ||
          date.isBefore(selected.start) ||
          !date.isBefore(DateTime(end.year, end.month, end.day + 1))) {
        return false;
      }
    }
    if (days != null) {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day - days! + 1);
      if (date == null || date.isBefore(start) || date.isAfter(now)) {
        return false;
      }
    }
    if (text.isEmpty) return true;
    final content = fields.whereType<String>().join(' ').toLowerCase();
    return text.split(RegExp(r'\s+')).every(content.contains);
  }
}

class ReportSearch extends StatefulWidget {
  const ReportSearch({
    super.key,
    required this.all,
    required this.options,
    required this.builder,
    this.diseases = const {},
    this.hint = 'Search reports',
  });
  final String all;
  final Set<String> diseases;
  final String hint;
  final Iterable<String> options;
  final Widget Function(ReportQuery query, Widget toolbar) builder;

  @override
  State<ReportSearch> createState() => _ReportSearchState();
}

class _ReportSearchState extends State<ReportSearch> {
  final _controller = TextEditingController();
  String? _category, _disease;
  int? _days;
  DateTimeRange? _range;
  Future<void> _chooseRange() async {
    final today = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: _range,
      helpText: tr(context, 'Custom range'),
    );
    if (!mounted || range == null) return;
    setState(() {
      _days = null;
      _range = range;
    });
  }

  @override
  void didUpdateWidget(ReportSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.diseases.contains(_disease)) _disease = null;
    if (!widget.options.contains(_category)) _category = null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _menu(String label, List<String> options, ValueChanged<int> select) =>
      LayoutBuilder(
        builder: (context, box) => PopupMenuButton<int>(
          constraints:
              options.first == 'All diseases' &&
                  MediaQuery.sizeOf(context).width < 1024
              ? BoxConstraints.tightFor(width: box.maxWidth)
              : null,
          position: PopupMenuPosition.under,
          tooltip: tr(context, label),
          onSelected: select,
          itemBuilder: (_) => [
            for (final (i, option) in options.indexed)
              CheckedPopupMenuItem(
                value: i,
                checked: option == label,
                child: Tr(option),
              ),
          ],
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: label == options.first
                  ? Theme.of(context).colorScheme.surfaceContainer
                  : Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    tr(context, label),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final options = [widget.all, ...widget.options.toSet()];
    final dates = ['All dates', 'Last 7 days', 'Last 30 days', 'Custom range'];
    final periods = [null, 7, 30];
    final query = ReportQuery(
      _controller.text.trim().toLowerCase(),
      _category,
      _days,
      _range,
      _disease,
    );
    final toolbar = LayoutBuilder(
      builder: (context, box) {
        final search = TextField(
          controller: _controller,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: tr(context, widget.hint),
            fillColor: Theme.of(context).colorScheme.onSurface
                .withValues(alpha: .055),
            prefixIcon: const Icon(Icons.search),
            suffixIcon:
                _controller.text.isEmpty &&
                    _category == null &&
                    _disease == null &&
                    _days == null &&
                    _range == null
                ? null
                : IconButton(
                    tooltip: tr(context, 'Clear filters'),
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      _controller.clear();
                      _disease = null;
                      _category = null;
                      _days = null;
                      _range = null;
                    }),
                  ),
          ),
        );
        final optionsD = ['All diseases', ...widget.diseases];
        final diseaseMenu = _menu(
          _disease ?? 'All diseases',
          optionsD,
          (i) => setState(() => _disease = i == 0 ? null : optionsD[i]),
        );
        final category = _menu(
          _category ?? widget.all,
          options,
          (i) => setState(() => _category = i == 0 ? null : options[i]),
        );
        final fullDisease = box.maxWidth < 670 && widget.all == 'All diseases';
        final filters = Row(
          children: [
            if (!fullDisease) ...[
              Expanded(child: category),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: _menu(
                _range != null ? 'Custom range' : dates[periods.indexOf(_days)],
                dates,
                (i) {
                  if (i == 3) {
                    _chooseRange();
                    return;
                  }
                  setState(() {
                    _days = periods[i];
                    _range = null;
                  });
                },
              ),
            ),
          ],
        );
        return box.maxWidth >= 670
            ? Row(
                children: [
                  Expanded(child: search),
                  const SizedBox(width: 16),
                  if (widget.diseases.isNotEmpty) ...[
                    SizedBox(width: 160, child: diseaseMenu),
                    const SizedBox(width: 8),
                  ],
                  SizedBox(width: 320, child: filters),
                ],
              )
            : Column(
                children: [
                  search,
                  const SizedBox(height: 10),
                  filters,
                  if (fullDisease) ...[const SizedBox(height: 6), category],
                  if (widget.diseases.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    diseaseMenu,
                  ],
                ],
              );
      },
    );
    return widget.builder(
      query,
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            toolbar,
            if (_range case final range?)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _chooseRange,
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    '${MaterialLocalizations.of(context).formatShortDate(range.start)} – ${MaterialLocalizations.of(context).formatShortDate(range.end)}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
