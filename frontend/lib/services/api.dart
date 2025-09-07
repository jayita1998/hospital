import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class Api {
  static const String baseUrl = '/api';

  static Uri _u(String p, {Map<String, String>? q}) =>
      Uri.parse('$baseUrl$p').replace(queryParameters: q);

  static Future<List<Map<String, dynamic>>> hospitals() async {
    final r = await http.get(_u('/hospitals/'), headers: {'Accept': 'application/json'});
    if (r.statusCode == 200) {
      return (json.decode(r.body) as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    }
    throw Exception('Hospitals HTTP ${r.statusCode}');
  }

  static Future<List<Map<String, dynamic>>> icd() async {
    final r = await http.get(_u('/icd/'), headers: {'Accept': 'application/json'});
    if (r.statusCode == 200) {
      return (json.decode(r.body) as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    }
    throw Exception('ICD HTTP ${r.statusCode}');
  }

  static Future<Map<String, dynamic>> ocr(Uint8List bytes, {String filename='scan.jpg'}) async {
    final req = http.MultipartRequest('POST', _u('/ocr/'));
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final resp = await req.send();
    final r = await http.Response.fromStream(resp);
    if (r.statusCode == 200) {
      return Map<String, dynamic>.from(json.decode(r.body));
    }
    throw Exception('OCR HTTP ${r.statusCode}: ${r.body}');
  }

  static Future<Map<String, dynamic>> createPatient(Map<String, dynamic> body) async {
    final r = await http.post(_u('/patients/'),
      headers: {'Content-Type':'application/json'},
      body: json.encode(body));
    if (r.statusCode == 201 || r.statusCode == 200) {
      return Map<String, dynamic>.from(json.decode(r.body));
    }
    throw Exception('Create patient HTTP ${r.statusCode}: ${r.body}');
  }

  static Future<List<Map<String, dynamic>>> patientsActive() async {
    final r = await http.get(_u('/patients/active'), headers: {'Accept':'application/json'});
    if (r.statusCode == 200) {
      return (json.decode(r.body) as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    }
    throw Exception('Active patients HTTP ${r.statusCode}');
  }

  static Future<List<Map<String, dynamic>>> patientsDischarged() async {
    final r = await http.get(_u('/patients/discharged'), headers: {'Accept':'application/json'});
    if (r.statusCode == 200) {
      return (json.decode(r.body) as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    }
    throw Exception('Discharged patients HTTP ${r.statusCode}');
  }

  static Future<void> discharge(int id) async {
    final r = await http.put(_u('/patients/$id/discharge'));
    if (r.statusCode != 200) {
      throw Exception('Discharge failed ${r.statusCode}');
    }
  }
}
