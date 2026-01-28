import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/question.dart';

Future<void> exportSingleQrPdf(Question question) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      build: (context) {
        return pw.Center(
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: 'QUESTION:${question.id}',
                width: 150,
                height: 150,
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                'Question ${question.id}',
                style: pw.TextStyle(fontSize: 18),
              ),
            ],
          ),
        );
      },
    ),
  );

  await Printing.layoutPdf(
    onLayout: (format) async => pdf.save(),
  );
}
