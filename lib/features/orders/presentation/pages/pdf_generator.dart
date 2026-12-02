import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:practica/features/orders/domain/models/order_model.dart';
import 'dart:math' as math;

class PdfGenerator {
  static Future<Uint8List> generateOrderInvoice(
    OrderModel order, {
    bool isCopy = false,
  }) async {
    final pdf = pw.Document();
    final formatCurrency = NumberFormat('#,##0', 'es_CL');

    pdf.addPage(
      pw.Page(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          buildBackground: (pw.Context context) {
            if (!isCopy) return pw.SizedBox();
            return pw.FullPage(
              ignoreMargins: true,
              child: pw.Center(
                child: pw.Opacity(
                  opacity: 0.15,
                  child: pw.Transform.rotate(
                    angle: -math.pi / 4,
                    child: pw.Text(
                      'COPIA / REIMPRESIÓN',
                      softWrap: false,
                      style: pw.TextStyle(
                        fontSize: 60,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'EGO SISTEMAS',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.brown800,
                    ),
                  ),
                  pw.Text(
                    'ORDEN #${order.id}',
                    style: pw.TextStyle(fontSize: 20, color: PdfColors.grey700),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Divider(),
              pw.SizedBox(height: 20),
              pw.Text(
                'Datos del Cliente:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text('Nombre: ${order.nombreCliente}'),
              pw.Text('RUT: ${order.rutCliente}'),
              pw.Text('Correo: ${order.correo}'),
              pw.Text('Teléfono: ${order.telefono}'),
              pw.Text('Dirección: ${order.direccion}'),
              pw.SizedBox(height: 20),
              pw.Text(
                'Detalle del Pedido:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.TableHelper.fromTextArray(
                context: context,
                headers: ['Producto', 'Cantidad', 'Precio Unit.', 'Subtotal'],
                data: [
                  [
                    order.nombreProducto,
                    order.cantidad.toString(),
                    '\$${formatCurrency.format(order.precioUnitario)}',
                    '\$${formatCurrency.format(order.subtotal)}',
                  ],
                ],
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.brown600,
                ),
                cellAlignment: pw.Alignment.center,
              ),
              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      if (order.costoEnvio > 0)
                        pw.Text(
                          'Costo de Envío: \$${formatCurrency.format(order.costoEnvio)}',
                        ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'TOTAL: \$${formatCurrency.format(order.montoTotal)}',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.brown800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Spacer(),
              pw.Divider(),
              pw.Center(
                child: pw.Text(
                  'Fecha de emisión: ${DateFormat('dd/MM/yyyy HH:mm').format(order.fechaHora)}',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    return pdf.save();
  }
}
