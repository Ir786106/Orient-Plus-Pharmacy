import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/orient_core.dart';
import 'package:orient_core/operations.dart';
import 'package:orient_design_system/orient_design_system.dart';

import 'operations_pages.dart';
import 'operations_state.dart';
import 'business_state.dart';

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});
  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  String query = '', customer = 'Walk-in demo';
  Map<String, int> cart = {};
  DemoPayment payment = DemoPayment.cash;
  final discount = TextEditingController(text: '0'),
      tax = TextEditingController(text: '0');
  bool busy = false, history = false;
  @override
  void dispose() {
    discount.dispose();
    tax.dispose();
    super.dispose();
  }

  int? percentBps(String text) {
    final amount = parseMoney(text);
    return amount != null && amount <= 10000 ? amount : null;
  }

  void add(MedicineRecord item, OperationsSnapshot snapshot) {
    if (item.requiresPrescription ||
        (cart[item.id] ?? 0) >= snapshot.available(item.id, DateTime.now()))
      return;
    setState(() => cart = {...cart, item.id: (cart[item.id] ?? 0) + 1});
  }

  void remove(String id) {
    setState(() {
      final updated = {...cart};
      final n = updated[id] ?? 0;
      if (n <= 1) {
        updated.remove(id);
      } else {
        updated[id] = n - 1;
      }
      cart = updated;
    });
  }

  Future<void> refund(SaleReceipt receipt) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const ReasonDialog(
        title: 'Record full demo return',
        message: 'The demo refund reverses receipt revenue. Returned units enter quarantine and cannot be sold. No actual payment is reversed.',
        action: 'Record demo refund',
      ),
    );
    if (reason == null || !mounted) return;
    try {
      ref.read(operationsProvider.notifier).refund(receipt.id, reason);
      orientToast(context, 'Demo refund recorded');
    } catch (error) {
      orientToast(context, error.toString());
    }
  }

  Future<void> complete() async {
    final d = percentBps(discount.text), t = percentBps(tax.text);
    if (busy || cart.isEmpty || d == null || t == null) return;
    setState(() => busy = true);
    final items = Map<String, int>.of(cart);
    final selectedCustomer = customer, selectedPayment = payment;
    try {
      final confirmed = await orientConfirm(
        context,
        title: 'Complete synthetic sale?',
        message: 'This only updates the in-memory demo ledger. No money is collected and no medicine is dispensed.',
        action: 'Record demo sale',
      );
      if (!confirmed || !mounted) return;
      final result = ref
          .read(operationsProvider.notifier)
          .checkout(
            id: newId('DEMO-SALE'),
            quantities: items,
            customer: selectedCustomer,
            discountBps: d,
            taxBps: t,
            payment: selectedPayment,
          );
      setState(() => cart = {});
      orientToast(context, 'Demo sale recorded');
      showReceipt(context, result);
    } catch (error) {
      if (mounted) orientToast(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(operationsProvider);
    final customers = ref.watch(customersProvider);
    final now = DateTime.now();
    final items = snapshot.search(query);
    final lines = [
      for (final entry in cart.entries)
        SaleLine(
          entry.key,
          snapshot.medicine(entry.key).name,
          entry.value,
          snapshot.medicine(entry.key).priceMinor,
        ),
    ];
    final subtotal = lines.fold<int>(0, (n, l) => n + l.totalMinor);
    final d = percentBps(discount.text), t = percentBps(tax.text);
    final quote = d == null || t == null
        ? null
        : calculateDemoQuote(subtotal, d, t);
    final valid = lines.every(
      (line) =>
          !snapshot.medicine(line.medicineId).requiresPrescription &&
          line.quantity <= snapshot.available(line.medicineId, now),
    );
    final browse = OrientPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Product lookup', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          OrientSearch(
            label: 'Search product or barcode',
            onChanged: (v) => setState(() => query = v),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty) const OrientEmpty(label: 'No matching product.'),
          for (final item in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.medical_services_outlined),
              title: Text(item.name),
              subtitle: Text(
                '${formatPkr(item.priceMinor)} | ${item.requiresPrescription ? 'Rx blocked' : '${snapshot.available(item.id, now)} available'}',
              ),
              trailing: IconButton(
                tooltip: 'Add ${item.name}',
                onPressed:
                    busy ||
                        item.requiresPrescription ||
                        (cart[item.id] ?? 0) >= snapshot.available(item.id, now)
                    ? null
                    : () => add(item, snapshot),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ),
        ],
      ),
    );
    final basket = OrientPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Current sale', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: customer,
            decoration: const InputDecoration(labelText: 'Demo customer'),
            items: [
              const DropdownMenuItem(
                value: 'Walk-in demo',
                child: Text('Walk-in demo'),
              ),
              for (final c in customers)
                DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: busy ? null : (v) => setState(() => customer = v!),
          ),
          const SizedBox(height: 12),
          if (lines.isEmpty) const Text('Add an eligible product to begin.'),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Remove one ${line.name}',
                        onPressed: busy ? null : () => remove(line.medicineId),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('${line.quantity}'),
                      IconButton(
                        tooltip: 'Add one ${line.name}',
                        onPressed:
                            busy ||
                                line.quantity >=
                                    snapshot.available(line.medicineId, now)
                            ? null
                            : () => add(
                                snapshot.medicine(line.medicineId),
                                snapshot,
                              ),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          formatPkr(line.totalMinor),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const Divider(),
          const Text('Demo pricing controls - not a legal tax calculation'),
          const SizedBox(height: 10),
          TextField(
            controller: discount,
            enabled: !busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Discount (%)',
              errorText: d == null ? 'Enter 0 to 100' : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: tax,
            enabled: !busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Illustrative tax (%)',
              errorText: t == null ? 'Enter 0 to 100' : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<DemoPayment>(
            value: payment,
            decoration: const InputDecoration(labelText: 'Payment simulation'),
            items: const [
              DropdownMenuItem(
                value: DemoPayment.cash,
                child: Text('Cash preview'),
              ),
              DropdownMenuItem(
                value: DemoPayment.cardPreview,
                child: Text('Card preview'),
              ),
            ],
            onChanged: busy ? null : (v) => setState(() => payment = v!),
          ),
          const SizedBox(height: 16),
          Text('Subtotal: ${formatPkr(subtotal)}'),
          if (quote != null) ...[
            Text('Discount: ${formatPkr(quote.discountMinor)}'),
            Text('Illustrative tax: ${formatPkr(quote.taxMinor)}'),
            const SizedBox(height: 6),
            Text(
              'Total: ${formatPkr(quote.totalMinor)}',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
          if (!valid)
            const OrientStatus(
              'Stock changed or item requires Rx',
              tone: OrientTone.danger,
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: busy || !valid || lines.isEmpty || quote == null
                  ? null
                  : complete,
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text(busy ? 'Reviewing...' : 'Complete demo sale'),
            ),
          ),
          if (lines.isNotEmpty)
            TextButton(
              onPressed: busy ? null : () => setState(() => cart = {}),
              child: const Text('Clear sale'),
            ),
        ],
      ),
    );
    return OrientPage(
      title: 'Point of sale',
      subtitle: 'Synthetic counter checkout | FEFO stock allocation',
      children: [
        const DemoNotice(),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => setState(() => history = !history),
            icon: const Icon(Icons.history),
            label: Text(history ? 'New sale' : 'Transaction history'),
          ),
        ),
        const SizedBox(height: 12),
        if (history) ...[
          if (snapshot.sales.isEmpty)
            const OrientEmpty(label: 'No local demo transaction history.'),
          for (final receipt in snapshot.sales.reversed)
            OrientPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(receipt.id),
                    subtitle: Text(
                      '${receipt.customerLabel} | ${displayDate(receipt.at)}',
                    ),
                    trailing: Text(formatPkr(receipt.totalMinor)),
                    onTap: () => showReceipt(context, receipt),
                  ),
                  if (snapshot.refunded(receipt.id))
                    const OrientStatus(
                      'Refunded | return quarantined',
                      tone: OrientTone.warning,
                    )
                  else
                    TextButton.icon(
                      onPressed: () => refund(receipt),
                      icon: const Icon(Icons.assignment_return_outlined),
                      label: const Text('Record full demo return'),
                    ),
                ],
              ),
            ),
        ] else
          LayoutBuilder(
            builder: (context, box) => box.maxWidth >= 900
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: browse),
                      const SizedBox(width: 12),
                      Expanded(flex: 4, child: basket),
                    ],
                  )
                : Column(children: [browse, basket]),
          ),
      ],
    );
  }
}
