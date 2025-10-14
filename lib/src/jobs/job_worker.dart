import 'dart:async';
import 'dart:isolate';
import '../logging/logger.dart';
import 'job_queue.dart';

class JobWorker {
  final JobQueue queue;
  final Logger logger;
  final int maxRetries;
  final Duration retryDelay;
  bool _isRunning = false;
  Timer? _pollTimer;

  JobWorker({
    required this.queue,
    required this.logger,
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 5),
  });

  void start({Duration pollInterval = const Duration(seconds: 1)}) {
    if (_isRunning) return;
    
    _isRunning = true;
    logger.info('Job worker started');
    
    _pollTimer = Timer.periodic(pollInterval, (_) => _processJobs());
  }

  void stop() {
    if (!_isRunning) return;
    
    _isRunning = false;
    _pollTimer?.cancel();
    logger.info('Job worker stopped');
  }

  Future<void> _processJobs() async {
    if (!_isRunning) return;

    try {
      final job = await queue.dequeue();
      if (job != null) {
        await _executeJob(job);
      }
    } catch (e, stackTrace) {
      logger.error('Error processing jobs: $e', stackTrace: stackTrace.toString());
    }
  }

  Future<void> _executeJob(Job job) async {
    try {
      logger.info('Executing job: ${job.id} (${job.type})');
      
      // Execute job in isolate for better isolation
      await _runJobInIsolate(job);
      
      await queue.markCompleted(job.id);
      logger.info('Job completed: ${job.id}');
    } catch (e, stackTrace) {
      logger.error('Job failed: ${job.id} - $e', stackTrace: stackTrace.toString());
      
      if (job.attempts < maxRetries) {
        await queue.retry(job.id, retryDelay);
        logger.info('Job ${job.id} scheduled for retry (attempt ${job.attempts + 1})');
      } else {
        await queue.markFailed(job.id, e.toString());
        logger.error('Job ${job.id} failed permanently after ${job.attempts} attempts');
      }
    }
  }

  Future<void> _runJobInIsolate(Job job) async {
    final receivePort = ReceivePort();
    
    try {
      await Isolate.spawn(_jobIsolateEntryPoint, {
        'sendPort': receivePort.sendPort,
        'job': job.toJson(),
      });

      final result = await receivePort.first;
      
      if (result is Map && result['error'] != null) {
        throw Exception(result['error']);
      }
    } finally {
      receivePort.close();
    }
  }

  static void _jobIsolateEntryPoint(Map<String, dynamic> message) {
    final sendPort = message['sendPort'] as SendPort;
    final jobData = message['job'] as Map<String, dynamic>;
    
    try {
      final job = Job.fromJson(jobData);
      
      // Here you would implement your job execution logic
      // For now, we'll just simulate work
      switch (job.type) {
        case 'email':
          _processEmailJob(job);
          break;
        case 'image_resize':
          _processImageResizeJob(job);
          break;
        default:
          throw Exception('Unknown job type: ${job.type}');
      }
      
      sendPort.send({'success': true});
    } catch (e) {
      sendPort.send({'error': e.toString()});
    }
  }

  static void _processEmailJob(Job job) {
    // Simulate email sending
    final to = job.payload['to'];
    final subject = job.payload['subject'];
    // Add actual email sending logic here
  }

  static void _processImageResizeJob(Job job) {
    // Simulate image processing
    final imagePath = job.payload['image_path'];
    final width = job.payload['width'];
    final height = job.payload['height'];
    // Add actual image processing logic here
  }
}