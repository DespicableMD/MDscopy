import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import '../widgets/mask_editor.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<PlatformFile>? pickedFiles;
  String backendBase = "http://127.0.0.1:8000"; // change if backend on another address
  Map<String, dynamic>? sessionData;
  bool uploading = false;

  Future<void> pickImages() async {
    FilePickerResult? res = await FilePicker.platform.pickFiles(allowMultiple: true, type: FileType.image);
    if (res == null) return;
    if (res.files.length > 3) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("РњРѕР»СЏ, РёР·Р±РµСЂРё РґРѕ 3 РёР·РѕР±СЂР°Р¶РµРЅРёСЏ.")));
      return;
    }
    setState(() {
      pickedFiles = res.files;
    });
  }

  Future<void> upload() async {
    if (pickedFiles == null || pickedFiles!.isEmpty) return;
    setState(() => uploading = true);
    var uri = Uri.parse('$backendBase/sessions/');
    var request = http.MultipartRequest('POST', uri);
    request.fields['name'] = 'local_session';
    for (final f in pickedFiles!) {
      request.files.add(await http.MultipartFile.fromPath('files', f.path!, filename: f.name));
    }
    var streamed = await request.send();
    var resp = await http.Response.fromStream(streamed);
    if (resp.statusCode == 201) {
      setState(() {
        sessionData = json.decode(resp.body);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("РљР°С‡РІР°РЅРµС‚Рѕ РЅРµСѓСЃРїРµС€РЅРѕ: ${resp.body}")));
    }
    setState(() => uploading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: Text("MDscope")),
        body: Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            children: [
              ElevatedButton(
                onPressed: pickImages,
                child: Text("РР·Р±РµСЂРё СЃРЅРёРјРєРё (1-3)"),
              ),
              SizedBox(height: 8),
              if (pickedFiles != null) ...[
                Text("РР·Р±СЂР°РЅРё: ${pickedFiles!.map((e) => e.name).join(', ')}"),
                SizedBox(height: 8),
                ElevatedButton(onPressed: uploading ? null : upload, child: Text(uploading ? "РљР°С‡Рё..." : "РљР°С‡Рё РЅР° Р±РµРєРµРЅРґ"))
              ],
              SizedBox(height: 12),
              Expanded(child: buildResults())
            ],
          ),
        ));
  }

  Widget buildResults() {
    if (sessionData == null) {
      return Center(child: Text("РќСЏРјР° СЃРµСЃРёСЏ"));
    }
    List imgs = sessionData!['images'];
    return ListView.builder(
      itemCount: imgs.length,
      itemBuilder: (context, i) {
        final img = imgs[i];
        final imageUrl = backendBase + img['image_url'];
        final maskUrl = backendBase + img['mask_url'];
        return Card(
          child: Padding(
            padding: EdgeInsets.all(8),
            child: Column(
              children: [
                Text("РР·РѕР±СЂР°Р¶РµРЅРёРµ ${i+1}: area_mm2=${img['area_mm2'].toStringAsFixed(2)} mean_sat=${img['mean_hsv_saturation'].toStringAsFixed(1)}"),
                SizedBox(height: 8),
                FutureBuilder<Uint8List>(
                  future: _fetchBytes(imageUrl),
                  builder: (context, snapImg) {
                    if (!snapImg.hasData) return SizedBox(height:200, child: Center(child:CircularProgressIndicator()));
                    return FutureBuilder<Uint8List>(
                      future: _fetchBytes(maskUrl),
                      builder: (context, snapMask) {
                        if (!snapMask.hasData) {
                          return Stack(
                            children: [
                              Image.memory(snapImg.data!),
                              Positioned.fill(child: Center(child: CircularProgressIndicator())),
                            ],
                          );
                        }
                        return MaskEditor(
                          imageBytes: snapImg.data!,
                          maskBytes: snapMask.data!,
                          onMaskUpdated: (Uint8List updatedMaskPng) async {
                            var uri = Uri.parse('$backendBase/sessions/${sessionData!['session_id']}/images/${img['image_id']}/mask');
                            var req = http.MultipartRequest('PUT', uri);
                            req.files.add(http.MultipartFile.fromBytes('mask_file', updatedMaskPng, filename: 'mask.png'));
                            var streamed = await req.send();
                            var resp = await http.Response.fromStream(streamed);
                            if (resp.statusCode == 200) {
                              var updated = json.decode(resp.body);
                              setState(() {
                                img['mask_url'] = updated['mask_url'];
                                img['area_mm2'] = updated['area_mm2'];
                                img['mean_hsv_saturation'] = updated['mean_hsv_saturation'];
                              });
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("РњР°СЃРєР°С‚Р° Рµ РѕР±РЅРѕРІРµРЅР°")));
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("РђРєС‚СѓР°Р»РёР·Р°С†РёСЏС‚Р° РЅРµСѓСЃРїРµС€РЅР°: ${resp.body}")));
                            }
                          },
                        );
                      },
                    );
                  },
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Future<Uint8List> _fetchBytes(String url) async {
    final r = await http.get(Uri.parse(url));
    if (r.statusCode != 200) throw Exception("Failed to get $url");
    return r.bodyBytes;
  }
}
