import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const TiaMapsApp());

const Color sandRose = Color(0xffe9a9a3);
const Color warmGold = Color(0xffddb979);
const LatLng demoCenter = LatLng(32.25, 37.25);

class TiaMapsApp extends StatelessWidget {
  const TiaMapsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xff11100f),
          colorScheme: ColorScheme.fromSeed(
            seedColor: sandRose,
            brightness: Brightness.dark,
          ),
          fontFamily: 'sans-serif',
        ),
        home: const FieldMapScreen(),
      );
}

class FieldMapScreen extends StatefulWidget {
  const FieldMapScreen({super.key});

  @override
  State<FieldMapScreen> createState() => _FieldMapScreenState();
}

class _FieldMapScreenState extends State<FieldMapScreen> {
  static const _storageKey = 'tia_maps_field_notes_v1';
  MapLibreMapController? _mapController;
  List<Map<String, dynamic>> _notes = [];
  bool _mapUnavailable = false;
  bool _styleLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadNotes();
    Future<void>.delayed(const Duration(seconds: 12), () {
      if (mounted && !_styleLoaded) {
        setState(() => _mapUnavailable = true);
      }
    });
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_storageKey);
    if (stored == null) return;
    try {
      final decoded = jsonDecode(stored) as List<dynamic>;
      if (mounted) {
        setState(() => _notes = decoded.cast<Map<String, dynamic>>());
      }
    } on FormatException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر قراءة دفتر الميدان المحلي.')),
        );
      }
    }
  }

  Future<void> _addNote() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة ملاحظة ميدانية'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'اسم الملاحظة'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, nameController.text.trim()),
            child: const Text('حفظ محلي'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (name == null || name.isEmpty) return;
    final center = _mapController?.cameraPosition?.target ?? demoCenter;
    final note = <String, dynamic>{
      'id': 'FIELD-${DateTime.now().millisecondsSinceEpoch}',
      'name': name,
      'latitude': center.latitude,
      'longitude': center.longitude,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'source_type': 'FIELD_NOTE',
      'is_mock': false,
      'visibility': 'local_only',
    };
    final updated = [..._notes, note];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(updated));
    if (mounted) setState(() => _notes = updated);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: _mapUnavailable
                  ? const _OfflineMapFallback()
                  : MapLibreMap(
                      styleString:
                          'https://tiles.openfreemap.org/styles/liberty',
                      initialCameraPosition: const CameraPosition(
                        target: demoCenter,
                        zoom: 7.6,
                      ),
                      onMapCreated: (controller) =>
                          _mapController = controller,
                      onStyleLoadedCallback: () {
                        if (mounted) {
                          setState(() {
                            _styleLoaded = true;
                            _mapUnavailable = false;
                          });
                        }
                      },
                    ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: _glass(
                      child: const ListTile(
                        leading: CircleAvatar(
                          backgroundColor: sandRose,
                          foregroundColor: Color(0xff241917),
                          child: Text('ت'),
                        ),
                        title: Text('خرائط تيا · TIA MAPS'),
                        subtitle: Text('دفتر ميداني يعمل محلياً'),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: _glass(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'تنبيه: نقاط الخريطة التدريبية SYNTHETIC / MOCK_DEMO، '
                              'وليست بيانات أثرية أو حرارية حقيقية.',
                              style: TextStyle(color: warmGold, fontSize: 12),
                            ),
                          ),
                          if (_mapUnavailable)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'الخلفية غير متاحة دون اتصال؛ يمكن متابعة دفتر '
                                'الميدان المحفوظ محلياً.',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ListTile(
                            title: const Text('ملاحظاتي المحلية'),
                            trailing: Text('${_notes.length}'),
                            dense: true,
                          ),
                          ..._notes.reversed.take(3).map(
                                (note) => ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.place_outlined),
                                  title: Text(note['name'] as String),
                                  subtitle: Text(
                                    '${(note['latitude'] as num).toStringAsFixed(4)}, '
                                    '${(note['longitude'] as num).toStringAsFixed(4)} · محلي',
                                  ),
                                ),
                              ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: FilledButton.icon(
                              onPressed: _addNote,
                              icon: const Icon(Icons.add_location_alt_outlined),
                              label: const Text('إضافة ملاحظة محلية'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _glass({required Widget child}) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xe61b1918),
            border: Border.all(color: Colors.white12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: child,
        ),
      );
}

class _OfflineMapFallback extends StatelessWidget {
  const _OfflineMapFallback();

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff42342e), Color(0xff171615), Color(0xff513b31)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Center(
          child: Text(
            'خريطة توضيحية · لا توجد بلاطات محلية',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
}
