import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/enums.dart';
import '../../models/finding.dart';
import '../../models/investigation.dart';
import '../../models/source_progress.dart';
import '../../data/repositories/investigation_provider.dart';
import '../../data/repositories/id_utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/finding_card.dart';
import '../widgets/profile_summary.dart';
import '../widgets/status_chip.dart';

class InvestigationDetailScreen extends StatefulWidget {
  const InvestigationDetailScreen({
    required this.investigationId,
    super.key,
  });

  final String investigationId;

  @override
  State<InvestigationDetailScreen> createState() =>
      _InvestigationDetailScreenState();
}

class _InvestigationDetailScreenState
    extends State<InvestigationDetailScreen> {
  String? _sourceFilter;

  int _sourcePriority(String sourceName) {
    if (sourceName == 'Wikipedia' || sourceName == 'Wikidata') return 0;
    if (sourceName == 'Social Profiles') return 2;
    return 1;
  }

  void _sortFindings(List<Finding> findings) {
    findings.sort((Finding a, Finding b) {
      if (a.reviewStatus == FindingReviewStatus.accepted &&
          b.reviewStatus != FindingReviewStatus.accepted) {
        return -1;
      }
      if (a.reviewStatus != FindingReviewStatus.accepted &&
          b.reviewStatus == FindingReviewStatus.accepted) {
        return 1;
      }
      final int pa = _sourcePriority(a.sourceName);
      final int pb = _sourcePriority(b.sourceName);
      if (pa != pb) return pa.compareTo(pb);
      return a.collectedAt.compareTo(b.collectedAt);
    });
  }

  Future<void> _editField(String label, String currentValue,
      Future<void> Function(String) onSave, {bool requireNonEmpty = false}) async {
    final TextEditingController controller =
        TextEditingController(text: currentValue);
    final FocusNode focusNode = FocusNode();
    final String? result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: controller,
          focusNode: focusNode,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(labelText: label),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              focusNode.unfocus();
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              focusNode.unfocus();
              final String value = controller.text.trim();
              if (requireNonEmpty && value.isEmpty) return;
              Navigator.pop(context, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    focusNode.dispose();
    controller.dispose();
    if (result != null && mounted) {
      await onSave(result);
    }
  }

  Future<void> _review(
    Finding finding,
    FindingReviewStatus status,
  ) async {
    if (status == FindingReviewStatus.rejected) {
      await context.read<InvestigationProvider>().reviewFinding(
            finding,
            reviewStatus: status,
            confidence: finding.confidence,
            note: finding.note,
          );
      return;
    }

    ConfidenceLevel confidence = ConfidenceLevel.confirmed;
    final TextEditingController note =
        TextEditingController(text: finding.note);
    final FocusNode noteFocus = FocusNode();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialogState) =>
            AlertDialog(
          title: const Text('Accept finding'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(finding.label,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(finding.value),
                const SizedBox(height: 18),
                DropdownButtonFormField<ConfidenceLevel>(
                  initialValue: confidence,
                  decoration: const InputDecoration(labelText: 'Confidence'),
                  items: ConfidenceLevel.values
                      .map((ConfidenceLevel item) => DropdownMenuItem(
                            value: item,
                            child: Text(item.label),
                          ))
                      .toList(),
                  onChanged: (ConfidenceLevel? value) {
                    if (value != null) {
                      setDialogState(() => confidence = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  focusNode: noteFocus,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Review note',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Accepting a finding does not automatically prove the identity.',
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                noteFocus.unfocus();
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                noteFocus.unfocus();
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Accept'),
            ),
          ],
        ),
      ),
    );
    noteFocus.dispose();
    final String noteText = note.text.trim();
    note.dispose();
    if (confirmed != true || !mounted) return;
    await context.read<InvestigationProvider>().reviewFinding(
          finding,
          reviewStatus: status,
          confidence: confidence,
          note: noteText,
        );
  }

  Future<void> _addManualFinding(Investigation investigation) async {
    final _ManualFindingResult? result = await showModalBottomSheet<_ManualFindingResult>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => _ManualFindingForm(),
    );
    if (result == null || !mounted) return;
    final Finding finding = Finding(
      id: IdUtils.create('manual'),
      investigationId: investigation.id,
      category: result.category.isEmpty ? 'Manual' : result.category,
      label: result.label,
      value: result.value,
      sourceName: 'Manual entry',
      sourceUrl: result.sourceUrl,
      confidence: result.confidence,
      reviewStatus: FindingReviewStatus.pending,
      note: result.note,
      collectedAt: DateTime.now(),
    );
    await context.read<InvestigationProvider>().addFinding(finding);
  }

  Future<void> _editProfileField(
    InvestigationProvider provider,
    Investigation investigation,
    String label,
    String currentValue,
  ) async {
    final TextEditingController controller =
        TextEditingController(text: currentValue);
    final FocusNode focusNode = FocusNode();
    final String? result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: controller,
          focusNode: focusNode,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(labelText: label),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              focusNode.unfocus();
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              focusNode.unfocus();
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    focusNode.dispose();
    controller.dispose();
    if (result != null && mounted) {
      final Map<String, String> overrides =
          Map<String, String>.from(investigation.customProfile ?? <String, String>{});
      if (result.isEmpty) {
        overrides.remove(label);
      } else {
        overrides[label] = result;
      }
      await provider.updateInvestigation(
        investigation.copyWith(customProfile: overrides),
      );
    }
  }

  Future<void> _addProfileField(
    InvestigationProvider provider,
    Investigation investigation,
  ) async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController valueCtrl = TextEditingController();
    final FocusNode nameFocus = FocusNode();
    final FocusNode valueFocus = FocusNode();
    final String? result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Add custom field'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: nameCtrl,
              focusNode: nameFocus,
              decoration: const InputDecoration(labelText: 'Field name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valueCtrl,
              focusNode: valueFocus,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Value'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              nameFocus.unfocus();
              valueFocus.unfocus();
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              nameFocus.unfocus();
              valueFocus.unfocus();
              Navigator.pop(context, 'save');
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    nameFocus.dispose();
    valueFocus.dispose();
    final String name = nameCtrl.text.trim();
    final String value = valueCtrl.text.trim();
    nameCtrl.dispose();
    valueCtrl.dispose();
    if (result != null && name.isNotEmpty && value.isNotEmpty && mounted) {
      final Map<String, String> overrides =
          Map<String, String>.from(investigation.customProfile ?? <String, String>{});
      overrides[name] = value;
      await provider.updateInvestigation(
        investigation.copyWith(customProfile: overrides),
      );
    }
  }

  Future<void> _pickPhoto(
    InvestigationProvider provider,
    Investigation investigation,
  ) async {
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 70,
      );
      if (picked == null || !mounted) return;
      final Uint8List bytes = await picked.readAsBytes();
      final String b64 = base64Encode(bytes);
      final Map<String, String> overrides =
          Map<String, String>.from(investigation.customProfile ?? <String, String>{});
      overrides['_photo'] = b64;
      await provider.updateInvestigation(
        investigation.copyWith(customProfile: overrides),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $error')),
      );
    }
  }

  Future<void> _delete(Investigation investigation) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete this investigation?'),
        content: const Text(
            'This action removes the case and its local findings.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context
          .read<InvestigationProvider>()
          .deleteInvestigation(investigation.id);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _exportReport(
    Investigation investigation,
    List<Finding> findings,
  ) async {
    final pw.Font font = pw.Font.helvetica();
    final pw.Font boldFont = pw.Font.helveticaBold();
    final pw.TextStyle headerStyle = pw.TextStyle(font: boldFont, fontSize: 22);
    final pw.TextStyle labelStyle = pw.TextStyle(font: boldFont, fontSize: 11);
    final pw.TextStyle valueStyle = pw.TextStyle(font: font, fontSize: 11);
    final pw.TextStyle smallStyle = pw.TextStyle(font: font, fontSize: 9, color: PdfColors.grey600);

    final pw.Document pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context ctx) => <pw.Widget>[
          pw.Text('OSINT Investigation Report', style: headerStyle),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generated ${DateFormat.yMMMd().add_jm().format(DateTime.now())}',
            style: smallStyle,
          ),
          pw.SizedBox(height: 20),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text('SUBJECT', style: labelStyle),
                pw.SizedBox(height: 6),
                pw.Text(investigation.targetName, style: valueStyle),
                if (investigation.username.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text('Username: ${investigation.username}', style: smallStyle),
                ],
                if (investigation.email.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text('Email: ${investigation.email}', style: smallStyle),
                ],
                pw.SizedBox(height: 4),
                pw.Text('Status: ${investigation.status.label}', style: smallStyle),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          ..._buildSummarySection(findings, labelStyle, valueStyle, smallStyle),
          pw.SizedBox(height: 20),
          pw.Text('PROFILE SUMMARY', style: labelStyle),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 8),
          ..._buildSummaryPdf(fields: _collectSummaryFields(investigation, findings), labelStyle: labelStyle, valueStyle: valueStyle),
          pw.SizedBox(height: 20),
          pw.Text('SOCIAL MEDIA PROFILES', style: labelStyle),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 8),
          ..._buildSocialPdf(
            social: _collectSocialMedia(findings),
            valueStyle: valueStyle,
            smallStyle: smallStyle,
          ),
          pw.SizedBox(height: 20),
          ..._buildCustomFieldsPdf(investigation, labelStyle, valueStyle),
        ],
      ),
    );

    final String filename = 'investigation_${investigation.id}.pdf';
    final List<int> bytes = await pdf.save();

    if (kIsWeb) {
      await Share.share(
        'data:application/pdf;base64,${base64Encode(bytes)}',
        subject: 'Investigation: ${investigation.title}',
      );
      return;
    }

    if (Platform.isAndroid) {
      final PermissionStatus status = await Permission.storage.request();
      if (status.isGranted || status.isLimited) {
        try {
          final Directory downloadsDir = Directory('/storage/emulated/0/Download');
          if (await downloadsDir.exists()) {
            final File file = File('${downloadsDir.path}/$filename');
            await file.writeAsBytes(bytes);
            if (mounted) _showPdfOpenDialog(context, file);
            return;
          }
        } catch (_) {}
      }
    }

    final Directory dir = await getApplicationDocumentsDirectory();
    final File file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes);
    if (mounted) _showPdfOpenDialog(context, file);
  }

  void _showPdfOpenDialog(BuildContext context, File file) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Report Saved'),
        content: Text(file.path.split('/').last),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open'),
            onPressed: () {
              Navigator.pop(ctx);
              Share.shareXFiles(<XFile>[XFile(file.path)]);
            },
          ),
        ],
      ),
    );
  }

  List<MapEntry<String, String>> _collectSummaryFields(
    Investigation investigation,
    List<Finding> findings,
  ) {
    final Map<String, String> fields = <String, String>{};
    final Map<String, String> overrides =
        investigation.customProfile ?? <String, String>{};

    void addField(String key, String value) {
      if (value.trim().isNotEmpty) fields[key] = overrides[key] ?? value.trim();
    }

    addField('Full Name', investigation.targetName);
    addField('Username / Handle', investigation.username);
    addField('Email Address', investigation.email);
    addField('Occupation / Job Title', investigation.occupation);
    addField('Company / Employer', investigation.company);
    addField('Website / Blog', investigation.website);
    addField('Domain(s)', investigation.domain);

    final String location = <String>[
      investigation.city,
      investigation.country,
    ].where((String v) => v.isNotEmpty).join(', ');
    if (location.isNotEmpty) addField('Physical Address', location);

    for (final Finding f in findings) {
      if (f.category == 'Reference details') {
        final String lower = f.label.toLowerCase();
        if (lower.contains('born') || lower.contains('date of birth')) {
          addField('Date of Birth', f.value);
        } else if (lower.contains('country of citizenship') ||
            lower.contains('nationality')) {
          addField('Nationality', f.value);
        } else if (lower.contains('spouse') || lower.contains('partner') ||
            lower.contains('husband') || lower.contains('wife')) {
          addField('Spouse', f.value);
        } else if (lower.contains('child') || lower.contains('children')) {
          addField('Children', f.value);
        } else if (lower.contains('phone') || lower.contains('telephone') ||
            lower.contains('mobile')) {
          addField('Phone Number', f.value);
        } else if (lower.contains('address') || lower.contains('residence') ||
            lower.contains('home') || lower.contains('location') ||
            lower.contains('grew up')) {
          addField('Physical Address', f.value);
        } else if (lower.contains('occupation') || lower.contains('profession') ||
            lower.contains('job')) {
          addField('Occupation / Job Title', f.value);
        } else if (lower.contains('organization') || lower.contains('company') ||
            lower.contains('employer') || lower.contains('work')) {
          addField('Company / Employer', f.value);
        } else if (lower.contains('education') || lower.contains('alma mater') ||
            lower.contains('school') || lower.contains('university') ||
            lower.contains('studied') || lower.contains('degree')) {
          addField('Education', f.value);
        }
      }
    }

    return fields.entries.toList();
  }

  Map<String, String> _collectSocialMedia(List<Finding> findings) {
    final Map<String, String> social = <String, String>{};
    for (final Finding f in findings) {
      if (f.category == 'Possible profile') {
        social[f.label] = f.sourceUrl.isNotEmpty ? f.sourceUrl : f.value;
      }
    }
    return social;
  }

  List<pw.Widget> _buildSummaryPdf({
    required List<MapEntry<String, String>> fields,
    required pw.TextStyle labelStyle,
    required pw.TextStyle valueStyle,
  }) {
    if (fields.isEmpty) {
      return <pw.Widget>[pw.Text('No data found', style: pw.TextStyle(font: pw.Font.helvetica(), fontSize: 11, color: PdfColors.grey500))];
    }
    return fields.map((MapEntry<String, String> e) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.SizedBox(
                width: 120,
                child: pw.Text(e.key, style: labelStyle),
              ),
              pw.Expanded(child: pw.Text(e.value, style: valueStyle)),
            ],
          ),
        )).toList();
  }

  List<pw.Widget> _buildSocialPdf({
    required Map<String, String> social,
    required pw.TextStyle valueStyle,
    required pw.TextStyle smallStyle,
  }) {
    if (social.isEmpty) {
      return <pw.Widget>[pw.Text('No profiles found', style: pw.TextStyle(font: pw.Font.helvetica(), fontSize: 11, color: PdfColors.grey500))];
    }
    return social.entries.map((MapEntry<String, String> e) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: pw.Row(
            children: <pw.Widget>[
              pw.SizedBox(
                width: 100,
                child: pw.Text(e.key, style: valueStyle),
              ),
              pw.Expanded(child: pw.Text(e.value, style: smallStyle)),
            ],
          ),
        )).toList();
  }

  List<pw.Widget> _buildSummarySection(
    List<Finding> findings,
    pw.TextStyle labelStyle,
    pw.TextStyle valueStyle,
    pw.TextStyle smallStyle,
  ) {
    final List<String> summaries = <String>[];
    for (final Finding f in findings) {
      if (f.category == 'Reference summary' && f.value.isNotEmpty) {
        summaries.add(f.value);
      }
    }
    if (summaries.isEmpty) return <pw.Widget>[];
    return <pw.Widget>[
      pw.Text('SUMMARY', style: labelStyle),
      pw.Divider(color: PdfColors.grey300),
      pw.SizedBox(height: 8),
      pw.Text(summaries.join('\n\n'), style: valueStyle),
    ];
  }

  List<pw.Widget> _buildCustomFieldsPdf(
    Investigation investigation,
    pw.TextStyle labelStyle,
    pw.TextStyle valueStyle,
  ) {
    final Map<String, String> overrides = investigation.customProfile ?? <String, String>{};
    final List<String> standardKeys = <String>[
      'Full Name', 'Username / Handle', 'Email Address', 'Phone Number',
      'Physical Address', 'Date of Birth', 'Nationality', 'Ethnicity',
      'Spouse', 'Children', 'Occupation / Job Title', 'Company / Employer',
      'Education', 'Website / Blog', 'Social Media Profiles', 'Domain(s)',
      'IP Address', 'Vehicle Info', 'Relationships / Associates',
      'Public Records', 'Financial Info', 'Notes', 'Summary', '_photo', '_photo_url',
    ];
    final Map<String, String> custom = <String, String>{};
    for (final MapEntry<String, String> entry in overrides.entries) {
      if (!standardKeys.contains(entry.key) && entry.value.trim().isNotEmpty) {
        custom[entry.key] = entry.value.trim();
      }
    }
    if (custom.isEmpty) return <pw.Widget>[];
    return <pw.Widget>[
      pw.Text('CUSTOM FIELDS', style: labelStyle),
      pw.Divider(color: PdfColors.grey300),
      pw.SizedBox(height: 8),
      ...custom.entries.map((MapEntry<String, String> e) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.SizedBox(width: 120, child: pw.Text(e.key, style: labelStyle)),
                pw.Expanded(child: pw.Text(e.value, style: valueStyle)),
              ],
            ),
          )),
    ];
  }

  Future<void> _showExportOptions(
    BuildContext context,
    Investigation investigation,
    List<Finding> findings,
  ) async {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Export as PDF'),
              subtitle: const Text('Save to device or share'),
              onTap: () {
                Navigator.pop(ctx);
                _exportReport(investigation, findings);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final InvestigationProvider provider = context.watch<InvestigationProvider>();
    final Investigation? investigation = provider.byId(widget.investigationId);
    if (investigation == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'Investigation not found',
          message: 'It may have been deleted.',
        ),
      );
    }
    final List<Finding> findings = provider.findingsFor(investigation.id);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              GestureDetector(
                onTap: () => _editField(
                  'Title',
                  investigation.title,
                  (String value) => provider.updateInvestigation(
                    investigation.copyWith(title: value),
                  ),
                  requireNonEmpty: true,
                ),
                child: Text(investigation.title,
                    overflow: TextOverflow.ellipsis),
              ),
              Text(
                investigation.targetName,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'Run selected searches',
              onPressed: () => unawaited(provider.runSearch(investigation.id)),
              icon: const Icon(Icons.refresh),
            ),
            PopupMenuButton<String>(
              onSelected: (String value) {
                  if (value == 'completed') {
                  provider.updateStatus(
                    investigation.id,
                    InvestigationStatus.completed,
                  );
                } else if (value == 'delete') {
                  _delete(investigation);
                }
              },
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem(
                    value: 'completed', child: Text('Mark completed')),
                PopupMenuDivider(),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: <Widget>[
              Tab(icon: Icon(Icons.dashboard_outlined), text: 'Overview'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Findings'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _overview(context, provider, investigation, findings),
            _findingsTab(investigation, findings),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
      BuildContext context, String label, String value, VoidCallback onEdit) {
    return ListTile(
      title: Text(label),
      subtitle: SelectableText(value.isEmpty ? '—' : value),
      trailing: IconButton(
        icon: const Icon(Icons.edit_outlined, size: 18),
        onPressed: onEdit,
      ),
      onTap: onEdit,
    );
  }

  Widget _overview(
    BuildContext context,
    InvestigationProvider provider,
    Investigation investigation,
    List<Finding> findings,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
      children: <Widget>[
        Row(
          children: <Widget>[
            StatusChip(status: investigation.status),
            const SizedBox(width: 8),
            Chip(
              avatar: const Icon(Icons.fact_check_outlined, size: 16),
              label: Text('${findings.length} findings'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (investigation.description.isNotEmpty)
          Card(
            child: ListTile(
              title: const Text('Description'),
              subtitle: SelectableText(investigation.description),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => _editField(
                  'Description',
                  investigation.description,
                  (String value) => provider.updateInvestigation(
                    investigation.copyWith(description: value),
                  ),
                ),
              ),
            ),
          ),
        if (provider.progressFor(investigation.id).isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Search in progress…',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  ...provider.progressFor(investigation.id).map(
                    (SourceProgress s) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: <Widget>[
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: s.state == SourceState.searching
                                ? const CircularProgressIndicator(strokeWidth: 2)
                                : Icon(
                                    s.state == SourceState.completed
                                        ? Icons.check_circle
                                        : s.state == SourceState.failed ||
                                                s.state == SourceState.empty
                                            ? Icons.error_outline
                                            : Icons.schedule,
                                    size: 16,
                                    color: s.state == SourceState.completed
                                        ? Colors.green
                                        : s.state == SourceState.failed
                                            ? Colors.red
                                            : null,
                                  ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(s.displayName,
                                style: Theme.of(context).textTheme.bodySmall),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (findings.isNotEmpty) const SizedBox(height: 12),
        if (findings.isNotEmpty)
          ProfileSummary(
            key: ValueKey(investigation.id),
            investigation: investigation,
            findings: findings,
            onEditField: (String label, String currentValue) =>
                _editProfileField(provider, investigation, label, currentValue),
            onAddField: () => _addProfileField(provider, investigation),
            onPickPhoto: () => _pickPhoto(provider, investigation),
          ),
        if (findings.isNotEmpty) const SizedBox(height: 12),
        Card(
          child: Column(
            children: <Widget>[
              _detailRow(context, 'Target', investigation.targetName, () =>
                  _editField('Target', investigation.targetName,
                      (String value) => provider.updateInvestigation(
                          investigation.copyWith(targetName: value)),
                      requireNonEmpty: true)),
              _detailRow(
                  context, 'Username', investigation.username, () =>
                      _editField('Username', investigation.username,
                          (String value) => provider.updateInvestigation(
                              investigation.copyWith(username: value)))),
              _detailRow(context, 'Email', investigation.email, () =>
                  _editField('Email', investigation.email,
                      (String value) => provider.updateInvestigation(
                          investigation.copyWith(email: value)))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: DropdownButtonFormField<InvestigationStatus>(
                initialValue: investigation.status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: InvestigationStatus.values
                    .map((InvestigationStatus status) => DropdownMenuItem(
                          value: status,
                          child: Text(status.label),
                        ))
                    .toList(),
                onChanged: (InvestigationStatus? status) {
                  if (status != null) {
                    provider.updateStatus(investigation.id, status);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    unawaited(provider.runSearch(investigation.id)),
                icon: const Icon(Icons.search),
                label: const Text('Run search'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Case dates'),
            subtitle: Text(
              'Created ${DateFormat.yMMMd().add_jm().format(investigation.createdAt)}\n'
              'Updated ${DateFormat.yMMMd().add_jm().format(investigation.updatedAt)}',
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 12),
        Text(
          'Manual work',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        const SizedBox(height: 18),
        Card(
          child: ListTile(
            leading: const Icon(Icons.add_task),
            title: const Text('Add manual finding'),
            subtitle: const Text(
                'Record a value, source link, confidence, and note.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _addManualFinding(investigation),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: const Icon(Icons.picture_as_pdf),
            title: const Text('Export / View Reports'),
            subtitle: const Text('Generate PDF or access saved reports.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showExportOptions(context, investigation, findings),
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  IconData _sourceIcon(String name) {
    final String lower = name.toLowerCase();
    if (lower.contains('wikipedia')) return Icons.menu_book;
    if (lower.contains('wikidata')) return Icons.account_tree;
    if (lower.contains('duckduckgo')) return Icons.search;
    if (lower.contains('github')) return Icons.code;
    if (lower.contains('openalex')) return Icons.school;
    if (lower.contains('emailrep')) return Icons.email;
    if (lower.contains('xposed')) return Icons.shield;
    if (lower.contains('orcid')) return Icons.fingerprint;
    if (lower.contains('crossref')) return Icons.book;
    if (lower.contains('social')) return Icons.people;
    if (lower.contains('manual')) return Icons.person;
    return Icons.language;
  }

  Widget _findingsTab(
    Investigation investigation,
    List<Finding> findings,
  ) {
    final Set<String> sources = findings
        .map((Finding f) => f.sourceName)
        .where((String n) =>
            n != 'Manual entry' && !n.toLowerCase().contains('youtube'))
        .toSet();
    final List<String> sourceList = <String>[
      ...sources.toList()..sort(),
      'Manual',
    ];
    final Set<String> validFilters = <String>{...sources, 'Manual'};
    if (_sourceFilter != null && !validFilters.contains(_sourceFilter)) {
      _sourceFilter = null;
    }

    final List<Finding> filtered = _sourceFilter == null
        ? <Finding>[]
        : findings
            .where((Finding f) =>
                (_sourceFilter == 'Manual'
                    ? f.sourceName == 'Manual entry'
                    : f.sourceName == _sourceFilter) &&
                f.reviewStatus != FindingReviewStatus.rejected)
            .toList();
    _sortFindings(filtered);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 88,
          child: ListView(
            padding: const EdgeInsets.only(top: 12),
            children: <Widget>[
              for (final String name in sourceList.where(
                  (String n) => n != 'Manual'))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: _SourceTab(
                    icon: _sourceIcon(name),
                    label: name,
                    selected: _sourceFilter == name,
                    onTap: () {
                      setState(() {
                        _sourceFilter = _sourceFilter == name ? null : name;
                      });
                    },
                  ),
                ),
              if (findings.any((Finding f) => f.sourceName == 'Manual entry'))
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Divider(height: 1),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: _SourceTab(
                  icon: _sourceIcon('Manual'),
                  label: 'Manual',
                  selected: _sourceFilter == 'Manual',
                  onTap: () {
                    setState(() {
                      _sourceFilter =
                          _sourceFilter == 'Manual' ? null : 'Manual';
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          child: _sourceFilter == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.touch_app_outlined,
                          size: 48,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.25)),
                      const SizedBox(height: 12),
                      Text('Select a source',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.4))),
                    ],
                  ),
                )
              : filtered.isEmpty
                  ? const EmptyState(
                      icon: Icons.fact_check_outlined,
                      title: 'No findings',
                      message: 'Nothing from this source.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (BuildContext context, int index) {
                        final Finding finding = filtered[index];
                        return FindingCard(
                          finding: finding,
                          onAccept: () =>
                              _review(finding, FindingReviewStatus.accepted),
                          onReject: () =>
                              _review(finding, FindingReviewStatus.rejected),
                          onEdit: null,
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _SourceTab extends StatelessWidget {
  const _SourceTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: <Widget>[
              Icon(icon,
                  size: 22,
                  color: selected
                      ? cs.onPrimaryContainer
                      : cs.onSurface),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? cs.onPrimaryContainer
                      : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManualFindingResult {
  const _ManualFindingResult({
    required this.category,
    required this.label,
    required this.value,
    required this.sourceUrl,
    required this.confidence,
    required this.note,
  });

  final String category;
  final String label;
  final String value;
  final String sourceUrl;
  final ConfidenceLevel confidence;
  final String note;
}

class _ManualFindingForm extends StatefulWidget {
  const _ManualFindingForm();

  @override
  State<_ManualFindingForm> createState() => _ManualFindingFormState();
}

class _ManualFindingFormState extends State<_ManualFindingForm> {
  final TextEditingController _categoryCtrl = TextEditingController(text: 'Manual');
  final TextEditingController _labelCtrl = TextEditingController();
  final TextEditingController _valueCtrl = TextEditingController();
  final TextEditingController _sourceUrlCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  final FocusNode _labelFocus = FocusNode();
  final FocusNode _valueFocus = FocusNode();
  final FocusNode _noteFocus = FocusNode();
  ConfidenceLevel _confidence = ConfidenceLevel.unconfirmed;

  @override
  void dispose() {
    _categoryCtrl.dispose();
    _labelCtrl.dispose();
    _valueCtrl.dispose();
    _sourceUrlCtrl.dispose();
    _noteCtrl.dispose();
    _labelFocus.dispose();
    _valueFocus.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Add manual finding',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            TextFormField(
              controller: _categoryCtrl,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _labelCtrl,
              focusNode: _labelFocus,
              validator: (String? value) =>
                  value == null || value.trim().isEmpty ? 'Label is required' : null,
              decoration: const InputDecoration(labelText: 'Label'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _valueCtrl,
              focusNode: _valueFocus,
              minLines: 2,
              maxLines: 5,
              validator: (String? value) =>
                  value == null || value.trim().isEmpty ? 'Value is required' : null,
              decoration: const InputDecoration(labelText: 'Value'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sourceUrlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Source URL'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ConfidenceLevel>(
              initialValue: _confidence,
              decoration: const InputDecoration(labelText: 'Confidence'),
              items: ConfidenceLevel.values
                  .map((ConfidenceLevel item) => DropdownMenuItem(
                        value: item,
                        child: Text(item.label),
                      ))
                  .toList(),
              onChanged: (ConfidenceLevel? selected) {
                if (selected != null) setState(() => _confidence = selected);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteCtrl,
              focusNode: _noteFocus,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (_labelCtrl.text.trim().isEmpty || _valueCtrl.text.trim().isEmpty) {
                  return;
                }
                _labelFocus.unfocus();
                _valueFocus.unfocus();
                _noteFocus.unfocus();
                Navigator.pop(
                  context,
                  _ManualFindingResult(
                    category: _categoryCtrl.text.trim(),
                    label: _labelCtrl.text.trim(),
                    value: _valueCtrl.text.trim(),
                    sourceUrl: _sourceUrlCtrl.text.trim(),
                    confidence: _confidence,
                    note: _noteCtrl.text.trim(),
                  ),
                );
              },
              child: const Text('Add finding'),
            ),
          ],
        ),
      ),
    );
  }
}
