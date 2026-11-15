import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});
  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  CameraController? camera;
  XFile? photo;
  bool busy = true;
  String error = '';
  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    CameraController? candidate;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('unavailable', '');
      candidate = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await candidate.initialize();
      if (!mounted) {
        await candidate.dispose();
        return;
      }
      setState(() => camera = candidate);
    } catch (_) {
      await candidate?.dispose();
      if (mounted) {
        setState(
          () => error = 'No se pudo acceder a la cámara. Comprueba el permiso del navegador o utiliza la galería.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    camera?.dispose();
    super.dispose();
  }

  Future<void> capture() async {
    setState(() => busy = true);
    try {
      final result = await camera!.takePicture();
      if (mounted) setState(() => photo = result);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'No se pudo tomar la fotografía. Inténtalo nuevamente.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cámara')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy) const LinearProgressIndicator(),
              if (error.isNotEmpty) Text(error),
              if (camera != null && photo == null)
                AspectRatio(
                  aspectRatio: camera!.value.aspectRatio,
                  child: CameraPreview(camera!),
                ),
              if (photo != null)
                FutureBuilder(
                  future: photo!.readAsBytes(),
                  builder: (context, s) => s.hasData
                      ? Image.memory(s.data!, height: 400)
                      : const CircularProgressIndicator(),
                ),
              if (photo == null && camera != null)
                FilledButton.icon(
                  onPressed: busy ? null : capture,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Tomar fotografía'),
                ),
              if (photo != null) ...[
                FilledButton(
                  onPressed: () => Navigator.pop(context, photo),
                  child: const Text('Usar esta fotografía'),
                ),
                TextButton(
                  onPressed: () => setState(() => photo = null),
                  child: const Text('Tomar otra'),
                ),
              ],
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Volver'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
