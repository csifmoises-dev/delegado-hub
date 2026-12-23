// lib/features/census/plantilla_pdf.dart
import 'pdf_output.dart';
import 'pdf_style.dart';

Future<void> exportPlantillaPdf(
  String title,
  List<String> headers,
  List<List<String>> rows,
) => saveCsifPdf(
  title,
  '${rows.length} personas \u00b7 ${pdfStamp()}',
  pdfFileName(title),
  [csifTable(headers, rows)],
);