import 'package:flutter/material.dart';
import 'screens/hospital_selection_screen.dart';
import 'screens/patient_list_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hospital System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: const HospitalSelectionScreen(),
      routes: {
        '/patients': (ctx) {
          final arg = ModalRoute.of(ctx)!.settings.arguments as int;
          return PatientListScreen(hospitalId: arg);
        },
      },
    );
  }
}
