import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../widgets/scan_widgets.dart';
import 'scan_result_screen.dart';

const _maxPhotos = 4;

/// Where to point the camera, one chip each.
const _guides = <({IconData icon, String label, String hint})>[
  (icon: Icons.settings_rounded, label: 'Engine', hint: 'Open the bonnet and fit the whole engine bay in the frame'),
  (icon: Icons.speed_rounded, label: 'Dashboard', hint: 'Switch the ignition on and frame the warning lights'),
  (icon: Icons.tire_repair_rounded, label: 'Tyres', hint: 'Get close to one tyre so the tread and sidewall show'),
  (icon: Icons.directions_car_rounded, label: 'Body', hint: 'Stand back so the damaged area fills the frame'),
  (icon: Icons.water_drop_outlined, label: 'Underneath', hint: 'Show any leak or drip on the ground under the car'),
];

/// AutoWave Scan: take up to four photos of the car and an AI points out
/// where the problem probably is.
///
/// Pops with a follow-up question for AutoLearn if the learner asks for one.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.language, this.forMechanic = false});

  final String language;
  final bool forMechanic;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  CameraController? _cam;
  String? _cameraProblem;
  bool _starting = true;
  bool _torch = false;
  bool _capturing = false;

  final _shots = <Uint8List>[];
  String? _note;
  int _guide = 0;

  /// Bumped on every scan so a cancelled scan's late answer is ignored.
  int _scanId = 0;
  bool _analyzing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _startCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cam?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cam = _cam;
    if (cam == null || !cam.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      cam.dispose();
      _cam = null;
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  Future<void> _startCamera() async {
    setState(() {
      _starting = true;
      _cameraProblem = null;
    });
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'No camera was found on this device.');
      final back = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cameras.first);
      final controller = CameraController(back, ResolutionPreset.high, enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cam = controller;
        _torch = false;
      });
    } on CameraException catch (e) {
      if (mounted) {
        setState(() {
          _cam = null;
          _cameraProblem = switch (e.code) {
            'CameraAccessDenied' || 'CameraAccessDeniedWithoutPrompt' || 'CameraAccessRestricted' =>
              'Camera access is off. Allow it in your phone settings, or choose photos instead.',
            _ => e.description ?? 'The camera isn\'t available. You can choose photos instead.',
          };
        });
      }
    } catch (_) {
      if (mounted) setState(() => _cameraProblem = 'The camera isn\'t available. You can choose photos instead.');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _toggleTorch() async {
    final cam = _cam;
    if (cam == null) return;
    try {
      await cam.setFlashMode(_torch ? FlashMode.off : FlashMode.torch);
      setState(() => _torch = !_torch);
    } catch (_) {
      if (mounted) showSnack(context, 'This camera has no light.');
    }
  }

  Future<void> _capture() async {
    final cam = _cam;
    if (cam == null || _capturing || !cam.value.isInitialized) return;
    if (_shots.length >= _maxPhotos) {
      showSnack(context, 'That\'s $_maxPhotos photos. Scan them, or remove one first.');
      return;
    }
    setState(() => _capturing = true);
    try {
      HapticFeedback.mediumImpact();
      final file = await cam.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _shots.add(bytes));
    } on CameraException {
      if (mounted) showSnack(context, 'Couldn\'t take that photo. Try again.');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    final room = _maxPhotos - _shots.length;
    if (room <= 0) {
      showSnack(context, 'That\'s $_maxPhotos photos. Scan them, or remove one first.');
      return;
    }
    try {
      final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
      for (final f in picked.take(room)) {
        final bytes = await f.readAsBytes();
        if (await isReadableImage(bytes) && mounted) setState(() => _shots.add(bytes));
      }
    } catch (_) {
      if (mounted) showSnack(context, 'Couldn\'t open your photos.');
    }
  }

  Future<void> _addNote() async {
    final text = await promptText(
      context,
      title: 'What are you noticing?',
      message: 'A sound, a smell, a warning light, or when it happens. This helps the scan.',
      hint: 'e.g. Squeaks when I brake',
      confirmLabel: 'Add note',
      maxLines: 3,
    );
    if (text != null && mounted) setState(() => _note = text);
  }

  Future<void> _analyze() async {
    if (_shots.isEmpty || _analyzing) return;
    final id = ++_scanId;
    setState(() => _analyzing = true);
    try {
      final result = await backend.scanCar(
        photos: List.of(_shots),
        note: _note,
        language: widget.language,
        forMechanic: widget.forMechanic,
      );
      if (!mounted || id != _scanId) return;
      setState(() => _analyzing = false);
      final outcome = await Navigator.push<ScanOutcome>(
        context,
        MaterialPageRoute(builder: (_) => ScanResultScreen(photos: List.of(_shots), result: result)),
      );
      if (!mounted) return;
      if (outcome?.followUp != null) {
        Navigator.pop(context, outcome!.followUp);
      } else if (outcome?.again == true) {
        setState(() {
          _shots.clear();
          _note = null;
        });
      }
    } catch (e) {
      if (!mounted || id != _scanId) return;
      setState(() => _analyzing = false);
      showError(context, e);
    }
  }

  void _cancelScan() {
    _scanId++;
    setState(() => _analyzing = false);
  }

  void _close() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            _preview(),
            _viewfinder(),
            _topBar(),
            _bottomControls(),
            if (_analyzing) _analyzingOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _preview() {
    final cam = _cam;
    if (cam != null && cam.value.isInitialized) {
      final size = cam.value.previewSize ?? const Size(1280, 720);
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(width: size.height, height: size.width, child: CameraPreview(cam)),
        ),
      );
    }
    return Container(
      color: AppColors.ink,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: _starting
          ? const CircularProgressIndicator(color: Colors.white)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.no_photography_outlined, color: AppColors.onInkMuted, size: 44),
                const SizedBox(height: AppSpace.lg),
                Text(
                  _cameraProblem ?? 'The camera isn\'t available.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.onInkMuted),
                ),
                const SizedBox(height: AppSpace.lg),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.inkLine, width: 1.5),
                    minimumSize: const Size(0, 46),
                  ),
                  onPressed: _startCamera,
                  child: const Text('Try camera again'),
                ),
              ],
            ),
    );
  }

  /// Frame size shared by the dimming layer and the hint text.
  Rect _frame(Size size, EdgeInsets pad) {
    final top = pad.top + 132;
    final bottom = size.height - pad.bottom - 292;
    return Rect.fromLTRB(size.width * 0.08, top, size.width * 0.92, bottom.clamp(top + 180, size.height));
  }

  Widget _viewfinder() {
    return LayoutBuilder(
      builder: (context, c) {
        final frame = _frame(Size(c.maxWidth, c.maxHeight), MediaQuery.paddingOf(context));
        return Stack(
          children: [
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: ViewfinderPainter(frame)))),
            Positioned(
              left: AppSpace.xl,
              right: AppSpace.xl,
              top: frame.bottom + 14,
              child: Text(
                _guides[_guide].hint,
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(color: Colors.white, fontSize: 13.5),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _topBar() {
    final pad = MediaQuery.paddingOf(context);
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: Container(
        padding: EdgeInsets.fromLTRB(AppSpace.md, pad.top + AppSpace.sm, AppSpace.md, AppSpace.md),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xB3000000), Color(0x00000000)]),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _RoundButton(icon: Icons.close_rounded, tooltip: 'Close', onTap: _close),
                const Expanded(
                  child: Text(
                    'AutoWave Scan',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: AppText.display, fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white),
                  ),
                ),
                _RoundButton(
                  icon: _torch ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  tooltip: 'Light',
                  onTap: _cam == null ? null : _toggleTorch,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _guides.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpace.sm),
                itemBuilder: (_, i) {
                  final g = _guides[i];
                  final on = i == _guide;
                  return GestureDetector(
                    onTap: () => setState(() => _guide = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? Colors.white : const Color(0x66000000),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: on ? Colors.white : const Color(0x33FFFFFF)),
                      ),
                      child: Row(
                        children: [
                          Icon(g.icon, size: 16, color: on ? AppColors.ink : Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            g.label,
                            style: AppText.small.copyWith(color: on ? AppColors.ink : Colors.white, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomControls() {
    final pad = MediaQuery.paddingOf(context);
    final canShoot = _cam != null && !_capturing;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xxl, AppSpace.xl, pad.bottom + AppSpace.lg),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xE6000000)]),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_shots.isNotEmpty) ...[
              SizedBox(
                height: 58,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _shots.length,
                  separatorBuilder: (_, _) => const SizedBox(width: AppSpace.sm),
                  itemBuilder: (_, i) => _Thumb(bytes: _shots[i], onRemove: () => setState(() => _shots.removeAt(i))),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              ElevatedButton.icon(
                style: ButtonKind.onDark.style,
                onPressed: _analyze,
                icon: const Icon(Icons.center_focus_strong_rounded),
                label: Text('Scan ${_shots.length} photo${_shots.length == 1 ? '' : 's'}'),
              ),
              const SizedBox(height: AppSpace.lg),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _RoundButton(icon: Icons.photo_library_outlined, tooltip: 'Choose photos', onTap: _pickFromGallery, size: 52),
                GestureDetector(
                  onTap: canShoot ? _capture : null,
                  child: Opacity(
                    opacity: canShoot ? 1 : 0.35,
                    child: Container(
                      width: 78,
                      height: 78,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3.5)),
                      child: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                    ),
                  ),
                ),
                _RoundButton(
                  icon: Icons.edit_note_rounded,
                  tooltip: 'Add a note',
                  onTap: _addNote,
                  size: 52,
                  highlighted: _note != null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _analyzingOverlay() {
    return Positioned.fill(
      child: Container(
        color: const Color(0xF2000000),
        padding: const EdgeInsets.all(AppSpace.xl),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sheet),
                    child: AspectRatio(
                      aspectRatio: 3 / 4,
                      child: ScanSweep(child: Image.memory(_shots.last, fit: BoxFit.cover, width: double.infinity, height: double.infinity)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.xl),
              Text('Scanning your car…', style: AppText.h2.copyWith(color: Colors.white)),
              const SizedBox(height: 6),
              Text(
                'Looking for faults and worn parts. This takes a few seconds.',
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(color: AppColors.onInkMuted),
              ),
              const SizedBox(height: AppSpace.md),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: _cancelScan,
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, required this.onTap, this.size = 44, this.highlighted = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.35 : 1,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: highlighted ? Colors.white : const Color(0x66000000),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: Icon(icon, color: highlighted ? AppColors.ink : Colors.white, size: size * 0.5),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.bytes, required this.onRemove});

  final Uint8List bytes;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 1.5), borderRadius: BorderRadius.circular(12)),
                child: Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 160),
              ),
            ),
          ),
          Positioned(
            right: -6,
            top: -6,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 15, color: AppColors.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
