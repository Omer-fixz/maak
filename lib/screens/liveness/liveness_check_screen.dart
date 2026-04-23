import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:http/http.dart' as http;
import 'package:maak/core/config/supabase_config.dart';
import 'package:maak/screens/main_dashboard.dart';
import 'package:maak/theme/app_theme.dart';

class LivenessCheckScreen extends StatefulWidget {
  const LivenessCheckScreen({super.key});

  @override
  State<LivenessCheckScreen> createState() => _LivenessCheckScreenState();
}

class _LivenessCheckScreenState extends State<LivenessCheckScreen> {
  CameraController? _cameraController;
  FaceDetector? _faceDetector;
  bool _isDetecting = false;
  bool _blinkDetected = false;
  bool _isProcessing = false;
  String _statusMessage = 'انظر إلى الكاميرا وارمش بعينيك';

  // تتبع حالة العين لاكتشاف الرمشة
  double _prevLeftEyeOpen = 1.0;
  double _prevRightEyeOpen = 1.0;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true, // يفعّل احتمالية فتح العين
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    _cameraController = CameraController(front, ResolutionPreset.medium, enableAudio: false);
    await _cameraController!.initialize();
    if (!mounted) return;
    setState(() {});
    _startDetection();
  }

  void _startDetection() {
    _cameraController?.startImageStream((CameraImage image) async {
      if (_isDetecting || _blinkDetected) return;
      _isDetecting = true;
      await _detectBlink(image);
      _isDetecting = false;
    });
  }

  Future<void> _detectBlink(CameraImage image) async {
    try {
      final inputImage = _buildInputImage(image);
      if (inputImage == null) return;

      final faces = await _faceDetector!.processImage(inputImage);
      if (faces.isEmpty) {
        setState(() => _statusMessage = 'لم يتم اكتشاف وجه، تأكد من الإضاءة');
        return;
      }

      final face = faces.first;
      final leftOpen = face.leftEyeOpenProbability ?? 1.0;
      final rightOpen = face.rightEyeOpenProbability ?? 1.0;

      // رمشة = كانت العين مفتوحة ثم أغلقت ثم فتحت
      final eyesClosed = leftOpen < 0.3 && rightOpen < 0.3;
      final eyesWereOpen = _prevLeftEyeOpen > 0.7 && _prevRightEyeOpen > 0.7;

      if (eyesWereOpen && eyesClosed) {
        setState(() => _statusMessage = 'تم اكتشاف الرمشة! جاري التقاط الصورة...');
        _blinkDetected = true;
        await _cameraController?.stopImageStream();
        await _captureSelfie();
      } else {
        setState(() => _statusMessage = 'انظر إلى الكاميرا وارمش بعينيك');
      }

      _prevLeftEyeOpen = leftOpen;
      _prevRightEyeOpen = rightOpen;
    } catch (_) {}
  }

  InputImage? _buildInputImage(CameraImage image) {
    final camera = _cameraController?.description;
    if (camera == null) return null;

    final rotation = InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _captureSelfie() async {
    setState(() => _isProcessing = true);
    try {
      final xFile = await _cameraController?.takePicture();
      if (xFile == null) return;

      final bytes = await File(xFile.path).readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse(SupabaseConfig.livenessApiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'selfie': base64Image}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainDashboard()),
          (_) => false,
        );
      } else {
        setState(() {
          _statusMessage = 'فشل التحقق، حاول مجدداً';
          _blinkDetected = false;
          _isProcessing = false;
        });
        _startDetection();
      }
    } catch (_) {
      setState(() {
        _statusMessage = 'حدث خطأ، حاول مجدداً';
        _blinkDetected = false;
        _isProcessing = false;
      });
      _startDetection();
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: AppTheme.white),
        title: const Text('التحقق من الهوية', style: TextStyle(color: AppTheme.white)),
      ),
      body: Stack(
        children: [
          // معاينة الكاميرا
          if (_cameraController?.value.isInitialized == true)
            Center(child: CameraPreview(_cameraController!)),

          // إطار دائري للوجه
          Center(
            child: Container(
              width: 260,
              height: 320,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _blinkDetected ? Colors.green : AppTheme.accentColor,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(160),
              ),
            ),
          ),

          // رسالة الحالة
          Positioned(
            bottom: 80,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _statusMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.white, fontSize: 16),
              ),
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator(color: AppTheme.accentColor)),
            ),
        ],
      ),
    );
  }
}
