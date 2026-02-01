import "dart:typed_data";
import "dart:ui" as ui;
import "package:flutter/material.dart";

class MaskEditor extends StatefulWidget {
  final Uint8List imageBytes;
  final Uint8List maskBytes;
  final Function(Uint8List) onMaskUpdated;
  MaskEditor({required this.imageBytes, required this.maskBytes, required this.onMaskUpdated});

  @override
  _MaskEditorState createState() => _MaskEditorState();
}

class _MaskEditorState extends State<MaskEditor> {
  ui.Image? baseImage;
  ui.Image? maskImage;
  double brushSize = 20.0;
  bool isEraser = false;
  List<Offset> currentStroke = [];
  GlobalKey _paintKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<void> _loadImages() async {
    baseImage = await decodeImageFromList(widget.imageBytes);
    maskImage = await decodeImageFromList(widget.maskBytes);
    setState(() {});
  }

  void _onPanStart(DragStartDetails d) {
    RenderBox box = _paintKey.currentContext!.findRenderObject() as RenderBox;
    Offset local = box.globalToLocal(d.globalPosition);
    setState(() {
      currentStroke = [local];
    });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    RenderBox box = _paintKey.currentContext!.findRenderObject() as RenderBox;
    Offset local = box.globalToLocal(d.globalPosition);
    setState(() {
      currentStroke.add(local);
    });
  }

  void _onPanEnd(DragEndDetails d) {
    _stampStrokeToMask();
    setState(() {
      currentStroke = [];
    });
  }

  void _stampStrokeToMask() async {
    if (maskImage == null || baseImage == null) return;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();

    canvas.drawImage(maskImage!, Offset.zero, Paint());
    paint.color = isEraser ? Colors.black : Colors.white;
    paint.style = PaintingStyle.fill;

    for (int i = 0; i < currentStroke.length; i++) {
      final p = currentStroke[i];
      canvas.drawCircle(p, brushSize, paint);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(maskImage!.width, maskImage!.height);
    final pngBytes = await img.toByteData(format: ui.ImageByteFormat.png);
    if (pngBytes == null) return;

    final newUi = await decodeImageFromList(pngBytes.buffer.asUint8List());
    setState(() {
      maskImage = newUi;
    });
  }

  Future<void> _sendMaskToServer() async {
    if (maskImage == null) return;
    final png = await maskImage!.toByteData(format: ui.ImageByteFormat.png);
    if (png == null) return;
    widget.onMaskUpdated(png.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    if (baseImage == null || maskImage == null) {
      return SizedBox(height: 250, child: Center(child: CircularProgressIndicator()));
    }
    return Column(
      children: [
        Container(
          key: _paintKey,
          width: baseImage!.width.toDouble().clamp(100.0, MediaQuery.of(context).size.width),
          child: GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            child: Stack(
              children: [
                CustomPaint(
                  size: Size(baseImage!.width.toDouble(), baseImage!.height.toDouble()),
                  painter: ImagePainter(baseImage!),
                ),
                Opacity(
                  opacity: 0.45,
                  child: CustomPaint(
                    size: Size(maskImage!.width.toDouble(), maskImage!.height.toDouble()),
                    painter: ImagePainter(maskImage!, tint: Colors.red),
                  ),
                ),
                CustomPaint(
                  size: Size(baseImage!.width.toDouble(), baseImage!.height.toDouble()),
                  painter: StrokePainter(currentStroke, brushSize, isEraser),
                ),
              ],
            ),
          ),
        ),
        Row(
          children: [
            Text("Brush"),
            Slider(value: brushSize, min: 4, max: 80, onChanged: (v) => setState(()=>brushSize=v)),
            IconButton(onPressed: () => setState(()=>isEraser=false), icon: Icon(Icons.brush, color: isEraser?Colors.grey:Colors.black)),
            IconButton(onPressed: () => setState(()=>isEraser=true), icon: Icon(Icons.cancel, color: isEraser?Colors.red:Colors.grey)),
            Spacer(),
            ElevatedButton(onPressed: _sendMaskToServer, child: Text("Save Mask")),
          ],
        )
      ],
    );
  }
}

class ImagePainter extends CustomPainter {
  final ui.Image image;
  final Color? tint;
  ImagePainter(this.image, {this.tint});
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    canvas.drawImage(image, Offset.zero, paint);
    if (tint != null) {
      final overlay = Paint()..blendMode = BlendMode.srcATop..color = tint!.withOpacity(0.45);
      canvas.drawRect(Offset.zero & Size(image.width.toDouble(), image.height.toDouble()), overlay);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class StrokePainter extends CustomPainter {
  final List<Offset> pts;
  final double brush;
  final bool eraser;
  StrokePainter(this.pts, this.brush, this.eraser);
  @override
  void paint(Canvas canvas, Size size) {
    if (pts.isEmpty) return;
    final paint = Paint()
      ..color = eraser ? Colors.black : Colors.white
      ..style = PaintingStyle.fill;
    for (final p in pts) {
      canvas.drawCircle(p, brush, paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
