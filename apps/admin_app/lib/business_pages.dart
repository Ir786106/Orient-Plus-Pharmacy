import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/business.dart';
import 'package:orient_core/orient_core.dart';
import 'package:orient_design_system/orient_design_system.dart';

import 'business_state.dart';
import 'operations_state.dart';
import 'operations_pages.dart';
import 'procurement_state.dart';

class CustomersPage extends ConsumerStatefulWidget {
  const CustomersPage({super.key});
  @override
  ConsumerState<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends ConsumerState<CustomersPage> {
  String query = '', segment = 'All';
  Future<void> edit(CustomerRecord? initial) async {
    final result = await showDialog<CustomerRecord>(
      context: context,
      builder: (_) => CustomerDialog(initial: initial),
    );
    if (result == null || !mounted) return;
    try {
      ref.read(customersProvider.notifier).save(result);
      orientToast(context, 'Synthetic customer saved');
    } catch (e) {
      orientToast(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customersProvider);
    final ops = ref.watch(operationsProvider);
    final rows =
        customers
            .where(
              (c) =>
                  (segment == 'All' || c.segment.name == segment) &&
                  '${c.name} ${c.email} ${c.phone}'.toLowerCase().contains(
                    query.toLowerCase(),
                  ),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    return OrientPage(
      title: 'Customers',
      subtitle: 'Synthetic CRM | POS receipt history',
      children: [
        const DemoNotice(),
        OrientAdaptiveGrid(
          children: [
            OrientKpi(
              label: 'Customer profiles',
              value: '${customers.length}',
              icon: Icons.people_outline,
            ),
            OrientKpi(
              label: 'Loyalty segment',
              value:
                  '${customers.where((c) => c.segment == CustomerSegment.loyalty).length}',
              icon: Icons.star_outline,
            ),
            OrientKpi(
              label: 'Recorded customer receipts',
              value:
                  '${customers.fold(0, (n, c) => n + CustomerActivity(ops, c.id).sales.length)}',
              icon: Icons.receipt_long_outlined,
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => edit(null),
            icon: const Icon(Icons.add),
            label: const Text('Add customer'),
          ),
        ),
        OrientPanel(
          child: Column(
            children: [
              OrientSearch(
                label: 'Search customers',
                onChanged: (v) => setState(() => query = v),
              ),
              DropdownButtonFormField<String>(
                value: segment,
                decoration: const InputDecoration(labelText: 'Segment'),
                items: [
                  for (final s in [
                    'All',
                    ...CustomerSegment.values.map((e) => e.name),
                  ])
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setState(() => segment = v!),
              ),
              if (rows.isEmpty)
                const OrientEmpty(label: 'No matching customers'),
              for (final c in rows)
                ListTile(
                  title: Text(c.name),
                  subtitle: Text(
                    '${c.segment.name} | ${formatPkr(CustomerActivity(ops, c.id).netMinor)}',
                  ),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => CustomerProfile(id: c.id),
                  ),
                  trailing: IconButton(
                    tooltip: 'Edit customer',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => edit(c),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class CustomerDialog extends StatefulWidget {
  const CustomerDialog({super.key, this.initial});
  final CustomerRecord? initial;
  @override
  State<CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<CustomerDialog> {
  final keyForm = GlobalKey<FormState>();
  late final TextEditingController name, email, phone, address;
  late CustomerSegment segment;
  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    name = TextEditingController(text: c?.name);
    email = TextEditingController(text: c?.email);
    phone = TextEditingController(text: c?.phone);
    address = TextEditingController(text: c?.address);
    segment = c?.segment ?? CustomerSegment.regular;
  }

  @override
  void dispose() {
    for (final c in [name, email, phone, address]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.initial == null ? 'New customer' : 'Edit customer'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: keyForm,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Use fictional records only.'),
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) =>
                    v == null || v.trim().isEmpty || v.length > 100
                    ? 'Enter a name (max 100 characters)'
                    : null,
              ),
              TextFormField(
                controller: email,
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              TextFormField(
                controller: phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                ),
                keyboardType: TextInputType.phone,
              ),
              TextFormField(
                controller: address,
                decoration: const InputDecoration(
                  labelText: 'Synthetic address',
                ),
                maxLength: 300,
              ),
              DropdownButtonFormField<CustomerSegment>(
                value: segment,
                decoration: const InputDecoration(labelText: 'Segment'),
                items: [
                  for (final s in CustomerSegment.values)
                    DropdownMenuItem(value: s, child: Text(s.name)),
                ],
                onChanged: (v) => setState(() => segment = v!),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (keyForm.currentState!.validate())
            Navigator.pop(
              context,
              CustomerRecord(
                id: widget.initial?.id ?? newId('CRM'),
                name: name.text.trim(),
                email: email.text.trim(),
                phone: phone.text.trim(),
                address: address.text.trim(),
                segment: segment,
              ),
            );
        },
        child: const Text('Save'),
      ),
    ],
  );
}

class CustomerProfile extends ConsumerStatefulWidget {
  const CustomerProfile({super.key, required this.id});
  final String id;
  @override
  ConsumerState<CustomerProfile> createState() => _CustomerProfileState();
}

class _CustomerProfileState extends ConsumerState<CustomerProfile> {
  final note = TextEditingController();
  int stars = 5;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(customersProvider).firstWhere((c) => c.id == widget.id);
    final activity = CustomerActivity(ref.watch(operationsProvider), c.id);
    final feedback = ref
        .read(customerRepositoryProvider)
        .feedback
        .where((f) => f.customerId == c.id);
    return AlertDialog(
      title: Text(c.name),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Synthetic contact: ${c.email} ${c.phone}'),
              Text(c.address),
              Text(
                'Net receipts: ${formatPkr(activity.netMinor)} | Demo points: ${activity.points}',
              ),
              const Divider(),
              const Text('POS transaction history'),
              if (activity.sales.isEmpty) const Text('No receipts yet'),
              for (final s in activity.sales)
                ListTile(
                  title: Text(s.id),
                  subtitle: Text(displayDate(s.at)),
                  trailing: Text(formatPkr(s.totalMinor)),
                ),
              const Text('Refund history'),
              for (final r in activity.refunds)
                ListTile(
                  title: Text(r.saleId),
                  trailing: Text(formatPkr(r.amountMinor)),
                ),
              const Text('Feedback'),
              for (final f in feedback) Text('${f.rating}/5 — ${f.note}'),
              DropdownButtonFormField<int>(
                value: stars,
                decoration: const InputDecoration(labelText: 'Rating'),
                items: [
                  for (var i = 1; i <= 5; i++)
                    DropdownMenuItem(value: i, child: Text('$i / 5')),
                ],
                onChanged: (v) => setState(() => stars = v!),
              ),
              TextField(
                controller: note,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Synthetic feedback',
                ),
              ),
              OutlinedButton(
                onPressed: () {
                  try {
                    ref
                        .read(customersProvider.notifier)
                        .feedback(
                          CustomerFeedback(
                            newId('FB'),
                            c.id,
                            stars,
                            note.text.trim(),
                            DateTime.now(),
                          ),
                        );
                    note.clear();
                    orientToast(context, 'Feedback recorded');
                  } catch (e) {
                    orientToast(context, e.toString());
                  }
                },
                child: const Text('Record feedback'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class FinancePage extends ConsumerStatefulWidget {
  const FinancePage({super.key});
  @override
  ConsumerState<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends ConsumerState<FinancePage> {
  ReportPeriod period = ReportPeriod.monthly;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now(),
        ops = ref.watch(operationsProvider),
        p = ref.watch(procurementProvider);
    final report = LedgerReport(
      operations: ops,
      procurement: p,
      start: reportStart(period, now),
      end: DateTime(now.year, now.month, now.day + 1),
    );
    final metrics = {
      'Gross POS receipts': report.saleMinor,
      'Sales returns': report.refundMinor,
      'Net POS receipts': report.netSalesMinor,
      'Purchase invoices': report.purchaseMinor,
      'Purchase credits': report.purchaseReturnMinor,
      'Net purchases': report.netPurchasesMinor,
      'Supplier payments': report.paymentMinor,
      'Current accounts payable': report.currentPayableMinor,
    };
    return OrientPage(
      title: 'Financial reports',
      subtitle:
          'Synthetic single-branch ledger | PKR, not accounting statements',
      children: [
        const DemoNotice(),
        DropdownButtonFormField<ReportPeriod>(
          value: period,
          decoration: const InputDecoration(
            labelText: 'Report period (through today)',
          ),
          items: [
            for (final s in ReportPeriod.values)
              DropdownMenuItem(value: s, child: Text(s.name)),
          ],
          onChanged: (v) => setState(() => period = v!),
        ),
        OrientAdaptiveGrid(
          children: [
            for (final m in metrics.entries)
              OrientKpi(
                label: m.key,
                value: formatPkr(m.value),
                icon: Icons.account_balance_wallet_outlined,
              ),
          ],
        ),
        const OrientPanel(
          child: Text(
            'COGS, expenses, inventory valuation, receivables, gross and net profit unavailable: reliable cost and accounting ledgers are not implemented. Receipts include illustrative tax; this is not statutory revenue.',
          ),
        ),
        OrientPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Supplier balances (current, not period totals)'),
              for (final s in p.suppliers)
                ListTile(
                  title: Text(s.company),
                  trailing: Text(formatPkr(p.payable(s.id))),
                ),
              const Divider(),
              const Text('Gross sold units by product (before returns)'),
              if (report.grossUnitsByProduct.isEmpty)
                const OrientEmpty(label: 'No sales in this period'),
              for (final e in report.grossUnitsByProduct.entries)
                ListTile(
                  title: Text(ops.medicine(e.key).name),
                  trailing: Text('${e.value}'),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await Clipboard.setData(ClipboardData(text: report.csv()));
                    if (context.mounted)
                      orientToast(context, 'Report CSV copied');
                  } catch (e) {
                    if (context.mounted) orientToast(context, e.toString());
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy report CSV'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
