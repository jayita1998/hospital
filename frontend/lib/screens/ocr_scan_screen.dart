import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api.dart';
import 'patient_form_screen.dart';

class OcrScanScreen extends StatefulWidget {
  final int hospitalId;
  const OcrScanScreen({super.key, required this.hospitalId});

  @override State<OcrScanScreen> createState()=>_OcrScanScreenState();
}

class _OcrScanScreenState extends State<OcrScanScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _bytes;
  bool _busy=false; String? _err;

  Future<void> _pick() async {
    try{
      final f = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
      if(f==null) return;
      _bytes = await f.readAsBytes();
      setState((){ _err=null; });
    }catch(e){ setState(()=>_err=e.toString()); }
  }

  Future<void> _run() async {
    if(_bytes==null){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose an image first')));
      return;
    }
    setState(()=>_busy=true);
    try{
      final r = await Api.ocr(_bytes!, filename: 'sticker.jpg');
      if(!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder:(_)=>PatientFormScreen(
        hospitalId: widget.hospitalId,
        initial: {
          'name': r['name'],
          'gender': r['sex'],
          'dob': r['dob'],
          'm_number': r['m_number'],
          'a_number': r['a_number'],
        },
      )));
    }catch(e){ setState(()=>_err=e.toString()); }
    finally{ if(mounted) setState(()=>_busy=false); }
  }

  @override Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Sticker')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children:[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.upload_file),
              label: const Text('Choose Image'),
              onPressed: _busy ? null : _pick,
            ),
          ),
          const SizedBox(height:12),
          Expanded(
            child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _bytes==null ? const Text('No image') : Image.memory(_bytes!, fit: BoxFit.contain),
            ),
          ),
          if(_err!=null)...[const SizedBox(height:8), Text(_err!, style: const TextStyle(color: Colors.red))],
          const SizedBox(height:12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _busy?null:_run,
              child: _busy ? const CircularProgressIndicator(color: Colors.white) : const Text('Scan'),
            ),
          ),
        ]),
      ),
    );
  }
}
