import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/operations.dart';
import 'package:orient_core/orient_core.dart';
import 'package:orient_core/procurement.dart';
import 'package:orient_design_system/orient_design_system.dart';

import 'operations_pages.dart';
import 'operations_state.dart';
import 'procurement_state.dart';

String purchaseLabel(PurchaseStatus s) => switch (s) {
  PurchaseStatus.draft => 'Draft',
  PurchaseStatus.approved => 'Approved',
  PurchaseStatus.partiallyReceived => 'Partially received',
  PurchaseStatus.received => 'Received',
  PurchaseStatus.cancelled => 'Cancelled',
};
OrientTone purchaseTone(PurchaseStatus s) => switch (s) {
  PurchaseStatus.received => OrientTone.success,
  PurchaseStatus.cancelled => OrientTone.danger,
  PurchaseStatus.approved ||
  PurchaseStatus.partiallyReceived => OrientTone.warning,
  _ => OrientTone.neutral,
};
void procurementAction(
  BuildContext context,
  WidgetRef ref,
  void Function(ProcurementRepository) action,
  String message,
) {
  try {
    ref.read(procurementProvider.notifier).perform(action);
    orientToast(context, message);
  } catch (error) {
    orientToast(context, error.toString());
  }
}

class SuppliersPage extends ConsumerStatefulWidget {
  const SuppliersPage({super.key});
  @override
  ConsumerState<SuppliersPage> createState() => _SuppliersPageState();
}

