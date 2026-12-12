import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

enum InvoiceFormat { thermal, a5, a4 }

class InvoicePdf {
  static Future<void> showPreviewDialog({
    required BuildContext context,
    required String invoiceNo,
    required String customerName,
    required String customerAddress,
    required String customerPhone,
    required String businessName,
    required String businessAddress,
    required String businessCity,
    required String businessPhone,
    required DateTime date,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    required double discount,
    required double netAmount,
    required double cashReceived,
    required double previousBalance,
    required double currentBalance,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _InvoicePreviewPage(
          invoiceNo: invoiceNo,
          customerName: customerName,
          customerAddress: customerAddress,
          customerPhone: customerPhone,
          businessName: businessName,
          businessAddress: businessAddress,
          businessCity: businessCity,
          businessPhone: businessPhone,
          date: date,
          items: items,
          totalAmount: totalAmount,
          discount: discount,
          netAmount: netAmount,
          cashReceived: cashReceived,
          previousBalance: previousBalance,
          currentBalance: currentBalance,
        ),
      ),
    );
  }
}

class _InvoicePreviewPage extends StatefulWidget {
  final String invoiceNo;
  final String customerName;
  final String customerAddress;
  final String customerPhone;
  final String businessName;
  final String businessAddress;
  final String businessCity;
  final String businessPhone;
  final DateTime date;
  final List<Map<String, dynamic>> items;
  final double totalAmount;
  final double discount;
  final double netAmount;
  final double cashReceived;
  final double previousBalance;
  final double currentBalance;

  const _InvoicePreviewPage({
    required this.invoiceNo,
    required this.customerName,
    required this.customerAddress,
    required this.customerPhone,
    required this.businessName,
    required this.businessAddress,
    required this.businessCity,
    required this.businessPhone,
    required this.date,
    required this.items,
    required this.totalAmount,
    required this.discount,
    required this.netAmount,
    required this.cashReceived,
    required this.previousBalance,
    required this.currentBalance,
  });

  @override
  State<_InvoicePreviewPage> createState() => _InvoicePreviewPageState();
}

class _InvoicePreviewPageState extends State<_InvoicePreviewPage> {
  InvoiceFormat _selectedFormat = InvoiceFormat.a4;

  Future<pw.Document> _buildPdf(InvoiceFormat format) async {
    switch (format) {
      case InvoiceFormat.thermal:
        return _buildThermalPdf();
      case InvoiceFormat.a5:
        return _buildStandardPdf(PdfPageFormat.a5);
      case InvoiceFormat.a4:
        return _buildStandardPdf(PdfPageFormat.a4);
    }
  }

