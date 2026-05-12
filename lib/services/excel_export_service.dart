// lib/services/excel_export_service.dart
// Generates Excel (.xlsx) reports for projects

import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/project_model.dart';
import '../models/room_model.dart';

class ExcelExportService {
  final _fmt = NumberFormat('#,##0.00');
  final _dateFmt = DateFormat('dd MMM yyyy');

  Future<String> exportProject(Project project, List<Room> rooms) async {
    final excel = Excel.createExcel();

    // Remove default sheet
    excel.delete('Sheet1');

    _buildSummarySheet(excel, project, rooms);
    _buildDetailsSheet(excel, project, rooms);

    // Save file
    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'PlasterPro_${project.name.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd').format(DateTime.now())}.xlsx';
    final filePath = '${dir.path}/$fileName';

    final bytes = excel.save();
    if (bytes == null) throw Exception('Failed to generate Excel file');

    final file = File(filePath);
    await file.writeAsBytes(bytes);

    return filePath;
  }

  void _buildSummarySheet(Excel excel, Project project, List<Room> rooms) {
    final sheet = excel['Project Summary'];
    excel.setDefaultSheet('Project Summary');

    // Header style
    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1A6B3C'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      fontSize: 12,
    );
    final labelStyle = CellStyle(bold: true, fontSize: 11);
    final accentStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#F5F5F5'),
      fontSize: 11,
    );

    int row = 0;

    // Title
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
      ..value = TextCellValue('PLASTER PRO — PROJECT REPORT')
      ..cellStyle = CellStyle(bold: true, fontSize: 16);
    sheet.merge(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
        CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row));
    row++;
    row++;

    // Project details section
    void addRow(String label, String value) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue(label)
        ..cellStyle = labelStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        ..value = TextCellValue(value);
      row++;
    }

    addRow('Project Name:', project.name);
    addRow('Client:', project.clientName.isEmpty ? '—' : project.clientName);
    addRow('Type:', project.buildingType);
    addRow('Material:', project.materialType);
    addRow('Date:', _dateFmt.format(project.date));
    if (project.notes.isNotEmpty) addRow('Notes:', project.notes);
    row++;

    // Summary totals header
    final headers = ['Metric', 'Area (sq ft)'];
    for (int i = 0; i < headers.length; i++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row))
        ..value = TextCellValue(headers[i])
        ..cellStyle = headerStyle;
    }
    row++;

    void addSummaryRow(String label, double value, {bool isTotal = false}) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue(label)
        ..cellStyle = isTotal ? accentStyle : CellStyle();
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        ..value = DoubleCellValue(value)
        ..cellStyle = isTotal ? accentStyle : CellStyle();
      row++;
    }

    addSummaryRow('Total Wall Area', project.totalWallArea);
    addSummaryRow('Total Ceiling Area', project.totalCeilingArea);
    addSummaryRow('Total Deduction Area', project.totalDeductionArea);
    addSummaryRow('Net Plaster Area', project.netPlasterArea, isTotal: true);
    row++;

    // Budget section
    if (project.initialPricePerSqft > 0) {
      addRow('Initial Rate (₹/sqft):',
          '₹${_fmt.format(project.initialPricePerSqft)}');
      addRow('Estimated Budget:',
          '₹${_fmt.format(project.estimatedBudget)}');
    }
    if (project.finalPricePerSqft > 0) {
      addRow(
          'Final Rate (₹/sqft):', '₹${_fmt.format(project.finalPricePerSqft)}');
      addRow('Final Budget:', '₹${_fmt.format(project.finalBudget)}');
    }
    row++;
    addRow('Total Rooms:', '${rooms.length}');

    // Column widths
    sheet.setColumnWidth(0, 25);
    sheet.setColumnWidth(1, 20);
  }

  void _buildDetailsSheet(Excel excel, Project project, List<Room> rooms) {
    final sheet = excel['Room Details'];

    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1A6B3C'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );
    final subHeaderStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#E8F5E9'),
    );
    final deductStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('#D32F2F'),
    );

    int row = 0;

    // Column headers
    final cols = [
      'Room',
      'Description',
      'Width (ft)',
      'Height (ft)',
      'Area (sqft)',
      'Notes'
    ];
    for (int i = 0; i < cols.length; i++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row))
        ..value = TextCellValue(cols[i])
        ..cellStyle = headerStyle;
    }
    row++;

    for (final room in rooms) {
      // Room sub-header
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue(room.roomName.toUpperCase())
        ..cellStyle = subHeaderStyle;
      sheet.merge(
          CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
          CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row));
      row++;

      // Dimensions row
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue(room.roomName);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        ..value = TextCellValue(
            'L×W×H: ${room.lengthFt.toStringAsFixed(1)}×${room.widthFt.toStringAsFixed(1)}×${room.heightFt.toStringAsFixed(1)} ft');
      row++;

      // Walls
      if (room.walls.isNotEmpty) {
        for (final wall in room.walls) {
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
            ..value = TextCellValue(room.roomName);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
            ..value = TextCellValue(wall.label);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
            ..value = DoubleCellValue(wall.widthFt);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
            ..value = DoubleCellValue(wall.heightFt);
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
            ..value = DoubleCellValue(wall.area);
          row++;
        }
      } else {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          ..value = TextCellValue(room.roomName);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          ..value = TextCellValue('Wall Area (auto)');
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
          ..value = DoubleCellValue(room.autoWallArea);
        row++;
      }

      // Ceiling
      if (room.includeCeiling) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          ..value = TextCellValue(room.roomName);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          ..value = TextCellValue('Ceiling');
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
          ..value = DoubleCellValue(room.ceilingArea);
        row++;
      }

      // Deductions
      for (final ded in room.deductions) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          ..value = TextCellValue(room.roomName);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          ..value = TextCellValue('(-) ${ded.type} ×${ded.quantity}')
          ..cellStyle = deductStyle;
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
          ..value = DoubleCellValue(ded.widthFt)
          ..cellStyle = deductStyle;
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
          ..value = DoubleCellValue(ded.heightFt)
          ..cellStyle = deductStyle;
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
          ..value = DoubleCellValue(-ded.totalArea)
          ..cellStyle = deductStyle;
        row++;
      }

      // Room net
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        ..value = TextCellValue('Net Area')
        ..cellStyle = CellStyle(bold: true);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
        ..value = DoubleCellValue(room.netArea)
        ..cellStyle = CellStyle(bold: true);
      row++;
      row++; // spacer
    }

    // Set column widths
    sheet.setColumnWidth(0, 18);
    sheet.setColumnWidth(1, 30);
    sheet.setColumnWidth(2, 12);
    sheet.setColumnWidth(3, 12);
    sheet.setColumnWidth(4, 14);
    sheet.setColumnWidth(5, 20);
  }

  // Share the exported file
  Future<void> shareFile(String filePath) async {
    await Share.shareXFiles([XFile(filePath)],
        text: 'PlasterPro Project Report');
  }
}