class _SuppliersPageState extends ConsumerState<SuppliersPage> {
  String query = '', status = 'All';
  bool ascending = true;
  int page = 0;
  Future<void> edit(Supplier? initial) async {
    final result = await showDialog<Supplier>(
      context: context,
      builder: (_) => SupplierDialog(initial: initial),
    );
    if (result != null && mounted)
      procurementAction(
        context,
        ref,
        (r) => r.saveSupplier(result),
        'Demo supplier saved',
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(procurementProvider);
    final matches =
        p
            .search(query)
            .where((s) => status == 'All' || s.status.name == status)
            .toList()
          ..sort(
            (a, b) => ascending
                ? a.company.compareTo(b.company)
                : b.company.compareTo(a.company),
          );
    const size = 8;
    final last = matches.isEmpty ? 0 : (matches.length - 1) ~/ size;
    final index = page.clamp(0, last).toInt();
    return OrientPage(
      title: 'Supplier management',
      subtitle: 'Procurement partners | synthetic records',
      children: [
        const DemoNotice(),
        OrientAdaptiveGrid(
          children: [
            OrientKpi(
              label: 'Suppliers',
              value: '${p.suppliers.length}',
              icon: Icons.business_outlined,
            ),
            OrientKpi(
              label: 'Active',
              value:
                  '${p.suppliers.where((s) => s.status == SupplierStatus.active).length}',
              icon: Icons.check_circle_outline,
            ),
            OrientKpi(
              label: 'Accounts payable',
              value: formatPkr(p.totalPayable),
              icon: Icons.account_balance_wallet_outlined,
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => edit(null),
            icon: const Icon(Icons.add),
            label: const Text('Add supplier'),
          ),
        ),
        const SizedBox(height: 12),
        OrientSearch(
          label: 'Search company, category or contact',
          onChanged: (v) => setState(() {
            query = v;
            page = 0;
          }),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in ['All', 'active', 'inactive'])
              ChoiceChip(
                label: Text(s),
                selected: status == s,
                onSelected: (_) => setState(() {
                  status = s;
                  page = 0;
                }),
              ),
            FilterChip(
              label: Text(ascending ? 'Company A-Z' : 'Company Z-A'),
              selected: !ascending,
              onSelected: (_) => setState(() => ascending = !ascending),
            ),
          ],
        ),
        if (matches.isEmpty)
          const OrientEmpty(label: 'No suppliers match your filters.'),
        for (final s in matches.skip(index * size).take(size))
          OrientPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.business_outlined),
                  title: Text(s.company),
                  subtitle: Text('${s.category} | ${s.contact}'),
                  trailing: IconButton(
                    tooltip: 'Edit supplier',
                    onPressed: () => edit(s),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OrientStatus(
                      s.status.name,
                      tone: s.status == SupplierStatus.active
                          ? OrientTone.success
                          : OrientTone.neutral,
                    ),
                    Text('Outstanding: ${formatPkr(p.payable(s.id))}'),
                    TextButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => SupplierProfile(supplierId: s.id),
                      ),
                      child: const Text('View profile'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (matches.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous page',
                onPressed: index == 0
                    ? null
                    : () => setState(() => page = index - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('Page ${index + 1} of ${last + 1}'),
              IconButton(
                tooltip: 'Next page',
                onPressed: index == last
                    ? null
                    : () => setState(() => page = index + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}

class SupplierDialog extends StatefulWidget {
  const SupplierDialog({super.key, this.initial});
  final Supplier? initial;
  @override
  State<SupplierDialog> createState() => _SupplierDialogState();
}

class _SupplierDialogState extends State<SupplierDialog> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields;
  late SupplierStatus status;
  @override
  void initState() {
    super.initState();
    final s = widget.initial;
    status = s?.status ?? SupplierStatus.active;
    fields = {
      for (final e in {
        'Company': s?.company ?? '',
        'Contact name': s?.contact ?? '',
        'Demo email': s?.email ?? '',
        'Demo phone label': s?.phone ?? '',
        'Demo address': s?.address ?? '',
        'Category': s?.category ?? '',
      }.entries)
        e.key: TextEditingController(text: e.value),
    };
  }

  @override
  void dispose() {
    for (final c in fields.values) c.dispose();
    super.dispose();
  }

  String val(String k) => fields[k]!.text.trim();
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.initial == null ? 'Add synthetic supplier' : 'Edit supplier',
    ),
    content: SizedBox(
      width: 480,
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final key in fields.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextFormField(
                    controller: fields[key],
                    decoration: InputDecoration(labelText: key),
                    validator: (v) {
                      final base = requiredField(v);
                      if (base != null) return base;
                      if (key == 'Demo email' &&
                          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(v!.trim()))
                        return 'Enter a valid demo email';
                      return null;
                    },
                  ),
                ),
              DropdownButtonFormField<SupplierStatus>(
                value: status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: [
                  for (final s in SupplierStatus.values)
                    DropdownMenuItem(value: s, child: Text(s.name)),
                ],
                onChanged: (v) => setState(() => status = v!),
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
            Navigator.pop(
              context,
              Supplier(
                id: widget.initial?.id ?? newId('SUP'),
                company: val('Company'),
                contact: val('Contact name'),
                email: val('Demo email'),
                phone: val('Demo phone label'),
                address: val('Demo address'),
                category: val('Category'),
                status: status,
              ),
            );
        },
        child: const Text('Save supplier'),
      ),
    ],
  );
}

class SupplierProfile extends ConsumerWidget {
  const SupplierProfile({super.key, required this.supplierId});
  final String supplierId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(procurementProvider), s = p.supplier(supplierId);
    final orders = p.orders.where((o) => o.supplierId == supplierId).toList();
    final receipts = p.receipts
        .where((r) => p.order(r.orderId).supplierId == supplierId)
        .toList();
    final payments = p.payments
        .where((r) => r.supplierId == supplierId)
        .toList();
    return AlertDialog(
      title: Text(s.company),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${s.category} | ${s.status.name}'),
              Text('Contact: ${s.contact}'),
              Text(s.email),
              Text(s.phone),
              Text(s.address),
              const Divider(),
              Text(
                'Outstanding: ${formatPkr(p.payable(s.id))}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text('Invoices: ${formatPkr(p.invoiced(s.id))}'),
              Text('Credits: ${formatPkr(p.credited(s.id))}'),
              Text('Payments: ${formatPkr(p.paid(s.id))}'),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: p.payable(s.id) <= 0
                    ? null
                    : () async {
                        final result = await showDialog<(int, String)>(
                          context: context,
                          builder: (_) =>
                              PaymentDialog(maximum: p.payable(s.id)),
                        );
                        if (result != null && context.mounted)
                          procurementAction(
                            context,
                            ref,
                            (r) => r.recordPayment(
                              SupplierPayment(
                                newId('PAY'),
                                s.id,
                                result.$1,
                                result.$2,
                                DateTime.now(),
                              ),
                            ),
                            'Demo payment recorded',
                          );
                      },
                child: const Text('Record demo payment'),
              ),
              const Divider(),
              Text(
                'Performance: ${orders.where((o) => o.status == PurchaseStatus.received).length} completed of ${orders.where((o) => o.status != PurchaseStatus.cancelled).length} non-cancelled orders',
              ),
              Text(
                'Purchase history',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (orders.isEmpty) const Text('No purchase orders.'),
              for (final o in orders)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(o.id),
                  subtitle: Text(purchaseLabel(o.status)),
                  trailing: Text(formatPkr(o.quote.totalMinor)),
                ),
              Text(
                'Supplier invoices',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (receipts.isEmpty) const Text('No invoices received.'),
              for (final r in receipts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.invoiceRef),
                  subtitle: Text('${r.lot} | ${r.quantity} units'),
                  trailing: Text(formatPkr(r.amountMinor)),
                ),
              Text(
                'Payment history',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (payments.isEmpty) const Text('No recorded payments.'),
              for (final pay in payments)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(pay.reference),
                  subtitle: Text(displayDate(pay.at)),
                  trailing: Text(formatPkr(pay.amountMinor)),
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

class PaymentDialog extends StatefulWidget {
  const PaymentDialog({super.key, required this.maximum});
  final int maximum;
  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final form = GlobalKey<FormState>(),
      amount = TextEditingController(),
      reference = TextEditingController();
  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record simulated supplier payment'),
    content: SizedBox(
      width: 400,
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Maximum: ${formatPkr(widget.maximum)}'),
            const SizedBox(height: 12),
            TextFormField(
              controller: amount,
              decoration: const InputDecoration(labelText: 'Amount (PKR)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final n = parseMoney(v ?? '');
                return n == null || n <= 0 || n > widget.maximum
                    ? 'Enter amount within outstanding balance'
                    : null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: reference,
              decoration: const InputDecoration(labelText: 'Demo reference'),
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
            Navigator.pop(context, (
              parseMoney(amount.text)!,
              reference.text.trim(),
            ));
        },
        child: const Text('Record'),
      ),
    ],
  );
}

class PurchasesPage extends ConsumerStatefulWidget {
  const PurchasesPage({super.key});
  @override
  ConsumerState<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends ConsumerState<PurchasesPage> {
  String query = '';
  PurchaseStatus? filter;
  Future<void> create() async {
    final p = ref.read(procurementProvider);
    final medicines = ref.read(operationsProvider).medicines;
    final active = p.suppliers
        .where((s) => s.status == SupplierStatus.active)
        .toList();
    if (active.isEmpty || medicines.isEmpty) {
      orientToast(context, 'Add active supplier and medicine first.');
      return;
    }
    final result = await showDialog<PurchaseOrder>(
      context: context,
      builder: (_) => PurchaseDialog(suppliers: active, medicines: medicines),
    );
    if (result != null && mounted)
      procurementAction(
        context,
        ref,
        (r) => r.createOrder(result),
        'Draft purchase created',
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(procurementProvider);
    final orders = p.orders.reversed
        .where(
          (o) =>
              (filter == null || filter == o.status) &&
              '${o.id} ${p.supplier(o.supplierId).company}'
                  .toLowerCase()
                  .contains(query.trim().toLowerCase()),
        )
        .toList();
    return OrientPage(
      title: 'Purchase orders',
      subtitle: 'Order, approve, receive and reconcile demo stock',
      children: [
        const DemoNotice(),
        OrientAdaptiveGrid(
          children: [
            OrientKpi(
              label: 'Purchase orders',
              value: '${p.orders.length}',
              icon: Icons.shopping_bag_outlined,
            ),
            OrientKpi(
              label: 'Awaiting receiving',
              value:
                  '${p.orders.where((o) => o.status == PurchaseStatus.approved || o.status == PurchaseStatus.partiallyReceived).length}',
              icon: Icons.local_shipping_outlined,
            ),
            OrientKpi(
              label: 'Net received purchases',
              value: formatPkr(p.purchaseMinor),
              icon: Icons.receipt_long_outlined,
            ),
            OrientKpi(
              label: 'Outstanding balance',
              value: formatPkr(p.totalPayable),
              icon: Icons.payments_outlined,
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: create,
            icon: const Icon(Icons.add),
            label: const Text('Create purchase order'),
          ),
        ),
        const SizedBox(height: 12),
        OrientSearch(
          label: 'Search order or supplier',
          onChanged: (v) => setState(() => query = v),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: filter == null,
              onSelected: (_) => setState(() => filter = null),
            ),
            for (final s in PurchaseStatus.values)
              ChoiceChip(
                label: Text(purchaseLabel(s)),
                selected: filter == s,
                onSelected: (_) => setState(() => filter = s),
              ),
          ],
        ),
        if (orders.isEmpty)
          const OrientEmpty(
            label: 'No purchase orders match. Create a synthetic order.',
          ),
        for (final o in orders)
          OrientPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(o.id),
                  subtitle: Text(
                    '${p.supplier(o.supplierId).company} | ${displayDate(o.createdAt)}',
                  ),
                  trailing: Text(formatPkr(o.quote.totalMinor)),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OrientStatus(
                      purchaseLabel(o.status),
                      tone: purchaseTone(o.status),
                    ),
                    Text(
                      '${o.lines.fold<int>(0, (n, l) => n + p.received(o.id, l.medicineId))} / ${o.lines.fold<int>(0, (n, l) => n + l.quantity)} units received',
                    ),
                    TextButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => PurchaseProfile(orderId: o.id),
                      ),
                      child: const Text('View order'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class PurchaseDialog extends StatefulWidget {
  const PurchaseDialog({
    super.key,
    required this.suppliers,
    required this.medicines,
  });
  final List<Supplier> suppliers;
  final List<MedicineRecord> medicines;
  @override
  State<PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends State<PurchaseDialog> {
  final form = GlobalKey<FormState>(),
      qty = TextEditingController(text: '1'),
      cost = TextEditingController(),
      discount = TextEditingController(text: '0'),
      tax = TextEditingController(text: '0');
  final lines = <PurchaseLine>[];
  late String supplier, medicine;
  @override
  void initState() {
    super.initState();
    supplier = widget.suppliers.first.id;
    medicine = widget.medicines.first.id;
  }

  @override
  void dispose() {
    for (final c in [qty, cost, discount, tax]) c.dispose();
    super.dispose();
  }

  int? bps(String value) {
    final n = parseMoney(value);
    return n != null && n <= 10000 ? n : null;
  }

  void add() {
    final q = int.tryParse(qty.text), c = parseMoney(cost.text);
    if (q == null ||
        q <= 0 ||
        q > 100000 ||
        c == null ||
        c <= 0 ||
        c > 1000000000) {
      orientToast(context, 'Enter positive quantity and valid unit cost.');
      return;
    }
    if (lines.any((l) => l.medicineId == medicine)) {
      orientToast(
        context,
        'Medicine already included. Remove its line to change.',
      );
      return;
    }
    setState(() => lines.add(PurchaseLine(medicine, q, c)));
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = lines.fold<int>(0, (n, l) => n + l.subtotalMinor),
        d = bps(discount.text),
        t = bps(tax.text);
    final quote = d == null || t == null
        ? null
        : calculateDemoQuote(subtotal, d, t);
    return AlertDialog(
      title: const Text('Create draft purchase'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: supplier,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Supplier'),
                  items: [
                    for (final s in widget.suppliers)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text(s.company, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => supplier = v!),
                ),
                const SizedBox(height: 12),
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
                TextField(
                  controller: qty,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Unit cost (PKR)',
                  ),
                ),
                TextButton.icon(
                  onPressed: add,
                  icon: const Icon(Icons.add),
                  label: const Text('Add line'),
                ),
                for (final l in lines)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      widget.medicines
                          .firstWhere((m) => m.id == l.medicineId)
                          .name,
                    ),
                    subtitle: Text(
                      '${l.quantity} x ${formatPkr(l.unitCostMinor)}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove line',
                      onPressed: () => setState(() => lines.remove(l)),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: discount,
                  decoration: const InputDecoration(
                    labelText: 'Illustrative discount (%)',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) =>
                      bps(v ?? '') == null ? 'Enter 0 to 100' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: tax,
                  decoration: const InputDecoration(
                    labelText: 'Illustrative tax (%)',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) =>
                      bps(v ?? '') == null ? 'Enter 0 to 100' : null,
                ),
                if (quote != null)
                  Text(
                    'Draft total: ${formatPkr(quote.totalMinor)}',
                    style: Theme.of(context).textTheme.titleLarge,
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
          onPressed: lines.isEmpty
              ? null
              : () {
                  if (form.currentState!.validate())
                    Navigator.pop(
                      context,
                      PurchaseOrder(
                        id: newId('PO'),
                        supplierId: supplier,
                        createdAt: DateTime.now(),
                        lines: lines,
                        discountBps: d!,
                        taxBps: t!,
                      ),
                    );
                },
          child: const Text('Save draft'),
        ),
      ],
    );
  }
}

class PurchaseProfile extends ConsumerWidget {
  const PurchaseProfile({super.key, required this.orderId});
  final String orderId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(procurementProvider),
        o = p.order(orderId),
        inventory = ref.watch(operationsProvider);
    final canReceive =
        o.status == PurchaseStatus.approved ||
        o.status == PurchaseStatus.partiallyReceived;
    return AlertDialog(
      title: Text(o.id),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(p.supplier(o.supplierId).company),
              OrientStatus(
                purchaseLabel(o.status),
                tone: purchaseTone(o.status),
              ),
              Text(
                'Draft total: ${formatPkr(o.quote.totalMinor)} | discount ${o.discountBps / 100}% | tax ${o.taxBps / 100}%',
              ),
              Wrap(
                spacing: 8,
                children: [
                  if (o.status == PurchaseStatus.draft)
                    FilledButton(
                      onPressed: () async {
                        if (await orientConfirm(
                              context,
                              title: 'Approve demo purchase?',
                              message: 'Approval enables inventory receiving only in local mock.',
                              action: 'Approve',
                            ) &&
                            context.mounted)
                          procurementAction(
                            context,
                            ref,
                            (r) => r.approve(o.id),
                            'Purchase approved',
                          );
                      },
                      child: const Text('Approve'),
                    ),
                  if (o.status == PurchaseStatus.draft ||
                      o.status == PurchaseStatus.approved)
                    OutlinedButton(
                      onPressed: () async {
                        if (await orientConfirm(
                              context,
                              title: 'Cancel demo order?',
                              message: 'Only orders with no receipts can be cancelled.',
                              action: 'Cancel order',
                            ) &&
                            context.mounted)
                          procurementAction(
                            context,
                            ref,
                            (r) => r.cancel(o.id),
                            'Purchase cancelled',
                          );
                      },
                      child: const Text('Cancel order'),
                    ),
                ],
              ),
              const Divider(),
              Text(
                'Order lines',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final l in o.lines)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(inventory.medicine(l.medicineId).name),
                      subtitle: Text(
                        '${p.received(o.id, l.medicineId)} / ${l.quantity} received',
                      ),
                      trailing: Text(formatPkr(l.subtotalMinor)),
                    ),
                    if (canReceive &&
                        p.received(o.id, l.medicineId) < l.quantity)
                      TextButton.icon(
                        onPressed: () async {
                          final result = await showDialog<ReceiptInput>(
                            context: context,
                            builder: (_) => ReceiptDialog(
                              maximum:
                                  l.quantity - p.received(o.id, l.medicineId),
                            ),
                          );
                          if (result != null && context.mounted)
                            procurementAction(
                              context,
                              ref,
                              (r) => r.receive(
                                requestId: newId('REC'),
                                orderId: o.id,
                                medicineId: l.medicineId,
                                lot: result.lot,
                                expiry: result.expiry,
                                quantity: result.quantity,
                                invoiceRef: result.invoice,
                                at: DateTime.now(),
                              ),
                              'Batch received into inventory',
                            );
                        },
                        icon: const Icon(Icons.inventory_2_outlined),
                        label: const Text('Receive batch'),
                      ),
                  ],
                ),
              const Divider(),
              Text(
                'Received batches / invoices',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final r in p.receipts.where((r) => r.orderId == o.id))
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(r.invoiceRef),
                      subtitle: Text(
                        '${r.lot} | ${r.quantity} units | expires ${displayDate(r.expiry)}',
                      ),
                      trailing: Text(formatPkr(r.amountMinor)),
                    ),
                    Text('Returned: ${p.returned(r.id)} of ${r.quantity}'),
                    if (p.returned(r.id) < r.quantity)
                      TextButton(
                        onPressed: () async {
                          final actual = inventory.batches
                              .firstWhere((b) => b.id == r.batchId)
                              .quantity;
                          final remaining = r.quantity - p.returned(r.id);
                          final max = actual < remaining ? actual : remaining;
                          if (max <= 0) {
                            orientToast(context, 'No received units remain.');
                            return;
                          }
                          final result = await showDialog<(int, String)>(
                            context: context,
                            builder: (_) => ReturnDialog(maximum: max),
                          );
                          if (result != null && context.mounted)
                            procurementAction(
                              context,
                              ref,
                              (repo) => repo.returnToSupplier(
                                requestId: newId('PUR-RET'),
                                receiptId: r.id,
                                quantity: result.$1,
                                reason: result.$2,
                                at: DateTime.now(),
                              ),
                              'Supplier return recorded',
                            );
                        },
                        child: const Text('Record supplier return'),
                      ),
                    for (final ret in p.returns.where(
                      (t) => t.receiptId == r.id,
                    ))
                      Text(
                        '${ret.quantity} returned | credit ${formatPkr(ret.creditMinor)} | ${ret.reason}',
                      ),
                  ],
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

class ReceiptInput {
  const ReceiptInput(this.lot, this.invoice, this.quantity, this.expiry);
  final String lot, invoice;
  final int quantity;
  final DateTime expiry;
}

class ReceiptDialog extends StatefulWidget {
  const ReceiptDialog({super.key, required this.maximum});
  final int maximum;
  @override
  State<ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<ReceiptDialog> {
  final form = GlobalKey<FormState>(),
      lot = TextEditingController(),
      invoice = TextEditingController(),
      qty = TextEditingController();
  DateTime expiry = DateTime.now().add(const Duration(days: 90));
  @override
  void dispose() {
    lot.dispose();
    invoice.dispose();
    qty.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Receive approved purchase batch'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Remaining: ${widget.maximum} units. One lot and unique supplier invoice per receipt.',
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: lot,
                decoration: const InputDecoration(labelText: 'Lot number'),
                validator: requiredField,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: invoice,
                decoration: const InputDecoration(
                  labelText: 'Demo invoice reference',
                ),
                validator: requiredField,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null || n <= 0 || n > widget.maximum
                      ? 'Enter a valid outstanding quantity'
                      : null;
                },
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final value = await showDatePicker(
                    context: context,
                    initialDate: expiry,
                    firstDate: DateTime.now().add(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (value != null && mounted) setState(() => expiry = value);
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
          if (form.currentState!.validate())
            Navigator.pop(
              context,
              ReceiptInput(
                lot.text.trim(),
                invoice.text.trim(),
                int.parse(qty.text),
                expiry,
              ),
            );
        },
        child: const Text('Receive'),
      ),
    ],
  );
}

class ReturnDialog extends StatefulWidget {
  const ReturnDialog({super.key, required this.maximum});
  final int maximum;
  @override
  State<ReturnDialog> createState() => _ReturnDialogState();
}

class _ReturnDialogState extends State<ReturnDialog> {
  final form = GlobalKey<FormState>(),
      qty = TextEditingController(),
      reason = TextEditingController();
  @override
  void dispose() {
    qty.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Return received stock to supplier'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Maximum physically remaining: ${widget.maximum}. Demo credit requires an unpaid supplier balance.',
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity'),
              validator: (v) {
                final n = int.tryParse(v ?? '');
                return n == null || n <= 0 || n > widget.maximum
                    ? 'Invalid quantity'
                    : null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: reason,
              decoration: const InputDecoration(labelText: 'Return reason'),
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
            Navigator.pop(context, (int.parse(qty.text), reason.text.trim()));
        },
        child: const Text('Record return'),
      ),
    ],
  );
}
