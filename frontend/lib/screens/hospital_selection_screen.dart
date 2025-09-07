import 'package:flutter/material.dart';
import '../services/api.dart';
import 'ocr_scan_screen.dart';
import 'patient_form_screen.dart';
import 'patient_list_screen.dart';

class HospitalSelectionScreen extends StatefulWidget {
  const HospitalSelectionScreen({super.key});
  @override State<HospitalSelectionScreen> createState()=>_HospitalSelectionScreenState();
}

class _HospitalSelectionScreenState extends State<HospitalSelectionScreen> {
  List<Map<String,dynamic>> hospitals=[];
  int? selectedHospitalId;
  bool loading=false; String? error;

  @override void initState(){super.initState(); _load();}
  Future<void> _load() async {
    setState(()=>loading=true);
    try { hospitals = await Api.hospitals(); }
    catch(e){ error = e.toString(); }
    finally{ if(mounted) setState(()=>loading=false); }
  }

  void _guard(VoidCallback go){
    if(selectedHospitalId==null){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a hospital')));
    } else { go(); }
  }

  @override Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(title: const Text('Select Hospital')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children:[
          if(loading) const LinearProgressIndicator(),
          const SizedBox(height:12),
          DropdownButtonFormField<int>(
            value:selectedHospitalId, isExpanded:true, hint: const Text('Choose Hospital'),
            items: hospitals.map((h)=>DropdownMenuItem<int>(value:h['id'] as int, child: Text(h['name'].toString()))).toList(),
            onChanged: loading?null:(v)=>setState(()=>selectedHospitalId=v),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          const SizedBox(height:16),
          Row(children:[
            Expanded(child: ElevatedButton(
              onPressed: loading?null:()=>_guard(()=>Navigator.push(context, MaterialPageRoute(
                builder:(_)=> OcrScanScreen(hospitalId: selectedHospitalId!),
              ))),
              child: const Text('Scan'),
            )),
            const SizedBox(width:12),
            Expanded(child: OutlinedButton(
              onPressed: loading?null:()=>_guard(()=>Navigator.push(context, MaterialPageRoute(
                builder:(_)=> PatientFormScreen(hospitalId: selectedHospitalId!),
              ))),
              child: const Text('Continue'),
            )),
          ]),
          const SizedBox(height:8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: loading?null:()=>_guard(()=>Navigator.push(context, MaterialPageRoute(
                builder:(_)=> PatientListScreen(hospitalId: selectedHospitalId!),
              ))),
              icon: const Icon(Icons.list_alt),
              label: const Text('View Patients'),
            ),
          ),
        ]),
      ),
    );
  }
}
