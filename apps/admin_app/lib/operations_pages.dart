import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orient_core/orient_core.dart';
import 'package:orient_core/operations.dart';
import 'package:orient_design_system/orient_design_system.dart';

import 'operations_state.dart';
import 'administration_state.dart';

import 'package:orient_core/stock_transfers.dart';

String displayDate(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
String? requiredField(String? text) =>
    text == null || text.trim().isEmpty ? 'Required' : null;
int? parseMoney(String value) {
  final input = value.trim();
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(input)) return null;
  final parts = input.split('.');
  return int.parse(parts[0]) * 100 +
      (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
}

String moneyInput(int value) =>
    '${value ~/ 100}.${(value % 100).toString().padLeft(2, '0')}';
String newId(String prefix) =>
    '$prefix-${DateTime.now().microsecondsSinceEpoch}';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(operationsProvider);
    ref.watch(administrationRevision);
    final admin = ref.watch(administrationProvider),
        actor = ref.watch(actorProvider);
    final now = DateTime.now();
    final low = state.medicines
        .where((m) => state.available(m.id, now) <= m.reorderLevel)
        .toList();
    final expiring = state.batches
        .where(
          (b) => b.availableAt(now) && b.expiry.difference(now).inDays <= 30,
        )
        .toList();
    final available = state.medicines.fold<int>(
      0,
      (n, m) => n + state.available(m.id, now),
    );
    return OrientPage(
      title: 'Pharmacy overview',
      subtitle: 'Main branch | Operations workspace',
      children: [
        const DemoNotice(),
        OrientAdaptiveGrid(
          children: [
            OrientKpi(
              label: 'Active branches',
              value:
                  '${admin.workforce.branches(actor).where((b) => b.active).length}',
              icon: Icons.store_outlined,
            ),
            OrientKpi(
              label: 'Active employees',
              value:
                  '${admin.workforce.employees(actor).where((e) => e.active).length}',
              icon: Icons.people_outline,
            ),
            OrientKpi(
              label: 'Scheduled now',
              value:
                  '${admin.attendance.shifts(actor).where((s) => !s.start.isAfter(now) && s.end.isAfter(now)).length}',
              icon: Icons.schedule,
            ),
            OrientKpi(
              label: 'Pending transfers',
              value:
                  '${admin.transfers.list(actor).where((t) => t.status == TransferStatus.pendingApproval).length}',
              icon: Icons.swap_horiz,
            ),
            OrientKpi(
              label: 'Unread notifications',
              value: '${admin.notices.unread(actor)}',
              icon: Icons.notifications_outlined,
            ),
          ],
        ),
        OrientAdaptiveGrid(
          children: [
            OrientKpi(
              label: 'Net demo revenue',
              value: formatPkr(state.revenueMinor),
              icon: Icons.payments_outlined,
              detail: 'After simulated refunds',
            ),
            OrientKpi(
              label: 'POS transactions',
              value: '${state.sales.length}',
              icon: Icons.point_of_sale_outlined,
            ),
            OrientKpi(
              label: 'Available units',
              value: '$available',
              icon: Icons.inventory_2_outlined,
              detail: 'Eligible batches only',
            ),
            OrientKpi(
              label: 'Low-stock products',
              value: '${low.length}',
              icon: Icons.warning_amber_outlined,
            ),
            OrientKpi(
              label: 'Expiring within 30 days',
              value: '${expiring.length}',
              icon: Icons.event_outlined,
            ),
            const OrientKpi(
              label: 'Online orders',
              value: 'Not connected',
              icon: Icons.receipt_long_outlined,
            ),
            const OrientKpi(
              label: 'Prescription queue',
              value: 'Not connected',
              icon: Icons.fact_check_outlined,
            ),
            const OrientKpi(
              label: 'Active deliveries',
              value: 'Not connected',
              icon: Icons.local_shipping_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),
        OrientPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quick actions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () => context.go('/pos'),
                    icon: const Icon(Icons.point_of_sale),
                    label: const Text('Open POS'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/products'),
                    icon: const Icon(Icons.add),
                    label: const Text('Manage medicines'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/inventory'),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Receive stock'),
                  ),
                ],
              ),
            ],
          ),
        ),
        OrientPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sales activity',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text('Last seven days | gross demo receipts'),
              const SizedBox(height: 16),
              SalesBars(sales: state.sales, now: now),
            ],
          ),
        ),
        OrientPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Inventory attention',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (low.isEmpty && expiring.isEmpty)
                const Text('No stock alerts.'),
              for (final m in low)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.warning_amber_outlined),
                  title: Text(m.name),
                  subtitle: Text(
                    '${state.available(m.id, now)} available | reorder at ${m.reorderLevel}',
                  ),
                  onTap: () => context.go('/inventory'),
                ),
              for (final batch in expiring)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: Text(state.medicine(batch.medicineId).name),
                  subtitle: Text(
                    'Lot ${batch.lot} | expires ${displayDate(batch.expiry)}',
                  ),
                  onTap: () => context.go('/inventory'),
                ),
            ],
          ),
        ),
        OrientPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recent transactions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (state.sales.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('No demo transactions yet.'),
                ),
              for (final sale in state.sales.reversed.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(sale.id),
                  subtitle: Text(displayDate(sale.at)),
                  trailing: Text(formatPkr(sale.totalMinor)),
                  onTap: () => showReceipt(context, sale),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class SalesBars extends StatelessWidget {
  const SalesBars({super.key, required this.sales, required this.now});
  final List<SaleReceipt> sales;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final days = [
      for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final values = [
      for (final day in days)
        sales
            .where((r) => displayDate(r.at) == displayDate(day))
            .fold<int>(0, (n, r) => n + r.totalMinor),
    ];
    final max = values.fold<int>(1, (a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        for (var i = 0; i < days.length; i++)
          Expanded(
            child: Semantics(
              label: '${displayDate(days[i])}: ${formatPkr(values[i])}',
              child: Column(
                children: [
                  Tooltip(
                    message: formatPkr(values[i]),
                    child: Container(
                      width: 24,
                      height: 4 + 100 * values[i] / max,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${days[i].day}/${days[i].month}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key});
  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  String query = '', category = 'All';
  bool rxOnly = false, sortByName = true;
  Future<void> edit(MedicineRecord? item) async {
    final result = await showDialog<MedicineRecord>(
      context: context,
      builder: (_) => MedicineDialog(
        initial: item,
        records: ref.read(operationsProvider).medicines,
      ),
    );
    if (result == null || !mounted) return;
    try {
      ref.read(operationsProvider.notifier).save(result);
      orientToast(context, 'Demo medicine saved');
    } catch (error) {
      orientToast(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(operationsProvider);
    final now = DateTime.now();
    final categories = [
      'All',
      ...state.medicines.map((m) => m.category).toSet().toList()..sort(),
    ];
    final items =
        state
            .search(query)
            .where(
              (m) =>
                  (category == 'All' || m.category == category) &&
                  (!rxOnly || m.requiresPrescription),
            )
            .toList()
          ..sort(
            (a, b) => sortByName
                ? a.name.compareTo(b.name)
                : a.priceMinor.compareTo(b.priceMinor),
          );
    return OrientPage(
      title: 'Medicine catalog',
      subtitle: 'Manage demo product identity, pricing and availability',
      children: [
        const DemoNotice(),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => edit(null),
            icon: const Icon(Icons.add),
            label: const Text('Add medicine'),
          ),
        ),
        const SizedBox(height: 14),
        OrientSearch(
          label: 'Search name, SKU, barcode or manufacturer',
          onChanged: (v) => setState(() => query = v),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<String>(
              value: categories.contains(category) ? category : 'All',
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => category = v!),
            ),
            FilterChip(
              label: const Text('Rx required'),
              selected: rxOnly,
              onSelected: (v) => setState(() => rxOnly = v),
            ),
            FilterChip(
              label: Text(sortByName ? 'Sort by name' : 'Sort by price'),
              selected: !sortByName,
              onSelected: (_) => setState(() => sortByName = !sortByName),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text('${items.length} medicine records'),
        if (items.isEmpty)
          const OrientEmpty(label: 'No medicines match the filters.'),
        if (items.isNotEmpty)
          LayoutBuilder(
            builder: (context, box) => box.maxWidth >= 820
                ? OrientPanel(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Medicine')),
                          DataColumn(label: Text('Category')),
                          DataColumn(label: Text('Barcode')),
                          DataColumn(label: Text('Price'), numeric: true),
                          DataColumn(label: Text('Available'), numeric: true),
                          DataColumn(label: Text('Classification')),
                          DataColumn(label: Text('Edit')),
                        ],
                        rows: [
                          for (final m in items)
                            DataRow(
                              cells: [
                                DataCell(Text(m.name)),
                                DataCell(Text(m.category)),
                                DataCell(Text(m.barcode)),
                                DataCell(Text(formatPkr(m.priceMinor))),
                                DataCell(Text('${state.available(m.id, now)}')),
                                DataCell(
                                  Text(
                                    m.requiresPrescription
                                        ? 'Rx required'
                                        : 'Non-Rx demo',
                                  ),
                                ),
                                DataCell(
                                  IconButton(
                                    tooltip: 'Edit ${m.name}',
                                    onPressed: () => edit(m),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (final m in items)
                        OrientPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(m.name),
                                subtitle: Text('${m.category} | ${m.barcode}'),
                                trailing: IconButton(
                                  onPressed: () => edit(m),
                                  tooltip: 'Edit ${m.name}',
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                              ),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  Text(formatPkr(m.priceMinor)),
                                  Text(
                                    '${state.available(m.id, now)} available',
                                  ),
                                  OrientStatus(
                                    m.requiresPrescription
                                        ? 'Rx required'
                                        : 'Non-Rx demo',
                                    tone: m.requiresPrescription
                                        ? OrientTone.warning
                                        : OrientTone.neutral,
                                  ),
                                ],
                              ),
                              Text('${m.brand} | ${m.manufacturer}'),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
      ],
    );
  }
}

class MedicineDialog extends StatefulWidget {
  const MedicineDialog({
    super.key,
    required this.initial,
    required this.records,
  });
  final MedicineRecord? initial;
  final List<MedicineRecord> records;
  @override
  State<MedicineDialog> createState() => _MedicineDialogState();
}

class _MedicineDialogState extends State<MedicineDialog> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields;
  late bool rx;
  @override
  void initState() {
    super.initState();
    final m = widget.initial;
    rx = m?.requiresPrescription ?? false;
    fields = {
      for (final e in {
        'Name': m?.name ?? '',
        'Category': m?.category ?? '',
        'Brand': m?.brand ?? '',
        'Generic reference': m?.generic ?? '',
        'Manufacturer': m?.manufacturer ?? '',
        'Barcode': m?.barcode ?? '',
        'Price (PKR)': m == null ? '' : moneyInput(m.priceMinor),
        'Reorder level': '${m?.reorderLevel ?? 10}',
      }.entries)
        e.key: TextEditingController(text: e.value),
    };
  }

  @override
  void dispose() {
    for (final c in fields.values) c.dispose();
    super.dispose();
  }

  String val(String key) => fields[key]!.text.trim();
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.initial == null ? 'Add demo medicine' : 'Edit demo medicine',
    ),
    content: SizedBox(
      width: 480,
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final name in fields.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextFormField(
                    controller: fields[name],
                    decoration: InputDecoration(labelText: name),
                    keyboardType: name == 'Price (PKR)'
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : name == 'Reorder level'
                        ? TextInputType.number
                        : TextInputType.text,
                    validator: (v) {
                      final base = requiredField(v);
                      if (base != null) return base;
                      if (name == 'Price (PKR)' && parseMoney(v!) == null)
                        return 'Enter a nonnegative amount with up to 2 decimals';
                      if (name == 'Reorder level' &&
                          (int.tryParse(v!) == null || int.parse(v) < 0))
                        return 'Enter a nonnegative integer';
                      if (name == 'Barcode' &&
                          widget.records.any(
                            (m) =>
                                m.id != widget.initial?.id &&
                                m.barcode == v!.trim(),
                          ))
                        return 'Barcode already exists';
                      return null;
                    },
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Prescription required'),
                subtitle: const Text('Rx products cannot be sold in demo POS.'),
                value: rx,
                onChanged: widget.initial?.requiresPrescription == true
                    ? null
                    : (v) => setState(() => rx = v),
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
          if (!form.currentState!.validate()) return;
          Navigator.pop(
            context,
            MedicineRecord(
              id: widget.initial?.id ?? newId('P'),
              name: val('Name'),
              category: val('Category'),
              brand: val('Brand'),
              generic: val('Generic reference'),
              manufacturer: val('Manufacturer'),
              barcode: val('Barcode'),
              priceMinor: parseMoney(val('Price (PKR)'))!,
              reorderLevel: int.parse(val('Reorder level')),
              requiresPrescription: rx,
            ),
          );
        },
        child: const Text('Save medicine'),
      ),
    ],
  );
}

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});
  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  String query = '', filter = 'All';
  bool history = false;
  Future<void> block(InventoryBatch batch, BatchCondition condition) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => ReasonDialog(
        title: condition == BatchCondition.recalled
            ? 'Recall demo batch'
            : 'Quarantine demo batch',
        message: 'This blocks the lot from eligible stock. Release is not supported in this demo.',
        action: 'Block batch',
      ),
    );
    if (reason == null || !mounted) return;
    try {
      ref.read(operationsProvider.notifier).block(batch.id, condition, reason);
      orientToast(context, 'Batch blocked');
    } catch (error) {
      orientToast(context, error.toString());
    }
  }

  Future<void> receive() async {
    final batch = await showDialog<InventoryBatch>(
      context: context,
      builder: (_) =>
          BatchDialog(medicines: ref.read(operationsProvider).medicines),
    );
    if (batch == null || !mounted) return;
    try {
      ref.read(operationsProvider.notifier).receive(batch);
      orientToast(context, 'Demo batch received');
    } catch (error) {
      orientToast(context, error.toString());
    }
  }

  Future<void> adjust(InventoryBatch batch) async {
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (_) => AdjustmentDialog(batch: batch),
    );
    if (result == null || !mounted) return;
    try {
      ref
          .read(operationsProvider.notifier)
          .adjust(batch.id, result.$1, result.$2);
      orientToast(context, 'Demo stock adjustment recorded');
    } catch (error) {
      orientToast(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(operationsProvider);
    final now = DateTime.now();
    final batches = state.batches.where((b) {
      final m = state.medicine(b.medicineId);
      final match = '${m.name} ${b.lot} ${b.warehouse}'.toLowerCase().contains(
        query.trim().toLowerCase(),
      );
      return match &&
          switch (filter) {
            'Eligible' => b.availableAt(now),
            'Expired' => b.expiredAt(now),
            'Blocked' => b.condition != BatchCondition.saleable,
            'Near expiry' =>
              b.availableAt(now) && b.expiry.difference(now).inDays <= 30,
            _ => true,
          };
    }).toList()..sort((a, b) => a.expiry.compareTo(b.expiry));
    final available = state.medicines.fold<int>(
      0,
      (n, m) => n + state.available(m.id, now),
    );
    return OrientPage(
      title: 'Inventory',
      subtitle: 'Stock summary | mock repository',
      children: [
        const DemoNotice(),
        OrientAdaptiveGrid(
          children: [
            OrientKpi(
              label: 'Eligible stock',
              value: '$available',
              icon: Icons.inventory_2_outlined,
            ),
            OrientKpi(
              label: 'Tracked batches',
              value: '${state.batches.length}',
              icon: Icons.layers_outlined,
            ),
            OrientKpi(
              label: 'Expired / blocked lots',
              value:
                  '${state.batches.where((b) => !b.availableAt(now)).length}',
              icon: Icons.block_outlined,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: receive,
              icon: const Icon(Icons.add),
              label: const Text('Receive batch'),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() => history = !history),
              icon: const Icon(Icons.history),
              label: Text(history ? 'Show batches' : 'Stock movements'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (history) ...[
          Text(
            'Stock movement history',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (state.movements.isEmpty)
            const OrientEmpty(label: 'No stock movements yet.'),
          for (final event in state.movements.reversed)
            OrientPanel(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(event.reason),
                subtitle: Text('${event.batchId} | ${displayDate(event.at)}'),
                trailing: Text(
                  '${event.delta > 0 ? '+' : ''}${event.delta} units',
                ),
              ),
            ),
        ] else ...[
          OrientSearch(
            label: 'Search medicine, lot or warehouse',
            onChanged: (v) => setState(() => query = v),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in [
                'All',
                'Eligible',
                'Near expiry',
                'Expired',
                'Blocked',
              ])
                ChoiceChip(
                  label: Text(f),
                  selected: filter == f,
                  onSelected: (_) => setState(() => filter = f),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (batches.isEmpty)
            const OrientEmpty(label: 'No batches match the filters.'),
          for (final b in batches)
            OrientPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(state.medicine(b.medicineId).name),
                    subtitle: Text('${b.lot} | ${b.warehouse}'),
                    trailing: IconButton(
                      tooltip: 'Adjust stock',
                      onPressed: () => adjust(b),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Text('${b.quantity} units'),
                      Text('Expires ${displayDate(b.expiry)}'),
                      if (b.condition == BatchCondition.saleable)
                        TextButton(
                          onPressed: () => block(b, BatchCondition.quarantine),
                          child: const Text('Quarantine'),
                        ),
                      if (b.condition != BatchCondition.recalled)
                        TextButton(
                          onPressed: () => block(b, BatchCondition.recalled),
                          child: const Text('Recall'),
                        ),
                      OrientStatus(
                        b.expiredAt(now)
                            ? 'Expired'
                            : b.condition == BatchCondition.quarantine
                            ? 'Quarantine'
                            : b.condition == BatchCondition.recalled
                            ? 'Recalled'
                            : b.expiry.difference(now).inDays <= 30
                            ? 'Near expiry'
                            : 'Eligible',
                        tone: !b.availableAt(now)
                            ? OrientTone.danger
                            : b.expiry.difference(now).inDays <= 30
                            ? OrientTone.warning
                            : OrientTone.success,
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class BatchDialog extends StatefulWidget {
  const BatchDialog({super.key, required this.medicines});
  final List<MedicineRecord> medicines;
  @override
  State<BatchDialog> createState() => _BatchDialogState();
}

class _BatchDialogState extends State<BatchDialog> {
  final form = GlobalKey<FormState>();
  final lot = TextEditingController(),
      quantity = TextEditingController(),
      warehouse = TextEditingController(text: 'Main branch');
  late String medicine;
  DateTime expiry = DateTime.now().add(const Duration(days: 90));
  BatchCondition condition = BatchCondition.saleable;
  @override
  void initState() {
    super.initState();
    medicine = widget.medicines.first.id;
  }

  @override
  void dispose() {
    lot.dispose();
    quantity.dispose();
    warehouse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Receive synthetic batch'),
    content: SizedBox(
      width: 480,
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: medicine,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Medicine'),
                items: [
                  for (final m in widget.medicines)
                    DropdownMenuItem(
                      value: m.id,
                      child: Text(m.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => medicine = v!),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: lot,
                decoration: const InputDecoration(labelText: 'Lot number'),
                validator: requiredField,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: quantity,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
                validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                    ? 'Positive integer required'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: warehouse,
                decoration: const InputDecoration(
                  labelText: 'Warehouse (within demo branch)',
                ),
                validator: requiredField,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<BatchCondition>(
                value: condition,
                decoration: const InputDecoration(labelText: 'Condition'),
                items: [
                  for (final c in [
                    BatchCondition.saleable,
                    BatchCondition.quarantine,
                  ])
                    DropdownMenuItem(value: c, child: Text(c.name)),
                ],
                onChanged: (v) => setState(() => condition = v!),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: expiry,
                    firstDate: DateTime.now().add(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (date != null && mounted) setState(() => expiry = date);
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('Expiry: ${displayDate(expiry)}'),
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
          if (!form.currentState!.validate()) return;
          Navigator.pop(
            context,
            InventoryBatch(
              id: newId('B'),
              medicineId: medicine,
              lot: lot.text.trim(),
              expiry: expiry,
              quantity: int.parse(quantity.text),
              warehouse: warehouse.text.trim(),
              condition: condition,
            ),
          );
        },
        child: const Text('Receive'),
      ),
    ],
  );
}

class AdjustmentDialog extends StatefulWidget {
  const AdjustmentDialog({super.key, required this.batch});
  final InventoryBatch batch;
  @override
  State<AdjustmentDialog> createState() => _AdjustmentDialogState();
}

class _AdjustmentDialogState extends State<AdjustmentDialog> {
  final form = GlobalKey<FormState>();
  final delta = TextEditingController(), reason = TextEditingController();
  @override
  void dispose() {
    delta.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Adjust ${widget.batch.lot}'),
    content: SizedBox(
      width: 400,
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current quantity: ${widget.batch.quantity}'),
            const SizedBox(height: 10),
            TextFormField(
              controller: delta,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'Change (+/- units)',
              ),
              validator: (v) {
                final n = int.tryParse(v ?? '');
                return n == null || n == 0 || widget.batch.quantity + n < 0
                    ? 'Invalid adjustment'
                    : null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: reason,
              decoration: const InputDecoration(labelText: 'Reason'),
              validator: requiredField,
            ),
          ],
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
          if (form.currentState!.validate())
            Navigator.pop(context, (int.parse(delta.text), reason.text.trim()));
        },
        child: const Text('Record adjustment'),
      ),
    ],
  );
}

void showReceipt(BuildContext context, SaleReceipt receipt) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Demo receipt - not a fiscal invoice'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Orient Plus Pharmacy | Synthetic sale'),
              Text(receipt.id),
              Text(displayDate(receipt.at)),
              Text(receipt.customerLabel),
              const Divider(),
              for (final line in receipt.lines)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(line.name),
                  subtitle: Text(
                    '${line.quantity} x ${formatPkr(line.unitPriceMinor)}',
                  ),
                  trailing: Text(formatPkr(line.totalMinor)),
                ),
              const Divider(),
              Text('Subtotal: ${formatPkr(receipt.subtotalMinor)}'),
              Text('Demo discount: ${formatPkr(receipt.discountMinor)}'),
              Text('Demo tax: ${formatPkr(receipt.taxMinor)}'),
              Text(
                'Total: ${formatPkr(receipt.totalMinor)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text('Payment preview: ${receipt.payment.name}'),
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
    ),
  );
}

class ReasonDialog extends StatefulWidget {
  const ReasonDialog({
    super.key,
    required this.title,
    required this.message,
    required this.action,
  });
  final String title, message, action;
  @override
  State<ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<ReasonDialog> {
  final form = GlobalKey<FormState>();
  final reason = TextEditingController();
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 420,
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.message),
              const SizedBox(height: 12),
              TextFormField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                validator: requiredField,
                maxLines: 2,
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
          if (form.currentState!.validate())
            Navigator.pop(context, reason.text.trim());
        },
        child: Text(widget.action),
      ),
    ],
  );
}
