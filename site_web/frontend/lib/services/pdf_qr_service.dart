import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/question.dart';

Future<void> exportQrPdf(List<Question> questions) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      build: (context) {
        return pw.Wrap(
          spacing: 20,
          runSpacing: 20,
          children: questions.map((question) {
            return pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: 'QUESTION:${question.id}',
                  width: 100,
                  height: 100,
                ),
                pw.SizedBox(height: 5),
                pw.Text(question.id),
              ],
            );
          }).toList(),
        );
      },
    ),
  );

  await Printing.layoutPdf(
    onLayout: (format) async => pdf.save(),
  );
}