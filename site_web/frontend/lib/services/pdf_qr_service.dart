import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

Future<void> exportQrPdf(int numberQuestions) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      build: (context) {
        return pw.Wrap(
          spacing: 20,
          runSpacing: 20,
          children: List.generate(numberQuestions, (index) {
            final i = index + 1;

            return pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: 'Q$i', // ou une URL
                  width: 100,
                  height: 100,
                ),
                pw.SizedBox(height: 5),
                pw.Text('Q$i'),
              ],
            );
          }),
        );
      },
    ),
  );

  await Printing.layoutPdf(
    onLayout: (format) async => pdf.save(),
  );
}
