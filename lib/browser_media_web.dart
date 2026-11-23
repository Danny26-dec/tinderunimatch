import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'attachment_data.dart';
import 'backend.dart';

Future<ChosenAttachment?> pickAttachment(String kind) {
  final done = Completer<ChosenAttachment?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = (kind == 'image'
        ? '.jpg,.jpeg,.png,.webp'
        : kind == 'audio'
        ? '.mp3,.m4a,.wav,.ogg,.webm'
        : '.pdf,.txt,.csv');
  input.style.display = 'none';
  web.document.body?.append(input);
  input.addEventListener(
    'cancel',
    ((web.Event e) {
      input.remove();
      if (!done.isCompleted) done.complete(null);
    }).toJS,
  );
  input.addEventListener(
    'change',
    ((web.Event e) {
      unawaited(() async {
        try {
          final file = input.files?.item(0);
          if (file == null) {
            done.complete(null);
            return;
          }
          if (file.size > (kind == 'image' ? 5 : 10) * 1024 * 1024) {
            throw ApiException(
              kind == 'image'
                  ? 'La imagen supera 5 MB.'
                  : 'El archivo supera 10 MB.',
            );
          }
          final data = (await file.arrayBuffer().toDart).toDart.asUint8List();
          done.complete(ChosenAttachment(data, file.name, file.type));
        } catch (e) {
          if (!done.isCompleted) done.completeError(e);
        } finally {
          input.remove();
        }
      }());
    }).toJS,
  );
  input.click();
  return done.future;
}

Future<void> downloadAttachment(
  Uint8List bytes,
  String mime,
  String name,
) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime)),
      url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  web.document.body?.append(a);
  a.click();
  a.remove();
  Timer(const Duration(seconds: 2), () => web.URL.revokeObjectURL(url));
}

web.HTMLAudioElement? _playing;
String? _playingUrl;
void stopAttachmentPlayback() {
  _playing?.pause();
  if (_playingUrl != null) web.URL.revokeObjectURL(_playingUrl!);
  _playing = null;
  _playingUrl = null;
}

Future<void> playAttachment(Uint8List bytes, String mime) async {
  InlineAudio.active?.pause();
  stopAttachmentPlayback();
  _playingUrl = web.URL.createObjectURL(
    web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime)),
  );
  _playing = web.HTMLAudioElement()..src = _playingUrl!;
  await _playing!.play().toDart;
}

class InlineAudio {
  InlineAudio(Uint8List bytes, String mime, void Function() onChange)
    : _url = web.URL.createObjectURL(
        web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime)),
      ),
      _listener = ((web.Event _) => onChange()).toJS {
    _element.src = _url;
    for (final event in _events) {
      _element.addEventListener(event, _listener);
    }
  }

  static InlineAudio? active;
  static const _events = [
    'timeupdate',
    'loadedmetadata',
    'play',
    'pause',
    'ended',
  ];
  final _element = web.HTMLAudioElement();
  final String _url;
  final JSFunction _listener;
  bool get playing => !_element.paused && !_element.ended;
  double get position => _element.currentTime;
  double? get duration => _element.duration.isFinite ? _element.duration : null;

  Future<void> play() async {
    if (active != this) active?.pause();
    stopAttachmentPlayback();
    active = this;
    if (_element.ended) _element.currentTime = 0;
    await _element.play().toDart;
  }

  void pause() => _element.pause();

  void dispose() {
    for (final event in _events) {
      _element.removeEventListener(event, _listener);
    }
    _element.pause();
    if (active == this) active = null;
    web.URL.revokeObjectURL(_url);
  }
}

bool chatDocumentVisible() =>
    web.document.visibilityState == 'visible' && web.document.hasFocus();

