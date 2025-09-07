import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api.dart';

class PatientFormScreen extends StatefulWidget {
  final int hospitalId;
  final Map<String, dynamic>? initial;
  const PatientFormScreen({super.key, required this.hospitalId, this.initial});

  @override State<PatientFormScreen> createState()=>_PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _dob = TextEditingController();
  final _adm = TextEditingController();
  final _m = TextEditingController();
  final _a = TextEditingController();
  String? _gender = 'Male';
  List<Map<String,dynamic>> _icd=[]; String? _icdSel;
  bool _loadingICD=false; bool _saving=false; String? _errICD;

  @override void initState(){
    super.initState();
    final init = widget.initial ?? {};
    _name.text = (init['name'] ?? '').toString();
    _dob.text = (init['dob'] ?? '').toString();
    if(init['gender']!=null) _gender = init['gender'] as String?;
    if(init['m_number']!=null) _m.text = init['m_number'].toString();
    if(init['a_number']!=null) _a.text = init['a_number'].toString();
    _loadICD();
  }
  @override void dispose(){ _name.dispose(); _dob.dispose(); _adm.dispose(); _m.dispose(); _a.dispose(); super.dispose(); }

  Future<void> _loadICD() async {
    setState(()=>_loadingICD=true);
    try{ _icd = await Api.icd(); }
    catch(e){ _errICD = e.toString(); }
    finally{ if(mounted) setState(()=>_loadingICD=false); }
  }

  Future<void> _pick(TextEditingController t,{bool iso=false}) async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: now, firstDate: DateTime(now.year-10), lastDate: DateTime(now.year+1));
    if(d!=null){ t.text = iso ? DateFormat('yyyy-MM-dd').format(d) : DateFormat('dd/MM/yyyy').format(d); }
  }

  Future<void> _save() async {
    if(!_formKey.currentState!.validate()) return;
    setState(()=>_saving=true);
    try{
      await Api.createPatient({
        "hospital_id": widget.hospitalId,
        "name": _name.text.trim(),
        "sex": _gender,
        "dob": _dob.text.trim().isEmpty ? null : _dob.text.trim(),
        "m_number": _m.text.trim(),
        "a_number": _a.text.trim(),
        "admission_date": _adm.text.trim().isEmpty ? null : _adm.text.trim(),
        "icd_code": _icdSel,
      });
      if(!mounted) return;
      Navigator.pushReplacementNamed(context, '/patients', arguments: widget.hospitalId);
    }catch(e){
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }finally{
      if(mounted) setState(()=>_saving=false);
    }
  }

  @override Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(title: const Text('Patient Form')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(16), children:[
          Text('Hospital ID: ${widget.hospitalId}'),
          const SizedBox(height:12),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText:'Name', border: OutlineInputBorder()),
            validator: (v)=>(v==null||v.trim().isEmpty)?'Required':null),
          const SizedBox(height:12),
          DropdownButtonFormField<String>(
            value: _gender,
            items: const [
              DropdownMenuItem(value:'Male', child: Text('Male')),
              DropdownMenuItem(value:'Female', child: Text('Female')),
              DropdownMenuItem(value:'Other', child: Text('Other')),
            ],
            onChanged: (v)=>setState(()=>_gender=v),
            decoration: const InputDecoration(labelText:'Gender', border: OutlineInputBorder()),
          ),
          const SizedBox(height:12),
          TextFormField(
            controller: _dob, readOnly: true,
            decoration: InputDecoration(
              labelText:'DOB (DD/MM/YYYY)',
              suffixIcon: IconButton(icon: const Icon(Icons.calendar_today), onPressed: ()=>_pick(_dob)),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height:12),
          TextFormField(
            controller: _adm, readOnly: true,
            decoration: InputDecoration(
              labelText:'Date of Admission (YYYY-MM-DD)',
              suffixIcon: IconButton(icon: const Icon(Icons.calendar_today), onPressed: ()=>_pick(_adm, iso:true)),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height:12),
          TextFormField(
            controller:_m,
            decoration: const InputDecoration(labelText:'M#', border: OutlineInputBorder()),
            validator: (v)=>(v==null||v.trim().isEmpty)?'Required':null),
          const SizedBox(height:12),
          TextFormField(
            controller:_a,
            decoration: const InputDecoration(labelText:'A#', border: OutlineInputBorder()),
            validator: (v)=>(v==null||v.trim().isEmpty)?'Required':null),
          const SizedBox(height:12),
          _loadingICD ? const Center(child:CircularProgressIndicator()) :
            DropdownButtonFormField<String>(
              value:_icdSel, isExpanded:true,
              items: _icd.map((c)=>DropdownMenuItem<String>(
                value: (c['code'] ?? '').toString(),
                child: Text("${c['code']} - ${c['description']}"),
              )).toList(),
              onChanged: (v)=>setState(()=>_icdSel=v),
              decoration: const InputDecoration(labelText:'ICD Code', border: OutlineInputBorder()),
            ),
          if(_errICD!=null)...[const SizedBox(height:8), Text(_errICD!, style: const TextStyle(color: Colors.red))],
          const SizedBox(height:16),
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Save'),
            ),
          ),
        ]),
      ),
    );
  }
}
