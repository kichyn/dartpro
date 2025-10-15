import 'dart:async';

abstract class Job {
  String get id;
  String get type;
  Map<String, dynamic> get payload;
  int get attempts;
  String get name;
  Map<String, dynamic> get data;
  Future<void> execute();

  int get maxRetries => 3;
  Duration get delay => Duration.zero;
  Duration get timeout => const Duration(minutes: 5);

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'payload': payload,
        'attempts': attempts,
        'name': name,
        'data': data,
      };

  static Job fromJson(Map<String, dynamic> json) {
    // This would need to be implemented based on job types
    throw UnimplementedError('fromJson not implemented');
  }
}

class JobQueue {
  final List<Job> _queue = [];
  final Map<String, Completer<void>> _running = {};
  final int maxWorkers;
  final Duration pollInterval;

  Timer? _pollTimer;
  int _activeWorkers = 0;

  JobQueue({
    this.maxWorkers = 4,
    this.pollInterval = const Duration(seconds: 1),
  });

  void add(Job job) {
    _queue.add(job);
    _startPolling();
  }

  void addDelayed(Job job, Duration delay) {
    Timer(delay, () => add(job));
  }

  void addCron(Job job, String cronExpression) {
    // Simple cron implementation - extend as needed
    _scheduleCronJob(job, cronExpression);
  }

  Future<Job?> dequeue() async {
    if (_queue.isEmpty) return null;
    return _queue.removeAt(0);
  }

  Future<void> markCompleted(String jobId) async {
    // Mark job as completed - in a real implementation this would update a database
  }

  Future<void> markFailed(String jobId, String error) async {
    // Mark job as failed - in a real implementation this would update a database
  }

  Future<void> retry(String jobId, Duration delay) async {
    // Find the job and retry it after delay
    try {
      final job = _queue.firstWhere((j) => j.id == jobId);
      Timer(delay, () => add(job));
    } catch (e) {
      // Job not found in queue
    }
  }

  void _startPolling() {
    _pollTimer ??= Timer.periodic(pollInterval, (_) => _processQueue());
  }

  Future<void> _processQueue() async {
    if (_activeWorkers >= maxWorkers || _queue.isEmpty) return;

    final job = _queue.removeAt(0);
    _activeWorkers++;

    unawaited(_executeJob(job).whenComplete(() {
      _activeWorkers--;
      if (_queue.isEmpty && _activeWorkers == 0) {
        _pollTimer?.cancel();
        _pollTimer = null;
      }
    }));
  }

  Future<void> _executeJob(Job job) async {
    final completer = Completer<void>();
    _running[job.name] = completer;

    try {
      await job.execute().timeout(job.timeout);
      completer.complete();
    } catch (e) {
      print('Job ${job.name} failed: $e');
      completer.completeError(e);

      // Retry logic could be implemented here
    } finally {
      _running.remove(job.name);
    }
  }

  void _scheduleCronJob(Job job, String cronExpression) {
    // Simplified cron parsing - implement full cron syntax as needed
    Duration interval;

    if (cronExpression.startsWith('*/')) {
      final minutes = int.parse(cronExpression.substring(2).split(' ')[0]);
      interval = Duration(minutes: minutes);
    } else {
      interval = const Duration(hours: 1); // Default
    }

    Timer.periodic(interval, (_) => add(job));
  }

  Future<void> clear() async {
    _queue.clear();
    await Future.wait(_running.values.map((c) => c.future));
  }

  int get queueLength => _queue.length;
  int get activeJobs => _running.length;
}

// Example job implementation
class EmailJob extends Job {
  final String to;
  final String subject;
  final String body;
  final String _id;
  int _attempts;

  EmailJob({
    required this.to,
    required this.subject,
    required this.body,
    String? id,
    int attempts = 0,
  })  : _id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        _attempts = attempts;

  @override
  String get id => _id;

  @override
  String get type => 'email';

  @override
  Map<String, dynamic> get payload => {
        'to': to,
        'subject': subject,
        'body': body,
      };

  @override
  int get attempts => _attempts;

  @override
  String get name => 'send_email';

  @override
  Map<String, dynamic> get data => {
        'to': to,
        'subject': subject,
        'body': body,
      };

  @override
  Future<void> execute() async {
    // Implement email sending logic
    print('Sending email to $to: $subject');
    await Future.delayed(const Duration(seconds: 2)); // Simulate work
  }
}
