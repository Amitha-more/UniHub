import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/event.dart';
import '../models/user_model.dart';
import '../widgets/app_back_button.dart';

class EventAnalyticsScreen extends StatefulWidget {
  final Event event;

  const EventAnalyticsScreen({super.key, required this.event});

  @override
  State<EventAnalyticsScreen> createState() => _EventAnalyticsScreenState();
}

class _EventAnalyticsScreenState extends State<EventAnalyticsScreen> {
  bool _isLoading = true;
  Map<String, int> _branchDistribution = {};

  int _totalRegistered = 0;
  int _totalAttended = 0;

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    try {
      // 1. Calculate Attendance Ratio
      _totalRegistered = widget.event.registeredUserIds.length;
      _totalAttended = widget.event.attendedUserIds.length;

      // 2. Fetch User Details for Branch/Year Stats
      // Note: For large events, this should be done via aggregation queries or Cloud Functions.
      // For now, we fetch documents.

      final Map<String, int> branchStats = {};

      if (_totalRegistered > 0) {
        // Firestore 'in' query is limited to 10-30 items depending on SDK version.
        // We'll chunk the requests.
        final userIds = widget.event.registeredUserIds;
        const int chunkSize = 10;

        for (var i = 0; i < userIds.length; i += chunkSize) {
          final end =
              (i + chunkSize < userIds.length) ? i + chunkSize : userIds.length;
          final chunk = userIds.sublist(i, end);

          if (chunk.isEmpty) continue;

          final querySnapshot = await FirebaseFirestore.instance
              .collection('users')
              .where(FieldPath.documentId, whereIn: chunk)
              .get();

          for (var doc in querySnapshot.docs) {
            final user = UserModel.fromFirestore(doc);

            // Branch Stats
            final branch = user.branch.toUpperCase();
            if (branch.isNotEmpty) {
              branchStats[branch] = (branchStats[branch] ?? 0) + 1;
            } else {
              branchStats['Unknown'] = (branchStats['Unknown'] ?? 0) + 1;
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _branchDistribution = branchStats;
          _branchDistribution = branchStats;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching analytics: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text(
          'Event Analytics',
          style: TextStyle(
            fontFamily: 'Jersey10',
            fontSize: 30,
            fontWeight: FontWeight.w300,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAttendanceCard(),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Interest by Branch'),
                  const SizedBox(height: 16),
                  _buildBranchChart(),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildAttendanceCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Attendance Overview',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 0,
                  centerSpaceRadius: 40,
                  sections: [
                    PieChartSectionData(
                      color: Colors.green,
                      value: _totalAttended.toDouble(),
                      title: '$_totalAttended',
                      radius: 50,
                      titleStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    PieChartSectionData(
                      color: Colors.blue,
                      value: (_totalRegistered - _totalAttended).toDouble(),
                      title: '${_totalRegistered - _totalAttended}',
                      radius: 50,
                      titleStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildLegendItem(Colors.green, 'Attended'),
                _buildLegendItem(Colors.blue, 'Registered (Not Attended)'),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Total Registered: $_totalRegistered',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(text, style: GoogleFonts.poppins(fontSize: 12)),
      ],
    );
  }

  Widget _buildBranchChart() {
    if (_branchDistribution.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final sortedEntries = _branchDistribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sortedEntries.length,
          itemBuilder: (context, index) {
            final entry = sortedEntries[index];
            final percentage =
                (_totalRegistered > 0) ? (entry.value / _totalRegistered) : 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.key,
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                      Text('${entry.value} users',
                          style: GoogleFonts.poppins(color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: percentage,
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    color: Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
