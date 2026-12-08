import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/utils/helpers.dart';
import 'package:dormease/features/landlord/add_listing_screen.dart';
import 'package:dormease/features/landlord/edit_listing_screen.dart';
import 'package:dormease/features/landlord/manage_inquiries_screen.dart';
import 'package:dormease/features/landlord/manage_visits_screen.dart';
import 'package:dormease/features/widgets/custom_button.dart';
import 'package:dormease/services/owner_dorm_service.dart';
import 'package:dormease/services/owner_visit_service.dart';

class LandlordDashboardScreen extends StatefulWidget {
  const LandlordDashboardScreen({super.key});

  @override
  State<LandlordDashboardScreen> createState() =>
      _LandlordDashboardScreenState();
}

class _LandlordDashboardScreenState extends State<LandlordDashboardScreen> {
  final _dorms = OwnerDormService();
  final _visits = OwnerVisitService();

  DormStats? _stats;
  List<Map<String, dynamic>> _listings = [];
  List<Map<String, dynamic>> _pending = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _dorms.fetchStats(),
        _dorms.fetchMine(),
        _visits.fetchForMyDorms(status: 'pending'),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as DormStats;
        _listings = results[1] as List<Map<String, dynamic>>;
        _pending = results[2] as List<Map<String, dynamic>>;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => screen));
    if (mounted) _load();
  }

  Widget _stat(String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.green100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: AppText.display),
              Text(label, style: AppText.caption),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    final actions = OwnerVisitActions(context, _visits, _load);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dashboard', style: AppText.sectionTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.green900,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (_error != null)
                    Text(_error!,
                        style: AppText.caption
                            .copyWith(color: AppColors.fullyOccupied)),
                  if (s != null) ...[
                    Row(children: [
                      _stat('${s.listings}', 'Listings'),
                      const SizedBox(width: 8),
                      _stat('${s.available}', 'Available'),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      _stat('${s.pendingVisits}', 'Pending visits'),
                      const SizedBox(width: 8),
                      _stat('${s.unansweredInquiries}', 'Unanswered inquiries'),
                    ]),
                  ],
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _open(const ManageVisitsScreen()),
                        child: const Text('All visits'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _open(const ManageInquiriesScreen()),
                        child: const Text('Inquiries'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  const Text('Pending visit requests',
                      style: AppText.sectionTitle),
                  const SizedBox(height: 8),
                  if (_pending.isEmpty)
                    const Text('No pending requests.', style: AppText.bodyText),
                  for (final v in _pending)
                    OwnerVisitCard(
                      visit: v,
                      onAccept: () => actions.accept(v),
                      onDecline: () => actions.decline(v),
                      onReschedule: () => actions.reschedule(v),
                    ),
                  const SizedBox(height: 12),
                  const Text('My listings', style: AppText.sectionTitle),
                  const SizedBox(height: 8),
                  if (_listings.isEmpty)
                    const Text('You have no listings yet.',
                        style: AppText.bodyText),
                  for (final d in _listings)
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.green100),
                      ),
                      child: ListTile(
                        title: Text(d['name'] as String, style: AppText.cardTitle),
                        subtitle: Text(
                          '${formatPeso(d['price'] as int)} / month · '
                          '${d['available_slots']} slots left',
                          style: AppText.caption,
                        ),
                        trailing: const Icon(Icons.edit_outlined,
                            color: AppColors.green700),
                        onTap: () => _open(EditListingScreen(dorm: d)),
                      ),
                    ),
                  const SizedBox(height: 16),
                  CustomButton(
                    label: '+ Add listing',
                    onPressed: () => _open(const AddListingScreen()),
                  ),
                ],
              ),
      ),
    );
  }
}