Stream<double?> chatViewportBottom() {
  final viewport = web.window.visualViewport;
  if (viewport == null) return const Stream<double?>.empty();
  late final StreamController<double?> controller;
  void update() {
    controller.add(
      (viewport.scale - 1).abs() < .01
          ? viewport.height + viewport.offsetTop
          : null,
    );
  }

  final listener = ((web.Event _) => update()).toJS;
  controller = StreamController<double?>(
    onListen: () {
      viewport.addEventListener('resize', listener);
      viewport.addEventListener('scroll', listener);
      web.window.addEventListener('resize', listener);
      update();
    },
    onCancel: () {
      viewport.removeEventListener('resize', listener);
      viewport.removeEventListener('scroll', listener);
      web.window.removeEventListener('resize', listener);
    },
  );
  return controller.stream.distinct();
}

class AudioCapture {
  web.MediaStream? _stream;
  web.MediaRecorder? _recorder;
  Completer<ChosenAttachment?>? _done;
  Timer? _limit;
  final _chunks = <web.Blob>[];
  Future<void> start() async {
    try {
      _stream = await web.window.navigator.mediaDevices
          .getUserMedia(
            web.MediaStreamConstraints(audio: true.toJS, video: false.toJS),
          )
          .toDart;
      final mime = [
        'audio/webm;codecs=opus',
        'audio/mp4',
        'audio/ogg;codecs=opus',
      ].where((mime) => web.MediaRecorder.isTypeSupported(mime)).firstOrNull;
      if (mime == null) {
        throw const ApiException(
          'El navegador no admite grabación de audio. Puedes adjuntar un archivo.',
        );
      }
      _done = Completer<ChosenAttachment?>();
      _chunks.clear();
      _recorder = web.MediaRecorder(
        _stream!,
        web.MediaRecorderOptions(mimeType: mime),
      );
      _recorder!.ondataavailable = ((web.BlobEvent e) {
        if (e.data.size > 0) _chunks.add(e.data);
      }).toJS;
      _recorder!.onstop = ((web.Event e) {
        _limit?.cancel();
        for (final track in _stream!.getTracks().toDart) {
          track.stop();
        }
        if (_done?.isCompleted ?? true) return;
        final blob = web.Blob(
          _chunks.toJS,
          web.BlobPropertyBag(type: _recorder!.mimeType),
        );
        blob
            .arrayBuffer()
            .toDart
            .then((data) {
              if (!(_done?.isCompleted ?? true)) {
                _done!.complete(
                  ChosenAttachment(
                    data.toDart.asUint8List(),
                    'Audio.${mime.contains('mp4') ? 'm4a' : 'webm'}',
                    mime,
                  ),
                );
              }
            })
            .catchError((Object e) {
              if (!(_done?.isCompleted ?? true)) {
                _done!.completeError(
                  const ApiException('No se pudo preparar el audio.'),
                );
              }
            });
      }).toJS;
      _recorder!.onerror = ((web.Event e) {
        if (!(_done?.isCompleted ?? true)) {
          _done!.completeError(
            const ApiException(
              'La grabación se interrumpió. Reintenta o adjunta audio.',
            ),
          );
        }
        _limit?.cancel();
        for (final track in _stream!.getTracks().toDart) {
          track.stop();
        }
      }).toJS;
      _recorder!.start();
      _limit = Timer(const Duration(seconds: 120), () {
        if (_recorder?.state == 'recording') _recorder!.stop();
      });
    } catch (e) {
      cancel();
      if (e is ApiException) rethrow;
      throw const ApiException(
        'No se obtuvo acceso al micrófono. Revisa el permiso o adjunta un archivo de audio.',
      );
    }
  }

  Future<ChosenAttachment?> stop() async {
    if (_recorder?.state == 'recording') _recorder!.stop();
    return _done?.future;
  }

  void cancel() {
    _limit?.cancel();
    if (!(_done?.isCompleted ?? true)) _done!.complete(null);
    if (_recorder?.state == 'recording') _recorder!.stop();
    for (final track
        in _stream?.getTracks().toDart ?? <web.MediaStreamTrack>[]) {
      track.stop();
    }
  }
}
