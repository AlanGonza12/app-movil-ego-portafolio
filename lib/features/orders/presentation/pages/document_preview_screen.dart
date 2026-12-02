import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';

class DocumentPreviewScreen extends StatelessWidget {
  final String base64Document;
  final String title;

  const DocumentPreviewScreen({
    super.key,
    required this.base64Document,
    this.title = 'Vista Previa',
  });

  Future<void> _downloadFile(BuildContext context, Uint8List bytes) async {
    try {
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Guardar Comprobante',
        fileName: 'comprobante.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: bytes, // Requerido en Android/iOS
      );

      if (outputFile != null) {
        // file_picker ya guarda el archivo en la ruta elegida cuando se le pasan los bytes,
        // pero por si acaso en escritorio requiere guardarlo manual, hacemos un chequeo:
        final file = File(outputFile);
        if (!await file.exists() || await file.length() == 0) {
          await file.writeAsBytes(bytes);
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Archivo guardado exitosamente')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al guardar archivo: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Uint8List documentBytes = base64Decode(base64Document);

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Descargar PDF',
            onPressed: () => _downloadFile(context, documentBytes),
          ),
        ],
      ),
      body: SafeArea(
        child: SfPdfViewer.memory(documentBytes, canShowScrollHead: false),
      ),
    );
  }
}
