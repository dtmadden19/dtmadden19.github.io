import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database/database_helper.dart';
import '../utils/one_rep_max.dart';

String _formatEquivalentReps(double oneRM) {
  final repCounts = [2, 3, 5, 8];
  final equivalents = repCounts.map((reps) {
    final weight = calculateWeightFrom1RM(oneRM, reps);
    if (weight == null) return null;
    return '$reps reps at ${weight.toStringAsFixed(1)} lbs';
  }).where((e) => e != null).join(', ');
  
  return 'Equivalent repetitions: $equivalents';
}

class ProgressChart extends StatefulWidget {
  final int exerciseId;
  final String exerciseName;

  const ProgressChart({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
  });

  @override
  State<ProgressChart> createState() => _ProgressChartState();
}

class _ProgressChartState extends State<ProgressChart> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  bool _isLoading = true;
  List<_DataPoint> _dataPoints = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(ProgressChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseId != widget.exerciseId) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final sets = await _db.getSetsByExercise(widget.exerciseId);
      
      if (!mounted) return;
      
      // Group sets by date and calculate max 1RM per date
      // For each date, we keep only the maximum 1RM value
      final Map<String, double> dateToMax1RM = {};
      
      for (final set in sets) {
        if (set.weight != null && set.reps != null) {
          final oneRM = calculate1RM(set.weight, set.reps);
          if (oneRM != null) {
            // Extract date (year, month, day) from the set's creation timestamp
            final dateKey = DateTime(
              set.createdAt.year,
              set.createdAt.month,
              set.createdAt.day,
            );
            final dateString = dateKey.toIso8601String().substring(0, 10);
            
            // Store the maximum 1RM for this date
            // If multiple sets exist on the same date, we keep only the highest 1RM
            final currentMax = dateToMax1RM[dateString];
            if (currentMax == null || oneRM > currentMax) {
              dateToMax1RM[dateString] = oneRM;
            }
          }
        }
      }
      
      // Convert to sorted list
      _dataPoints = dateToMax1RM.entries
          .map((e) => _DataPoint(
                date: DateTime.parse(e.key),
                oneRM: e.value,
              ))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading progress data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_dataPoints.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.trending_up,
                  size: 48,
                  color: Colors.grey[600],
                ),
                const SizedBox(height: 16),
                Text(
                  'No data yet',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[400],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Complete sets with weight and reps to see progress',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    double min1RM, max1RM, range, padding;
    if (_dataPoints.length == 1) {
      min1RM = _dataPoints.first.oneRM * 0.9;
      max1RM = _dataPoints.first.oneRM * 1.1;
      range = max1RM - min1RM;
      padding = range * 0.1;
    } else {
      min1RM = _dataPoints.map((e) => e.oneRM).reduce((a, b) => a < b ? a : b);
      max1RM = _dataPoints.map((e) => e.oneRM).reduce((a, b) => a > b ? a : b);
      range = max1RM - min1RM;
      padding = range > 0 ? range * 0.1 : max1RM * 0.1;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.exerciseName} Progress',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadData,
                  tooltip: 'Refresh',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '1RM Over Time',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: range > 0 ? (range / 5) : null,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey[800]!,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: _getDateInterval(),
                        getTitlesWidget: (value, meta) {
                          if (_dataPoints.isEmpty) return const Text('');
                          final index = value.toInt();
                          if (index >= 0 && index < _dataPoints.length) {
                            final date = _dataPoints[index].date;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                '${date.month}/${date.day}',
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 10,
                                ),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 50,
                        interval: range > 0 ? (range / 5) : null,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toStringAsFixed(0),
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 10,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: Colors.grey[800]!),
                  ),
                  minX: 0,
                  maxX: (_dataPoints.length - 1).toDouble(),
                  minY: min1RM - padding,
                  maxY: max1RM + padding,
                  lineBarsData: [
                    LineChartBarData(
                      spots: _dataPoints.asMap().entries.map((entry) {
                        return FlSpot(
                          entry.key.toDouble(),
                          entry.value.oneRM,
                        );
                      }).toList(),
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          return FlDotCirclePainter(
                            radius: 4,
                            color: Colors.blue,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.blue.withOpacity(0.1),
                      ),
                    ),
                  ],
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (List<LineBarSpot> touchedSpots) {
                        return touchedSpots.map((LineBarSpot touchedSpot) {
                          if (touchedSpot.x.toInt() >= 0 &&
                              touchedSpot.x.toInt() < _dataPoints.length) {
                            final dataPoint = _dataPoints[touchedSpot.x.toInt()];
                            final oneRM = touchedSpot.y;
                            final equivalentReps = _formatEquivalentReps(oneRM);
                            return LineTooltipItem(
                              '${dataPoint.date.month}/${dataPoint.date.day}/${dataPoint.date.year}\n',
                              TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              children: [
                                TextSpan(
                                  text: '1RM: ${oneRM.toStringAsFixed(1)} lbs\n',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                                TextSpan(
                                  text: equivalentReps,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            );
                          }
                          return null;
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _getDateInterval() {
    if (_dataPoints.length <= 7) return 1;
    if (_dataPoints.length <= 14) return 2;
    if (_dataPoints.length <= 30) return 5;
    return (_dataPoints.length / 10).ceilToDouble();
  }
}

class _DataPoint {
  final DateTime date;
  final double oneRM;

  _DataPoint({
    required this.date,
    required this.oneRM,
  });
}
