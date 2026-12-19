import 'dart:io';

void main() {
  const minimum = 60;
  final report = File('coverage/lcov.info');
  var found = 0;
  var hit = 0;
  var include = false;
  for (final line in report.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final path = line.substring(3).replaceAll('\\', '/');
      include =
          path.startsWith('lib/') &&
          !path.endsWith('.g.dart') &&
          !path.endsWith('.freezed.dart');
    } else if (include && line.startsWith('LF:')) {
      found += int.parse(line.substring(3));
    } else if (include && line.startsWith('LH:')) {
      hit += int.parse(line.substring(3));
    }
  }
  final percent = found == 0 ? 0.0 : 100 * hit / found;
  stdout.writeln(
    'Flutter line coverage ${percent.toStringAsFixed(2)}% ($hit/$found).',
  );
  if (percent < minimum) {
    stderr.writeln('The project requires at least $minimum% line coverage.');
    exitCode = 1;
  }
}
