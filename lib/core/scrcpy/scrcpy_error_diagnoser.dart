/// Suggested automatic remediation for common scrcpy launch failures.
enum ScrcpyQuickFixAction {
  none,
  fallbackToH264,
  disableAudio,
  enableAdbForward,
  fallbackKeyboardToSdk,
}

/// Machine-readable diagnostic code for multi-language UI localization.
enum ScrcpyDiagnosisCode {
  unauthorized,
  deviceNotFound,
  codecUnsupported,
  audioFailed,
  reverseFailed,
  keyboardInitFailed,
  unknown,
}

/// Human-readable diagnosis extracted from scrcpy stderr logs.
class ScrcpyDiagnosis {
  const ScrcpyDiagnosis({
    required this.title,
    required this.suggestion,
    this.quickFix = ScrcpyQuickFixAction.none,
    this.code = ScrcpyDiagnosisCode.unknown,
  });

  final String title;
  final String suggestion;
  final ScrcpyQuickFixAction quickFix;
  final ScrcpyDiagnosisCode code;
}

/// Pattern-based stderr diagnostic engine for official scrcpy sessions.
class ScrcpyErrorDiagnoser {
  const ScrcpyErrorDiagnoser._();

  static ScrcpyDiagnosis? diagnose(List<String> logLines) {
    final text = logLines.join('\n').toLowerCase();
    if (text.trim().isEmpty) return null;

    if (text.contains('unauthorized') || text.contains('device unauthorized')) {
      return const ScrcpyDiagnosis(
        code: ScrcpyDiagnosisCode.unauthorized,
        title: '设备未完成 USB 调试授权',
        suggestion: '请在手机屏幕上点击“允许 USB 调试”后重新启动投屏。',
      );
    }

    if (text.contains('could not find any adb device') ||
        text.contains('device') && text.contains('not found')) {
      return const ScrcpyDiagnosis(
        code: ScrcpyDiagnosisCode.deviceNotFound,
        title: '未找到目标 ADB 设备',
        suggestion: '设备可能已断开连接，请检查数据线或无线连接状态。',
      );
    }

    if (text.contains('mediacodec') ||
        text.contains('encoder') && text.contains('failed') ||
        text.contains('could not open video codec') ||
        text.contains('configure failed')) {
      return const ScrcpyDiagnosis(
        code: ScrcpyDiagnosisCode.codecUnsupported,
        title: '设备视频编码器不支持当前参数',
        suggestion: '部分机型不支持 H.265/AV1 或过高分辨率，建议一键切换为 H.264 并降低最大尺寸重试。',
        quickFix: ScrcpyQuickFixAction.fallbackToH264,
      );
    }

    if (text.contains('audio') &&
        (text.contains('disabled') ||
            text.contains('failed') ||
            text.contains('error') ||
            text.contains('android 11'))) {
      return const ScrcpyDiagnosis(
        code: ScrcpyDiagnosisCode.audioFailed,
        title: '音频转发初始化失败',
        suggestion: 'Android 10 及以下或部分 ROM 不支持原生音频转发，建议关闭音频转发后重试。',
        quickFix: ScrcpyQuickFixAction.disableAudio,
      );
    }

    if (text.contains('adb reverse') ||
        text.contains('server connection failed') ||
        text.contains('could not listen on port')) {
      return const ScrcpyDiagnosis(
        code: ScrcpyDiagnosisCode.reverseFailed,
        title: 'ADB 反向隧道建立失败',
        suggestion: '可能是本地端口冲突或设备不支持 adb reverse，建议开启 --force-adb-forward 重试。',
        quickFix: ScrcpyQuickFixAction.enableAdbForward,
      );
    }

    if (text.contains('/dev/uhid') ||
        text.contains('uhid') &&
            (text.contains('error') ||
                text.contains('failed') ||
                text.contains('permission') ||
                text.contains('could not')) ||
        text.contains('aoa') &&
            (text.contains('error') ||
                text.contains('failed') ||
                text.contains('usb'))) {
      return const ScrcpyDiagnosis(
        code: ScrcpyDiagnosisCode.keyboardInitFailed,
        title: '物理键盘模拟初始化失败',
        suggestion: '当前设备内核不支持 UHID 或无线模式不支持 AOA 键盘，建议一键切换为 SDK 键盘注入模式重试。',
        quickFix: ScrcpyQuickFixAction.fallbackKeyboardToSdk,
      );
    }

    return null;
  }
}
