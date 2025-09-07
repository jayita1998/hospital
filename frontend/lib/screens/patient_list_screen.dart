import 'package:flutter/material.dart';
import '../services/api.dart';

class PatientListScreen extends StatefulWidget {
  final int hospitalId;
  const PatientListScreen({super.key, required this.hospitalId});
  @override State<PatientListScreen> createState()=>_PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<Map<String,dynamic>> _active=[]; List<Map<String,dynamic>> _discharged=[];
  bool _la=false,_ld=false; String? _ea,_ed;

  @override void initState(){super.initState(); _tabs=TabController(length:2,vsync:this); _loadAll();}
  @override void dispose(){_tabs.dispose(); super.dispose();}

  Future<void> _loadActive() async {
    setState(()=>_la=true);
    try{
      final items = await Api.patientsActive();
      setState(()=>_active = items.where((p)=>p['hospital_id']==widget.hospitalId).toList());
    }catch(e){ setState(()=>_ea = e.toString()); } 
    finally{ if(mounted) setState(()=>_la=false); }
  }

  Future<void> _loadDischarged() async {
    setState(()=>_ld=true);
    try{
      final items = await Api.patientsDischarged();
      setState(()=>_discharged = items.where((p)=>p['hospital_id']==widget.hospitalId).toList());
    }catch(e){ setState(()=>_ed = e.toString()); } 
    finally{ if(mounted) setState(()=>_ld=false); }
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadActive(), _loadDischarged()]);
  }

  Future<void> _discharge(int id) async {
    try{
      await Api.discharge(id);
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Patient discharged')));
      await _loadAll();
    }catch(e){
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  Widget _tile(Map<String,dynamic> p, {bool canDischarge=false}){
    final name = (p['name'] ?? '(no name)').toString();
    final gender = (p['sex'] ?? '-').toString();
    final dob = (p['dob'] ?? '-').toString();
    final mnum = (p['m_number'] ?? '-').toString();
    final anum = (p['a_number'] ?? '-').toString();
    final adm = (p['admission_date'] ?? '-').toString();
    final icd = (p['icd_code'] ?? '-').toString();
    final id = p['id'] as int? ?? 0;

    return Card(
      margin: const EdgeInsets.symmetric(vertical:6, horizontal:8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(name, style: const TextStyle(fontSize:16, fontWeight: FontWeight.w600))),
                if(canDischarge)
                  TextButton.icon(
                    onPressed: ()=>_discharge(id),
                    icon: const Icon(Icons.logout),
                    label: const Text('Discharge'),
                  ),
              ],
            ),
            const SizedBox(height:6),
            Wrap(spacing:16, runSpacing:6, children: [
              _kv('Gender', gender),
              _kv('DOB', dob),
              _kv('M#', mnum),
              _kv('A#', anum),
              _kv('Adm Date', adm),
              _kv('ICD', icd),
              _kv('ID', id.toString()),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v)=> Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$k: ', style: const TextStyle(fontWeight: FontWeight.w600)),
      Text(v),
    ],
  );

  @override Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: Text('Patients (Hospital ${widget.hospitalId})'),
        bottom: TabBar(controller: _tabs, tabs: const [
          Tab(text:'Active'),
          Tab(text:'Discharged'),
        ]),
        actions: [
          IconButton(onPressed: _loadAll, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: TabBarView(controller: _tabs, children: [
        _la ? const Center(child:CircularProgressIndicator()) :
          _ea!=null ? Center(child: Text(_ea!)) :
          _active.isEmpty ? const Center(child: Text('No active patients')) :
          ListView.builder(
            itemCount: _active.length,
            itemBuilder: (_,i)=>_tile(_active[i], canDischarge: true),
          ),
        _ld ? const Center(child:CircularProgressIndicator()) :
          _ed!=null ? Center(child: Text(_ed!)) :
          _discharged.isEmpty ? const Center(child: Text('No discharged patients')) :
          ListView.builder(
            itemCount: _discharged.length,
            itemBuilder: (_,i)=>_tile(_discharged[i]),
          ),
      ]),
    );
  }
}
