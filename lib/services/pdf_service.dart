import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';

class PdfService {
  static Future<bool> generateProjectReport({
    required BuildContext context,
    required String projectId,
    required String projectName,
    required Map<String, dynamic> projectData,
    List<File>? finalImages,
  }) async {
    try {
      // ✅ Font — koi file nahi chahiye
      final ttf = await PdfGoogleFonts.notoSansRegular();
      final ttfBold = await PdfGoogleFonts.notoSansBold();

      final pdf = pw.Document();

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      final uid = user.uid;

      final results = await Future.wait([
        FirebaseFirestore.instance
            .collection("users").doc(uid)
            .collection("projects").doc(projectId)
            .collection("materials")
            .get(const GetOptions(source: Source.serverAndCache)),
        FirebaseFirestore.instance
            .collection("users").doc(uid)
            .collection("projects").doc(projectId)
            .collection("labor")
            .get(const GetOptions(source: Source.serverAndCache)),
      ]).timeout(const Duration(seconds: 15),
          onTimeout: () => throw Exception("Connection timeout"));

      var materialsSnap = results[0] as QuerySnapshot;
      var laborSnap = results[1] as QuerySnapshot;

      // Images
      List<pw.Widget> imageWidgets = [];
      if (finalImages != null && finalImages.isNotEmpty) {
        for (var imgFile in finalImages) {
          if (await imgFile.exists()) {
            final bytes = await imgFile.readAsBytes();
            imageWidgets.add(pw.Container(
              height: 300, width: 450,
              margin: const pw.EdgeInsets.only(bottom: 20),
              child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.cover),
            ));
          }
        }
      }

      // PDF build
      pdf.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Text("SMARTBUILD CONSTRUCTION REPORT",
              style: pw.TextStyle(font: ttfBold, fontSize: 20,
                  fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
          pw.Container(height: 2, color: PdfColors.blue900,
              margin: const pw.EdgeInsets.symmetric(vertical: 10)),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text("Project: $projectName",
                    style: pw.TextStyle(font: ttfBold, fontSize: 16)),
                pw.Text("Client: ${projectData['client'] ?? 'Not Specified'}",
                    style: pw.TextStyle(font: ttf, fontSize: 12)),
                pw.Text("Phone: ${projectData['phone'] ?? 'N/A'}",
                    style: pw.TextStyle(font: ttf, fontSize: 12)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text(
                    "Date: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}",
                    style: pw.TextStyle(font: ttf, fontSize: 12)),
                pw.Text(
                    "Status: ${(projectData['status'] ?? 'active') == 'completed' ? 'COMPLETED' : 'IN PROGRESS'}",
                    style: pw.TextStyle(font: ttfBold,
                        color: (projectData['status'] ?? 'active') == 'completed'
                            ? PdfColors.green : PdfColors.orange)),
              ]),
            ],
          ),
          pw.SizedBox(height: 30),
          pw.Text("1. FINANCIAL SUMMARY",
              style: pw.TextStyle(font: ttfBold, fontSize: 14)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headerStyle: pw.TextStyle(font: ttfBold),
            cellStyle: pw.TextStyle(font: ttf),
            data: [
              ['Financial Metric', 'Amount (PKR)'],
              ['Total Budget', "Rs. ${projectData['budget'] ?? 0}"],
              ['Total Expenses', "Rs. ${projectData['spent'] ?? 0}"],
              ['Remaining', "Rs. ${(projectData['budget'] ?? 0) - (projectData['spent'] ?? 0)}"],
            ],
          ),
          pw.SizedBox(height: 30),
          pw.Text("2. MATERIAL CONSUMPTION",
              style: pw.TextStyle(font: ttfBold, fontSize: 14)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            headerStyle: pw.TextStyle(font: ttfBold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
            cellStyle: pw.TextStyle(font: ttf),
            data: [
              ['Item', 'Quantity', 'Cost'],
              ...materialsSnap.docs.map((doc) {
                var d = doc.data() as Map<String, dynamic>;
                return [
                  d['name'] ?? 'N/A',
                  d['quantity']?.toString() ?? '0',
                  "Rs. ${d['totalPrice'] ?? 0}"
                ];
              }),
            ],
          ),
          pw.SizedBox(height: 30),
          pw.Text("3. LABOR & WORKFORCE",
              style: pw.TextStyle(font: ttfBold, fontSize: 14)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            headerStyle: pw.TextStyle(font: ttfBold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
            cellStyle: pw.TextStyle(font: ttf),
            data: [
              ['Worker', 'Role', 'Total Paid'],
              ...laborSnap.docs.map((doc) {
                var d = doc.data() as Map<String, dynamic>;
                return [
                  d['name'] ?? 'N/A',
                  d['role'] ?? 'Worker',
                  "Rs. ${d['totalEarned'] ?? 0}"
                ];
              }),
            ],
          ),
          if (imageWidgets.isNotEmpty) ...[
            pw.SizedBox(height: 30),
            pw.Text("4. PROJECT PHOTOS",
                style: pw.TextStyle(font: ttfBold, fontSize: 14)),
            pw.SizedBox(height: 10),
            ...imageWidgets,
          ],
        ],
        footer: (context) => pw.Column(children: [
          pw.Divider(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text("Generated by SmartBuild App",
                  style: pw.TextStyle(font: ttf, fontSize: 8,
                      color: PdfColors.grey600)),
              pw.Text("Page ${context.pageNumber} of ${context.pagesCount}",
                  style: pw.TextStyle(font: ttf, fontSize: 8,
                      color: PdfColors.grey600)),
            ],
          ),
        ]),
      ));

      // ✅ Downloads folder mein save karo
      final bytes = await pdf.save();
      final filename =
          "SmartBuild_${projectName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf";

      final downloadsDir = Directory('/storage/emulated/0/Download');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }
      final savedFile = File('${downloadsDir.path}/$filename');
      await savedFile.writeAsBytes(bytes);

      print("✅ PDF saved: ${savedFile.path}");

      // ✅ Share karo
      await Share.shareXFiles(
        [XFile(savedFile.path)],
        subject: "SmartBuild Report - $projectName",
      );

      return true;
    } catch (e) {
      // Screen pe error dikhao
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('PDF Error'),
          content: Text(e.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            )
          ],
        ),
      );
      return false;
    }
  }
}