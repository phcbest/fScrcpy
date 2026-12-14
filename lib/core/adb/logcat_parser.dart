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
    this.seq = 0,
  });

  final String timestamp;
  final int pid;
  final int tid;
  final LogcatLevel level;
  final String tag;
  final String message;
  final String rawLine;

  /// Monotonic sequence number assigned when appended to [LogcatRingBuffer].
  final int seq;

  LogcatEntry withSeq(int nextSeq) => LogcatEntry(
        timestamp: timestamp,
        pid: pid,
        tid: tid,
        level: level,
        tag: tag,
        message: message,
        rawLine: rawLine,
        seq: nextSeq,
      );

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

/// O(1) random-access circular buffer backed by a lazily grown power-of-two
/// backing array. Supports O(1) `operator []`, O(1) `addLast`, O(1)
/// `removeFirst`, and live capacity resizing without upfront huge allocations.
class IndexedRingBuffer<T> extends Iterable<T> {
  IndexedRingBuffer({int maxCapacity = 50000})
      : assert(maxCapacity > 0),
        _maxCapacity = maxCapacity;

  static const int _initialBackingCapacity = 256;

  int _maxCapacity;
  List<T?> _slots = List<T?>.filled(_initialBackingCapacity, null);
  int _head = 0;
  int _length = 0;

  int get maxCapacity => _maxCapacity;

  @override
  int get length => _length;

  @override
  bool get isEmpty => _length == 0;

  @override
  bool get isNotEmpty => _length > 0;

  @override
  T get first {
    if (_length == 0) throw StateError('No element');
    return _slots[_head] as T;
  }

  @override
  T get last {
    if (_length == 0) throw StateError('No element');
    return _slots[(_head + _length - 1) & (_slots.length - 1)] as T;
  }

  T operator [](int index) {
    if (index < 0 || index >= _length) {
      throw RangeError.index(index, this, 'index', null, _length);
    }
    return _slots[(_head + index) & (_slots.length - 1)] as T;
  }

  /// Appends [value] at the tail, evicting the oldest element if at capacity.
  /// Returns `true` if an older element was evicted.
  bool addLast(T value) {
    var evicted = false;
    if (_length >= _maxCapacity) {
      removeFirst();
      evicted = true;
    } else if (_length == _slots.length) {
      _grow();
    }
    final tail = (_head + _length) & (_slots.length - 1);
    _slots[tail] = value;
    _length++;
    return evicted;
  }

  /// Removes and returns the oldest element at the head in O(1).
  T removeFirst() {
    if (_length == 0) throw StateError('No element');
    final value = _slots[_head] as T;
    _slots[_head] = null;
    _head = (_head + 1) & (_slots.length - 1);
    _length--;
    return value;
  }

  /// Resizes capacity live while preserving the newest elements.
  /// Returns the number of oldest elements evicted (if shrinking).
  int setMaxCapacity(int newCapacity) {
    if (newCapacity <= 0) {
      throw ArgumentError.value(newCapacity, 'newCapacity', 'Must be > 0');
    }
    _maxCapacity = newCapacity;
    var evicted = 0;
    while (_length > _maxCapacity) {
      removeFirst();
      evicted++;
    }
    // Reclaim excess backing storage if shrunk drastically.
    final desiredBacking = _nextPowerOfTwo(
      (_length > _initialBackingCapacity ? _length : _initialBackingCapacity)
          .clamp(_initialBackingCapacity, _nextPowerOfTwo(_maxCapacity)),
    );
    if (_slots.length > desiredBacking * 2) {
      _reallocate(desiredBacking);
    }
    return evicted;
  }

  void clear() {
    if (_length == 0) return;
    _slots = List<T?>.filled(_initialBackingCapacity, null);
    _head = 0;
    _length = 0;
  }

  void _grow() {
    final target = _slots.length * 2;
    _reallocate(target);
  }

  void _reallocate(int newBackingLen) {
    final next = List<T?>.filled(newBackingLen, null);
    final mask = _slots.length - 1;
    for (var i = 0; i < _length; i++) {
      next[i] = _slots[(_head + i) & mask];
    }
    _slots = next;
    _head = 0;
  }

  static int _nextPowerOfTwo(int n) {
    var p = _initialBackingCapacity;
    while (p < n) {
      p <<= 1;
    }
    return p;
  }

  @override
  Iterator<T> get iterator => _IndexedRingIterator<T>(this);
}

class _IndexedRingIterator<T> implements Iterator<T> {
  _IndexedRingIterator(this._buffer);

  final IndexedRingBuffer<T> _buffer;
  int _index = -1;

  @override
  T get current => _buffer[_index];

  @override
  bool moveNext() {
    final next = _index + 1;
    if (next >= _buffer.length) return false;
    _index = next;
    return true;
  }
}

