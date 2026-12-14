import 'package:material_ui/material_ui.dart';
import 'package:lepanio/battery/battery_monitor.dart';
import 'package:lepanio/battery/battery_stream_state.dart';
import 'package:lepanio/ui/animated_battery_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LepanioApp());
}

class LepanioApp extends StatelessWidget {
  const LepanioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lepanio Battery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF060806),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF39FF14),
          secondary: Color(0xFF00E5FF),
          surface: Color(0xFF121612),
        ),
      ),
      home: const BatteryDashboard(),
    );
  }
}

class BatteryDashboard extends StatelessWidget {
  const BatteryDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final stream = BatteryMonitor.instance.watch();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF060806),
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        title: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFF39FF14), Color(0xFF00E5FF)],
          ).createShader(bounds),
          child: const Text(
            'Battery',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: StreamBuilder<BatteryStreamState>(
        stream: stream,
        builder: (context, frame) {
          final state = frame.data;

          if (state == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.error != null && !state.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(state.error!, textAlign: TextAlign.center),
              ),
            );
          }

          return AnimatedBatteryView(state: state);
        },
      ),
    );
  }
}