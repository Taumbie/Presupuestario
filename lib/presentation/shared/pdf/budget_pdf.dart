import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/format/currency.dart';
import '../../../domain/models/budget.dart';
import '../../../domain/models/client.dart';
import '../../../domain/models/user_settings.dart';

class BudgetPdfData {
  const BudgetPdfData({
    required this.budget,
    required this.client,
    required this.settings,
  });

  final Budget budget;
  final Client? client;
  final UserSettings settings;
}

class BudgetPdfBuilder {
  BudgetPdfBuilder._();

  static const PdfColor _primary = PdfColor.fromInt(0xFF3F51B5);
  static const PdfColor _ink = PdfColor.fromInt(0xFF1A1A1A);
  static const PdfColor _muted = PdfColor.fromInt(0xFF6B6B6B);
  static const PdfColor _line = PdfColor.fromInt(0xFFE0E0E0);
  static const PdfColor _bgSoft = PdfColor.fromInt(0xFFF5F5F8);

  static Future<pw.Document> build(BudgetPdfData data) async {
    final doc = pw.Document(
      title: 'Presupuesto ${data.budget.formattedNumber}',
      author: data.settings.businessName,
    );

    final df = DateFormat("d 'de' MMMM 'de' y", 'es_CL');
    final formattedDate = df.format(data.budget.date);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter.copyWith(
          marginLeft: 36,
          marginRight: 36,
          marginTop: 36,
          marginBottom: 36,
        ),
        build: (context) => [
          _buildHeader(data, formattedDate),
          pw.SizedBox(height: 18),
          _buildPartiesCard(data),
          pw.SizedBox(height: 18),
          _buildDetailsSection(data),
          pw.SizedBox(height: 12),
          _buildMaterialsSection(data),
          pw.SizedBox(height: 16),
          _buildTotalsCard(data),
          pw.SizedBox(height: 18),
          _buildFooter(data),
        ],
      ),
    );

    return doc;
  }

  static pw.Widget _buildHeader(BudgetPdfData data, String formattedDate) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'PRESUPUESTO',
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: _primary,
                  letterSpacing: 1.2,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                data.settings.businessName,
                style: const pw.TextStyle(
                  fontSize: 12,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: pw.BoxDecoration(
                color: _bgSoft,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                data.budget.formattedNumber,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: _primary,
                ),
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text(formattedDate,
                style: const pw.TextStyle(fontSize: 11, color: _ink)),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildPartiesCard(BudgetPdfData data) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: _bgSoft,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      padding: const pw.EdgeInsets.all(14),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(child: _emitterBlock(data.settings)),
          pw.Container(width: 1, color: _line, height: 70),
          pw.SizedBox(width: 14),
          pw.Expanded(child: _clientBlock(data.client)),
        ],
      ),
    );
  }

  static pw.Widget _emitterBlock(UserSettings s) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('EMISOR',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _muted,
              letterSpacing: 1,
            )),
        pw.SizedBox(height: 4),
        pw.Text(s.businessName,
            style: pw.TextStyle(
                fontSize: 13, fontWeight: pw.FontWeight.bold, color: _ink)),
        if (s.contactName != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(s.contactName!, style: const pw.TextStyle(fontSize: 10)),
          ),
        if (s.phone != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text('Tel: ${s.phone}', style: const pw.TextStyle(fontSize: 10)),
          ),
        if (s.email != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(s.email!, style: const pw.TextStyle(fontSize: 10)),
          ),
        if (s.address != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(s.address!, style: const pw.TextStyle(fontSize: 10)),
          ),
      ],
    );
  }

  static pw.Widget _clientBlock(Client? client) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('CLIENTE',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _muted,
              letterSpacing: 1,
            )),
        pw.SizedBox(height: 4),
        pw.Text(
          client?.name ?? 'Sin cliente',
          style: pw.TextStyle(
              fontSize: 13, fontWeight: pw.FontWeight.bold, color: _ink),
        ),
        if (client?.phone != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text('Tel: ${client!.phone}',
                style: const pw.TextStyle(fontSize: 10)),
          ),
        if (client?.email != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(client!.email!, style: const pw.TextStyle(fontSize: 10)),
          ),
        if (client?.address != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(client!.address!, style: const pw.TextStyle(fontSize: 10)),
          ),
      ],
    );
  }

  static pw.Widget _buildDetailsSection(BudgetPdfData data) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Detalle del trabajo',
          style: pw.TextStyle(
              fontSize: 13, fontWeight: pw.FontWeight.bold, color: _ink),
        ),
        pw.SizedBox(height: 8),
        ...data.budget.items.map(
          (item) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 2, right: 8),
                  child: pw.Container(
                    width: 5,
                    height: 5,
                    decoration: const pw.BoxDecoration(
                        color: _primary, shape: pw.BoxShape.circle),
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(
                    item.description,
                    style: const pw.TextStyle(fontSize: 11, color: _ink, height: 1.35),
                    textAlign: pw.TextAlign.left,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildMaterialsSection(BudgetPdfData data) {
    if (data.budget.materialsNote.trim().isEmpty) return pw.SizedBox.shrink();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Materiales',
            style: pw.TextStyle(
                fontSize: 13, fontWeight: pw.FontWeight.bold, color: _ink)),
        pw.SizedBox(height: 6),
        pw.Text(
          data.budget.materialsNote,
          style: const pw.TextStyle(fontSize: 11, color: _ink, height: 1.4),
          textAlign: pw.TextAlign.justify,
        ),
      ],
    );
  }

  static pw.Widget _buildTotalsCard(BudgetPdfData data) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        color: _bgSoft,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      padding: const pw.EdgeInsets.all(14),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _totalsRow(
            label: 'Mano de obra',
            value: CurrencyFormatter.formatClp(data.budget.subtotal),
          ),
          pw.SizedBox(height: 4),
          _totalsRow(
            label: 'IVA ${(data.budget.taxRate * 100).toStringAsFixed(0)}%',
            value: CurrencyFormatter.formatClp(data.budget.taxAmount),
            muted: true,
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            child: pw.Container(height: 1, color: _line),
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('TOTAL',
                  style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink,
                      letterSpacing: 1.2)),
              pw.Text(
                CurrencyFormatter.formatClp(data.budget.total),
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: _primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _totalsRow({
    required String label,
    required String value,
    bool muted = false,
  }) {
    final color = muted ? _muted : _ink;
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 11, color: color)),
        pw.Text(value,
            style: pw.TextStyle(
                fontSize: 11, color: color, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  static pw.Widget _buildFooter(BudgetPdfData data) {
    final contact = data.settings.contactName ?? '-';
    final phone = data.settings.phone ?? '-';
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _line)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Plazo de ejecucion: ${data.budget.executionDays} dias',
            style: const pw.TextStyle(fontSize: 11, color: _ink),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'Validez del presupuesto: ${data.budget.validityDays} dias',
            style: const pw.TextStyle(fontSize: 11, color: _ink),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'Contacto: $contact - Fono: $phone',
            style: pw.TextStyle(
                fontSize: 11, color: _primary, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