/// Pre-compiled Logcat filter predicate for O(1) per-entry incremental matching.
class LogcatFilterMatcher {
  LogcatFilterMatcher({
    this.minLevel = LogcatLevel.verbose,
    String query = '',
    this.useRegex = false,
    Set<int>? trackedPids,
  }) : trackedPids = trackedPids == null ? null : Set<int>.unmodifiable(trackedPids) {
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      if (useRegex) {
        try {
          _regex = RegExp(trimmed, caseSensitive: false);
        } catch (_) {
          _invalidRegex = true;
        }
      } else {
        _lowerQuery = trimmed.toLowerCase();
      }
    }
  }

  final LogcatLevel minLevel;
  final bool useRegex;
  final Set<int>? trackedPids;

  RegExp? _regex;
  String? _lowerQuery;
  bool _invalidRegex = false;

  bool get hasInvalidRegex => _invalidRegex;

  bool matches(LogcatEntry entry) {
    if (_invalidRegex) return false;
    if (entry.level.rank < minLevel.rank) return false;
    final pids = trackedPids;
    if (pids != null) {
      if (pids.isEmpty || !pids.contains(entry.pid)) return false;
    }
    final re = _regex;
    if (re != null) {
      return re.hasMatch(entry.tag) || re.hasMatch(entry.message);
    }
    final q = _lowerQuery;
    if (q != null) {
      return entry.tag.toLowerCase().contains(q) ||
          entry.message.toLowerCase().contains(q);
    }
    return true;
  }
}

/// Fixed-capacity ring buffer preventing unbounded memory growth under heavy
/// Android Logcat throughput while supporting live resizing and O(batch)
/// incremental UI filtering.
class LogcatRingBuffer {
  LogcatRingBuffer({int maxCapacity = defaultMaxCapacity})
      : assert(maxCapacity > 0),
        _buffer = IndexedRingBuffer<LogcatEntry>(maxCapacity: maxCapacity);

  static const int defaultMaxCapacity = 50000;

  final IndexedRingBuffer<LogcatEntry> _buffer;
  LogcatEntry? _lastEntry;
  int _nextSeq = 1;

  int get maxCapacity => _buffer.maxCapacity;
  int get length => _buffer.length;
  bool get isEmpty => _buffer.isEmpty;
  bool get isNotEmpty => _buffer.isNotEmpty;
  LogcatEntry? get lastEntry => _lastEntry;

  /// Lowest sequence number still retained in the buffer (or next seq if empty).
  int get firstSeq => _buffer.isEmpty ? _nextSeq : _buffer.first.seq;

  LogcatEntry operator [](int index) => _buffer[index];

  LogcatEntry add(LogcatEntry entry) {
    final stamped = entry.withSeq(_nextSeq++);
    _buffer.addLast(stamped);
    _lastEntry = stamped;
    return stamped;
  }

  /// Parses and appends [lines], returning the newly added entries with
  /// assigned sequence numbers for incremental downstream filtering.
  List<LogcatEntry> addRawLines(Iterable<String> lines) {
    final added = <LogcatEntry>[];
    for (final line in lines) {
      if (line.trim().isEmpty) continue;
      final parsed = LogcatParser.parseLine(line, previous: _lastEntry);
      added.add(add(parsed));
    }
    return added;
  }

  /// Live-resizes the ring buffer capacity, retaining the newest entries.
  int setMaxCapacity(int newCapacity) => _buffer.setMaxCapacity(newCapacity);

  void clear() {
    _buffer.clear();
    _lastEntry = null;
  }

  /// Populates [target] (clearing it first) with all entries matching [matcher].
  void filterInto(
    IndexedRingBuffer<LogcatEntry> target,
    LogcatFilterMatcher matcher,
  ) {
    target.clear();
    if (matcher.hasInvalidRegex) return;
    final len = _buffer.length;
    for (var i = 0; i < len; i++) {
      final entry = _buffer[i];
      if (matcher.matches(entry)) {
        target.addLast(entry);
      }
    }
  }

  /// Filters entries by minimum level, optional tracked PIDs, and keyword/regex.
  List<LogcatEntry> filter({
    LogcatLevel minLevel = LogcatLevel.verbose,
    String query = '',
    bool useRegex = false,
    Set<int>? trackedPids,
  }) {
    final matcher = LogcatFilterMatcher(
      minLevel: minLevel,
      query: query,
      useRegex: useRegex,
      trackedPids: trackedPids,
    );
    if (matcher.hasInvalidRegex) return const <LogcatEntry>[];
    final result = <LogcatEntry>[];
    final len = _buffer.length;
    for (var i = 0; i < len; i++) {
      final entry = _buffer[i];
      if (matcher.matches(entry)) {
        result.add(entry);
      }
    }
    return result;
  }
}