  Future<void> _printPdf() async {
    final doc = await _buildPdf(_selectedFormat);
    final bytes = await doc.save();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Invoice Preview - ${widget.invoiceNo}'),
        backgroundColor: const Color(0xff0f8f83),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Print',
            icon: const Icon(Icons.print),
            onPressed: _printPdf,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            color: Colors.grey.shade100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Format:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 16),
                _buildFormatButton('Thermal', InvoiceFormat.thermal, Icons.receipt),
                const SizedBox(width: 8),
                _buildFormatButton('A5', InvoiceFormat.a5, Icons.crop_portrait),
                const SizedBox(width: 8),
                _buildFormatButton('A4', InvoiceFormat.a4, Icons.description),
              ],
            ),
          ),
          Expanded(
            child: PdfPreview(
              key: ValueKey(_selectedFormat),
              build: (format) async {
                final doc = await _buildPdf(_selectedFormat);
                return doc.save();
              },
              initialPageFormat: PdfPageFormat.a4,
              canChangePageFormat: false,
              canChangeOrientation: false,
              allowPrinting: false,
              allowSharing: true,
              pdfFileName: '${widget.invoiceNo}_${_selectedFormat.name}.pdf',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormatButton(String label, InvoiceFormat format, IconData icon) {
    final isSelected = _selectedFormat == format;
    return ElevatedButton.icon(
      onPressed: () => setState(() => _selectedFormat = format),
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? const Color(0xff0f8f83) : Colors.white,
        foregroundColor: isSelected ? Colors.white : const Color(0xff0f8f83),
        side: BorderSide(color: isSelected ? const Color(0xff0f8f83) : Colors.grey.shade300),
        elevation: isSelected ? 2 : 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }

  // ============================================
  // THERMAL PDF (80mm width)
  // ============================================
  Future<pw.Document> _buildThermalPdf() async {
    final doc = pw.Document();
    const width = 80 * PdfPageFormat.mm;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(width, double.infinity, marginAll: 10),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  widget.businessName,
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Center(
                child: pw.Text(
                  widget.businessAddress,
                  style: const pw.TextStyle(fontSize: 8),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Center(
                child: pw.Text(
                  '${widget.businessCity} - ${widget.businessPhone}',
                  style: const pw.TextStyle(fontSize: 8),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Divider(),
              pw.Text('Invoice: ${widget.invoiceNo}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Date: ${_formatDate(widget.date)}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Time: ${_formatTime(widget.date)}', style: const pw.TextStyle(fontSize: 8)),
              pw.Divider(),
              // 👈 Customer details
              pw.Text('Customer: ${widget.customerName}', style: const pw.TextStyle(fontSize: 8)),
              if (widget.customerAddress.isNotEmpty)
                pw.Text('Address: ${widget.customerAddress}', style: const pw.TextStyle(fontSize: 8)),
              if (widget.customerPhone.isNotEmpty)
                pw.Text('Contact: ${widget.customerPhone}', style: const pw.TextStyle(fontSize: 8)),
              pw.Divider(),
              ...widget.items.map((item) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(item['name'] ?? '', style: const pw.TextStyle(fontSize: 8)),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('  ${item['qty']} x ${_formatCurrency(item['rate'])}', style: const pw.TextStyle(fontSize: 7)),
                      pw.Text(_formatCurrency(item['amount']), style: const pw.TextStyle(fontSize: 8)),
                    ],
                  ),
                ],
              )),
              pw.Divider(),
              _thermalRow('Total', _formatCurrency(widget.totalAmount)),
              _thermalRow('Discount', _formatCurrency(widget.discount)),
              _thermalRow('Net Amount', _formatCurrency(widget.netAmount), bold: true),
              pw.Divider(),
              _thermalRow('Cash Received', _formatCurrency(widget.cashReceived)),
              _thermalRow('Previous Bal', _formatCurrency(widget.previousBalance)),
              _thermalRow('Current Bal', _formatCurrency(widget.currentBalance), bold: true),
              pw.SizedBox(height: 12),
              pw.Center(child: pw.Text('Thank You!', style: const pw.TextStyle(fontSize: 8))),
            ],
          );
        },
      ),
    );
    return doc;
  }

  pw.Widget _thermalRow(String label, String value, {bool bold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 8, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(value, style: pw.TextStyle(fontSize: 8, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ],
    );
  }

  // ============================================
  // STANDARD PDF (A5 / A4)
  // ============================================
  Future<pw.Document> _buildStandardPdf(PdfPageFormat pageFormat) async {
    final doc = pw.Document();
    final isA5 = pageFormat == PdfPageFormat.a5;
    final fontSize = isA5 ? 10.0 : 11.0;
    final titleSize = isA5 ? 18.0 : 24.0;

    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(widget.businessName, style: pw.TextStyle(fontSize: titleSize, fontWeight: pw.FontWeight.bold, color: PdfColors.purple)),
                    pw.SizedBox(height: 4),
                    pw.Text(widget.businessAddress, style: pw.TextStyle(fontSize: fontSize)),
                    pw.Text(widget.businessCity, style: pw.TextStyle(fontSize: fontSize)),
                    pw.Text('Phone: ${widget.businessPhone}', style: pw.TextStyle(fontSize: fontSize)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('INVOICE', style: pw.TextStyle(fontSize: titleSize - 4, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text('No: ${widget.invoiceNo}', style: pw.TextStyle(fontSize: fontSize)),
                    pw.Text('Date: ${_formatDate(widget.date)}', style: pw.TextStyle(fontSize: fontSize)),
                    pw.Text('Time: ${_formatTime(widget.date)}', style: pw.TextStyle(fontSize: fontSize)),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Divider(thickness: 2),
            pw.SizedBox(height: 10),

            // 👈 Customer details section
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Customer: ${widget.customerName}', style: pw.TextStyle(fontSize: fontSize + 2, fontWeight: pw.FontWeight.bold)),
                if (widget.customerAddress.isNotEmpty)
                  pw.Text('Address: ${widget.customerAddress}', style: pw.TextStyle(fontSize: fontSize)),
                if (widget.customerPhone.isNotEmpty)
                  pw.Text('Contact: ${widget.customerPhone}', style: pw.TextStyle(fontSize: fontSize)),
              ],
            ),
            pw.SizedBox(height: 20),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(4),
                2: const pw.FlexColumnWidth(1),
                3: const pw.FlexColumnWidth(2),
                4: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.purple),
                  children: [
                    _headerCell('#', fontSize),
                    _headerCell('Product Name', fontSize),
                    _headerCell('Qty', fontSize, align: pw.TextAlign.center),
                    _headerCell('Rate', fontSize, align: pw.TextAlign.right),
                    _headerCell('Amount', fontSize, align: pw.TextAlign.right),
                  ],
                ),
                ...widget.items.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return pw.TableRow(
                    decoration: pw.BoxDecoration(color: index.isEven ? PdfColors.white : PdfColors.grey50),
                    children: [
                      _cell('${index + 1}', fontSize),
                      _cell(item['name'] ?? '', fontSize),
                      _cell('${item['qty']}', fontSize, align: pw.TextAlign.center),
                      _cell(_formatCurrency(item['rate']), fontSize, align: pw.TextAlign.right),
                      _cell(_formatCurrency(item['amount']), fontSize, align: pw.TextAlign.right),
                    ],
                  );
                }).toList(),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _totalRow('Total Amount', _formatCurrency(widget.totalAmount), fontSize),
                    _totalRow('Discount', _formatCurrency(widget.discount), fontSize),
                    _totalRow('Net Amount', _formatCurrency(widget.netAmount), fontSize, bold: true),
                    pw.SizedBox(height: 10),
                    _totalRow('Cash Received', _formatCurrency(widget.cashReceived), fontSize),
                    pw.Divider(thickness: 1, color: PdfColors.purple),
                    _totalRow('Previous Balance', _formatCurrency(widget.previousBalance), fontSize),
                    _totalRow('Current Balance', _formatCurrency(widget.currentBalance), fontSize, bold: true, color: PdfColors.purple),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return doc;
  }

  pw.Widget _headerCell(String text, double fontSize, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold, color: PdfColors.white), textAlign: align),
    );
  }

  pw.Widget _cell(String text, double fontSize, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: pw.TextStyle(fontSize: fontSize), textAlign: align),
    );
  }

  pw.Widget _totalRow(String label, String value, double fontSize, {bool bold = false, PdfColor? color = PdfColors.black}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 8),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(label, style: pw.TextStyle(fontSize: fontSize, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color)),
          ),
          pw.SizedBox(
            width: 80,
            child: pw.Text(value, style: pw.TextStyle(fontSize: fontSize, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color), textAlign: pw.TextAlign.right),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour24 = date.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    return '${hour12.toString().padLeft(2, '0')}:$minute $period';
  }

  String _formatCurrency(dynamic value) {
    final num = double.tryParse(value.toString()) ?? 0.0;
    return num.toStringAsFixed(2);
  }
}