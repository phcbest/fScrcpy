import 'dart:collection';

/// Android Logcat priority levels in ascending severity order.
enum LogcatLevel {
  verbose('V', 0),
  debug('D', 1),
  info('I', 2),
  warn('W', 3),
  error('E', 4),
  fatal('F', 5);

  const LogcatLevel(this.code, this.rank);

  final String code;
  final int rank;

  static LogcatLevel parseCode(String code) {
    return switch (code.toUpperCase()) {
      'V' => LogcatLevel.verbose,
      'D' => LogcatLevel.debug,
      'I' => LogcatLevel.info,
      'W' => LogcatLevel.warn,
      'E' => LogcatLevel.error,
      'F' || 'A' => LogcatLevel.fatal,
      _ => LogcatLevel.verbose,
    };
  }
}

/// Structured Android Logcat entry parsed from `logcat -v threadtime`.
class LogcatEntry {
  const LogcatEntry({
    required this.timestamp,
    required this.pid,
    required this.tid,
    required this.level,
    required this.tag,
    required this.message,
    required this.rawLine,
  });

  final String timestamp;
  final int pid;
  final int tid;
  final LogcatLevel level;
  final String tag;
  final String message;
  final String rawLine;

  String get formattedLine =>
      timestamp.isEmpty ? rawLine : '$timestamp $pid/$tid ${level.code}/$tag: $message';
}

/// Parser for `logcat -v threadtime` lines.
class LogcatParser {
  const LogcatParser._();

  // Matches: `12-13 16:45:12.345  1234  5678 I ActivityManager: Start proc`
  static final RegExp _threadtimeRe = RegExp(
    r'^(\d{2}-\d{2}\s+\d{2}:\d{2}:\d{2}\.\d{3})\s+(\d+)\s+(\d+)\s+([VDIWEFA])\s+(.*?):\s?(.*)$',
  );

  static LogcatEntry parseLine(String rawLine, {LogcatEntry? previous}) {
    final trimmedRight = rawLine.trimRight();
    final m = _threadtimeRe.firstMatch(trimmedRight);
    if (m != null) {
      return LogcatEntry(
        timestamp: m.group(1)!,
        pid: int.tryParse(m.group(2)!) ?? 0,
        tid: int.tryParse(m.group(3)!) ?? 0,
        level: LogcatLevel.parseCode(m.group(4)!),
        tag: m.group(5)!.trim(),
        message: m.group(6) ?? '',
        rawLine: trimmedRight,
      );
    }

    // Preserve previous entry metadata for multi-line stack traces / continuations.
    if (previous != null && !trimmedRight.startsWith('--------- beginning of')) {
      return LogcatEntry(
        timestamp: previous.timestamp,
        pid: previous.pid,
        tid: previous.tid,
        level: previous.level,
        tag: previous.tag,
        message: trimmedRight,
        rawLine: trimmedRight,
      );
    }

    return LogcatEntry(
      timestamp: '',
      pid: 0,
      tid: 0,
      level: LogcatLevel.info,
      tag: 'logcat',
      message: trimmedRight,
      rawLine: trimmedRight,
    );
  }
}

/// Fixed-capacity ring buffer preventing unbounded memory growth under heavy
/// Android Logcat throughput.
class LogcatRingBuffer {
  LogcatRingBuffer({this.maxCapacity = 6000}) : assert(maxCapacity > 0);

  final int maxCapacity;
  final ListQueue<LogcatEntry> _queue = ListQueue<LogcatEntry>();
  LogcatEntry? _lastEntry;

  int get length => _queue.length;
  bool get isEmpty => _queue.isEmpty;
  LogcatEntry? get lastEntry => _lastEntry;

  void add(LogcatEntry entry) {
    if (_queue.length >= maxCapacity) {
      _queue.removeFirst();
    }
    _queue.addLast(entry);
    _lastEntry = entry;
  }

  void addRawLines(Iterable<String> lines) {
    for (final line in lines) {
      if (line.trim().isEmpty) continue;
      final parsed = LogcatParser.parseLine(line, previous: _lastEntry);
      add(parsed);
    }
  }

  void clear() {
    _queue.clear();
    _lastEntry = null;
  }

  /// Filters entries by minimum level, optional tracked PIDs, and keyword/regex.
  List<LogcatEntry> filter({
    LogcatLevel minLevel = LogcatLevel.verbose,
    String query = '',
    bool useRegex = false,
    Set<int>? trackedPids,
  }) {
    final trimmedQuery = query.trim();
    RegExp? regex;
    String? lowerQuery;
    if (trimmedQuery.isNotEmpty) {
      if (useRegex) {
        try {
          regex = RegExp(trimmedQuery, caseSensitive: false);
        } catch (_) {
          // Invalid regex while typing: return empty rather than crashing UI.
          return const <LogcatEntry>[];
        }
      } else {
        lowerQuery = trimmedQuery.toLowerCase();
      }
    }

    final result = <LogcatEntry>[];
    for (final entry in _queue) {
      if (entry.level.rank < minLevel.rank) continue;
      if (trackedPids != null) {
        if (trackedPids.isEmpty || !trackedPids.contains(entry.pid)) continue;
      }
      if (regex != null) {
        if (!regex.hasMatch(entry.tag) && !regex.hasMatch(entry.message)) {
          continue;
        }
      } else if (lowerQuery != null) {
        if (!entry.tag.toLowerCase().contains(lowerQuery) &&
            !entry.message.toLowerCase().contains(lowerQuery)) {
          continue;
        }
      }
      result.add(entry);
    }
    return result;
  }
}
