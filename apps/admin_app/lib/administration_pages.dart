import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/access_control.dart';
import 'package:orient_core/attendance.dart';
import 'package:orient_core/workforce.dart';
import 'package:orient_core/stock_transfers.dart';
import 'package:orient_core/system_admin.dart';
import 'package:orient_design_system/orient_design_system.dart';

import 'administration_state.dart';
import 'operations_pages.dart';

Future<List<String>?> adminForm(
  BuildContext context,
  String title,
  List<String> labels, {
  List<String>? initial,
}) => showDialog<List<String>>(
  context: context,
  builder: (_) => _AdminForm(title, labels, initial),
);

class _AdminForm extends StatefulWidget {
  const _AdminForm(this.title, this.labels, this.initial);
  final String title;
  final List<String> labels;
  final List<String>? initial;
  @override
  State<_AdminForm> createState() => _AdminFormState();
}

class _AdminFormState extends State<_AdminForm> {
  final form = GlobalKey<FormState>();
  late final List<TextEditingController> fields;
  @override
  void initState() {
    super.initState();
    fields = [
      for (var i = 0; i < widget.labels.length; i++)
        TextEditingController(text: widget.initial?[i] ?? ''),
    ];
  }

  @override
  void dispose() {
    for (final f in fields) f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 460,
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < widget.labels.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: fields[i],
                    decoration: InputDecoration(labelText: widget.labels[i]),
                    validator: requiredField,
                  ),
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
            Navigator.pop(context, fields.map((f) => f.text.trim()).toList());
        },
        child: const Text('Save'),
      ),
    ],
  );
}

void adminAction(BuildContext context, WidgetRef ref, void Function() action) {
  try {
    action();
    refreshAdministration(ref);
    orientToast(context, 'Demo operation recorded');
  } catch (e) {
    orientToast(context, e.toString());
  }
}

class AdministrationPage extends ConsumerStatefulWidget {
  const AdministrationPage(this.section, {super.key});
  final String section;
  @override
  ConsumerState<AdministrationPage> createState() => _AdministrationPageState();
}

class _AdministrationPageState extends ConsumerState<AdministrationPage> {
  String query = '';
  bool match(String s) => s.toLowerCase().contains(query.toLowerCase());
  @override
  Widget build(BuildContext context) {
    ref.watch(administrationRevision);
    final a = ref.watch(actorProvider),
        d = ref.watch(administrationProvider),
        now = DateTime.now();
    final branches = d.workforce.branches(a),
        employees = d.workforce.employees(a);
    final widgets = <Widget>[
      const DemoNotice(),
      OrientSearch(
        label: 'Search records',
        onChanged: (v) => setState(() => query = v),
      ),
    ];
    void run(void Function() f) => adminAction(context, ref, f);
    Future<void> editEmployee(EmployeeRecord? e) async {
      final data = await adminForm(
        context,
        e == null ? 'New employee' : 'Edit employee',
        [
          'Name',
          'Department',
          'Designation',
          'Branch ID',
          'Role (enum name)',
          'Synthetic contact',
          'Employment type (permanent / partTime / contract)',
          'Joining date (YYYY-MM-DD)',
        ],
        initial: [
          e?.name ?? '',
          e?.department ?? 'Retail',
          e?.designation ?? 'Cashier',
          e?.branchId ?? mainBranchId,
          e?.role.name ?? 'cashier',
          e?.contact ?? 'Demo contact',
          e?.type.name ?? 'permanent',
          displayDate(e?.joined ?? now),
        ],
      );
      if (data == null || !mounted) return;
      run(
        () => d.workforce.saveEmployee(
          a,
          EmployeeRecord(
            id: e?.id ?? d.workforce.nextEmployeeId(),
            name: data[0],
            department: data[1],
            designation: data[2],
            branchId: data[3],
            role: StaffRole.values.byName(data[4]),
            contact: data[5],
            type: EmploymentType.values.byName(data[6]),
            joined: DateTime.parse(data[7]),
            active: e?.active ?? true,
            emergencyContact: e?.emergencyContact ?? '',
            documentRef: e?.documentRef ?? '',
          ),
          now,
        ),
      );
    }

    Future<void> editBranch(BranchRecord? b) async {
      final data = await adminForm(
        context,
        b == null ? 'New branch' : 'Edit branch',
        [
          'Branch code',
          'Name',
          'Synthetic address',
          'Synthetic contact',
          'Operating hours',
          'License metadata (demo)',
          'Manager ID (none or EMP-ID)',
        ],
        initial: [
          b?.code ?? '',
          b?.name ?? '',
          b?.address ?? '',
          b?.contact ?? '',
          b?.hours ?? '09:00–21:00',
          b?.licenseRef.isNotEmpty == true ? b!.licenseRef : 'Demo only',
          b?.managerId ?? 'none',
        ],
      );
      if (data == null || !mounted) return;
      run(
        () => d.workforce.saveBranch(
          a,
          BranchRecord(
            id: b?.id ?? 'BR-${data[0]}',
            code: data[0],
            name: data[1],
            address: data[2],
            contact: data[3],
            hours: data[4],
            licenseRef: data[5],
            managerId: data[6] == 'none' ? null : data[6],
          ),
          now,
        ),
      );
    }

    switch (widget.section) {
      case 'Employees':
        widgets.add(
          OrientAdaptiveGrid(
            children: [
              OrientKpi(
                label: 'Employees',
                value: '${employees.length}',
                icon: Icons.people_outline,
              ),
              OrientKpi(
                label: 'Active',
                value: '${employees.where((e) => e.active).length}',
                icon: Icons.badge_outlined,
              ),
            ],
          ),
        );
        if (d.policy.allows(a, Permission.roles))
          widgets.add(
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () => editEmployee(null),
                child: const Text('Add employee'),
              ),
            ),
          );
        for (final e in employees.where(
          (e) => match(
            '${e.name} ${e.id} ${e.department} ${e.branchId} ${e.role.name}',
          ),
        )) {
          widgets.add(
            OrientPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    title: Text('${e.name} · ${e.id}'),
                    subtitle: Text(
                      '${e.designation} | ${e.department} | ${e.branchId}\n${e.role.name} · ${e.type.name} · ${e.active ? 'Active' : 'Inactive'}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Edit employee',
                      onPressed: () => editEmployee(e),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  Text('Joined: ${displayDate(e.joined)} | ${e.contact}'),
                  if (e.active)
                    TextButton(
                      onPressed: () async {
                        if (await orientConfirm(
                              context,
                              title: 'Deactivate employee?',
                              message: 'Historical records are retained.',
                              action: 'Deactivate',
                            ) &&
                            mounted)
                          run(
                            () => d.workforce.saveEmployee(
                              a,
                              EmployeeRecord(
                                id: e.id,
                                name: e.name,
                                department: e.department,
                                designation: e.designation,
                                branchId: e.branchId,
                                role: e.role,
                                joined: e.joined,
                                contact: e.contact,
                                emergencyContact: e.emergencyContact,
                                documentRef: e.documentRef,
                                type: e.type,
                                active: false,
                              ),
                              DateTime.now(),
                            ),
                          );
                      },
                      child: const Text('Deactivate'),
                    ),
                ],
              ),
            ),
          );
        }
        if (employees.isEmpty)
          widgets.add(
            const OrientEmpty(
              label: 'No employee records. Add a synthetic employee.',
            ),
          );
      case 'Branches':
        widgets.add(
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () => editBranch(null),
              child: const Text('Add branch'),
            ),
          ),
        );
        for (final b in branches.where(
          (b) => match('${b.name} ${b.code} ${b.address}'),
        )) {
          final stock = d.transfers.inventory(a, b.id);
          widgets.add(
            OrientPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    title: Text(b.name),
                    subtitle: Text('${b.code} | ${b.address} | ${b.hours}'),
                    trailing: IconButton(
                      tooltip: 'Edit branch',
                      onPressed: () => editBranch(b),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  Text(
                    'Employees: ${employees.where((e) => e.branchId == b.id).length} | Stock units: ${stock.batches.fold(0, (n, b) => n + b.quantity)} | POS receipts: ${stock.sales.length}',
                  ),
                  Text(
                    'Manager: ${b.managerId ?? 'Not assigned'} | License: ${b.licenseRef.isEmpty ? 'Not recorded' : b.licenseRef}',
                  ),
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text('Inventory: ${b.code}'),
                        content: SizedBox(
                          width: 480,
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                if (stock.batches.isEmpty)
                                  const Text('No stock'),
                                for (final batch in stock.batches)
                                  ListTile(
                                    title: Text(batch.lot),
                                    subtitle: Text(
                                      '${batch.id} | ${batch.medicineId} | ${displayDate(batch.expiry)}',
                                    ),
                                    trailing: Text('${batch.quantity}'),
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
                      ),
                    ),
                    child: const Text('View branch stock'),
                  ),
                ],
              ),
            ),
          );
        }
      case 'Transfers':
        final transfers = d.transfers.list(a);
        widgets.add(
          OrientAdaptiveGrid(
            children: [
              OrientKpi(
                label: 'Pending approval',
                value:
                    '${transfers.where((t) => t.status == TransferStatus.pendingApproval).length}',
                icon: Icons.pending_actions,
              ),
              OrientKpi(
                label: 'In transit units',
                value: '${transfers.fold(0, (n, t) => n + t.inTransit)}',
                icon: Icons.local_shipping_outlined,
              ),
            ],
          ),
        );
        widgets.add(
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () async {
                final data = await adminForm(
                  context,
                  'Create stock transfer',
                  [
                    'Source branch ID',
                    'Destination branch ID',
                    'Batch ID (see branch inventory)',
                    'Quantity',
                    'Reason',
                  ],
                  initial: [
                    mainBranchId,
                    'BR-NORTH',
                    '',
                    '1',
                    'Demo redistribution',
                  ],
                );
                if (data != null && mounted)
                  run(
                    () => d.transfers.create(
                      a,
                      id: newId('TR'),
                      source: data[0],
                      destination: data[1],
                      batchId: data[2],
                      quantity: int.parse(data[3]),
                      reason: data[4],
                      at: DateTime.now(),
                    ),
                  );
              },
              child: const Text('New transfer'),
            ),
          ),
        );
        for (final t in transfers.where(
          (t) => match(
            '${t.id} ${t.source} ${t.destination} ${t.batch.lot} ${t.status.name}',
          ),
        )) {
          widgets.add(
            OrientPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    title: Text(t.id),
                    subtitle: Text(
                      '${t.source} → ${t.destination} | ${t.status.name}',
                    ),
                  ),
                  Text(
                    '${t.batch.id} · ${t.batch.lot} | Requested ${t.quantity} · Received ${t.received} · In transit ${t.inTransit}',
                  ),
                  Text(t.reason),
                  for (final note in d.transfers.discrepancies(a, t.id))
                    Text('Discrepancy: $note'),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (t.status == TransferStatus.draft)
                        OutlinedButton(
                          onPressed: () => run(
                            () => d.transfers.transition(
                              a,
                              t.id,
                              TransferStatus.pendingApproval,
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('Submit'),
                        ),
                      if (t.status == TransferStatus.pendingApproval &&
                          t.creator != a.id &&
                          d.policy.allows(
                            a,
                            Permission.transferApprove,
                            branch: t.source,
                          )) ...[
                        FilledButton(
                          onPressed: () => run(
                            () => d.transfers.transition(
                              a,
                              t.id,
                              TransferStatus.approved,
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('Approve'),
                        ),
                        TextButton(
                          onPressed: () => run(
                            () => d.transfers.transition(
                              a,
                              t.id,
                              TransferStatus.rejected,
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('Reject'),
                        ),
                      ],
                      if (t.status == TransferStatus.pendingApproval &&
                          t.creator == a.id)
                        const Text(
                          'Switch to the separate demo approver in Roles.',
                        ),
                      if (t.status == TransferStatus.approved)
                        FilledButton(
                          onPressed: () => run(
                            () => d.transfers.dispatch(
                              a,
                              t.id,
                              newId('DISP'),
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('Dispatch'),
                        ),
                      if (t.status == TransferStatus.dispatched)
                        OutlinedButton(
                          onPressed: () => run(
                            () => d.transfers.transition(
                              a,
                              t.id,
                              TransferStatus.inTransit,
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('In transit'),
                        ),
                      if (t.inTransit > 0)
                        OutlinedButton(
                          onPressed: () async {
                            final data = await adminForm(
                              context,
                              'Report discrepancy',
                              ['Reason (synthetic only)'],
                            );
                            if (data != null && mounted)
                              run(
                                () => d.transfers.reportDiscrepancy(
                                  a,
                                  t.id,
                                  data[0],
                                  DateTime.now(),
                                ),
                              );
                          },
                          child: const Text('Report discrepancy'),
                        ),
                      if (t.inTransit > 0)
                        FilledButton(
                          onPressed: () async {
                            final data = await adminForm(
                              context,
                              'Receive transfer',
                              ['Received quantity'],
                              initial: ['${t.inTransit}'],
                            );
                            if (data != null && mounted)
                              run(
                                () => d.transfers.receive(
                                  a,
                                  t.id,
                                  newId('RCV'),
                                  int.parse(data[0]),
                                  DateTime.now(),
                                ),
                              );
                          },
                          child: const Text('Receive'),
                        ),
                      if ([
                        TransferStatus.draft,
                        TransferStatus.pendingApproval,
                        TransferStatus.approved,
                      ].contains(t.status))
                        TextButton(
                          onPressed: () => run(
                            () => d.transfers.transition(
                              a,
                              t.id,
                              TransferStatus.cancelled,
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }
        if (transfers.isEmpty)
          widgets.add(const OrientEmpty(label: 'No transfers recorded.'));
      case 'Roles':
        widgets.add(
          OrientPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Synthetic identity simulation only — not authentication.',
                ),
                if (ref.watch(legacyActorSwitcherProvider))
                  DropdownButtonFormField<Actor>(
                    value: a,
                    items: [
                      for (final actor in demoActors)
                        DropdownMenuItem(
                          value: actor,
                          child: Text(actor.role.name),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) ref.read(actorProvider.notifier).state = v;
                    },
                  ),
                const Text(
                  'Only the owner can assign non-privileged roles through employee management. Prescription verification requires a qualified pharmacist.',
                ),
              ],
            ),
          ),
        );
        for (final role in StaffRole.values.where((r) => match(r.name)))
          widgets.add(
            OrientPanel(
              child: ListTile(
                title: Text(role.name),
                subtitle: Text(
                  AccessPolicy.grants[role]!.map((p) => p.name).join(' · '),
                ),
              ),
            ),
          );
      case 'Attendance':
        widgets.add(
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: () async {
                  final data = await adminForm(
                    context,
                    'Schedule shift',
                    [
                      'Employee ID',
                      'Branch ID',
                      'Start (YYYY-MM-DD HH:mm)',
                      'End (YYYY-MM-DD HH:mm)',
                    ],
                    initial: [
                      '',
                      mainBranchId,
                      '${displayDate(now)} 09:00',
                      '${displayDate(now)} 17:00',
                    ],
                  );
                  if (data != null && mounted)
                    run(
                      () => d.attendance.saveShift(
                        a,
                        Shift(
                          newId('SHIFT'),
                          data[0],
                          data[1],
                          DateTime.parse(data[2]),
                          DateTime.parse(data[3]),
                        ),
                        DateTime.now(),
                      ),
                    );
                },
                child: const Text('New shift'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final data = await adminForm(
                    context,
                    'Leave request',
                    [
                      'Employee ID',
                      'Branch ID',
                      'Start date',
                      'End date (exclusive)',
                    ],
                    initial: [
                      '',
                      mainBranchId,
                      displayDate(now.add(const Duration(days: 1))),
                      displayDate(now.add(const Duration(days: 2))),
                    ],
                  );
                  if (data != null && mounted)
                    run(
                      () => d.attendance.requestLeave(
                        a,
                        LeaveRequest(
                          newId('LEAVE'),
                          data[0],
                          data[1],
                          DateTime.parse(data[2]),
                          DateTime.parse(data[3]),
                        ),
                        DateTime.now(),
                      ),
                    );
                },
                child: const Text('Request leave'),
              ),
            ],
          ),
        );
        for (final s
            in d.attendance
                .shifts(a)
                .where((s) => match('${s.id} ${s.employeeId} ${s.branchId}'))) {
          final r = d.attendance.record(a, s.id);
          widgets.add(
            OrientPanel(
              child: Column(
                children: [
                  ListTile(
                    title: Text('${s.employeeId} | ${s.branchId}'),
                    subtitle: Text(
                      '${s.start} → ${s.end}\n${r == null
                          ? 'Not checked in'
                          : r.outAt == null
                          ? 'Checked in'
                          : 'Worked ${r.worked!.inMinutes} minutes'}',
                    ),
                  ),
                  if (r == null)
                    TextButton(
                      onPressed: () => run(
                        () => d.attendance.checkIn(a, s.id, DateTime.now()),
                      ),
                      child: const Text('Check in'),
                    ),
                  if (r != null && r.outAt == null)
                    TextButton(
                      onPressed: () => run(
                        () => d.attendance.checkOut(a, s.id, DateTime.now()),
                      ),
                      child: const Text('Check out'),
                    ),
                ],
              ),
            ),
          );
        }
        for (final l
            in d.attendance
                .leaves(a)
                .where((l) => match('${l.employeeId} ${l.status.name}'))) {
          widgets.add(
            OrientPanel(
              child: Column(
                children: [
                  ListTile(
                    title: Text('Leave · ${l.employeeId}'),
                    subtitle: Text(
                      '${displayDate(l.start)} – ${displayDate(l.end)} | ${l.status.name}',
                    ),
                  ),
                  if (l.status == LeaveStatus.pending)
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: () => run(
                            () => d.attendance.decideLeave(
                              a,
                              l.id,
                              true,
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('Approve'),
                        ),
                        TextButton(
                          onPressed: () => run(
                            () => d.attendance.decideLeave(
                              a,
                              l.id,
                              false,
                              DateTime.now(),
                            ),
                          ),
                          child: const Text('Reject'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          );
        }
      case 'Notifications':
        widgets.add(
          ListTile(
            title: Text('${d.notices.unread(a)} unread'),
            trailing: TextButton(
              onPressed: () => run(() => d.notices.markAll(a)),
              child: const Text('Mark all read'),
            ),
          ),
        );
        for (final n
            in d.notices
                .visible(a)
                .where(
                  (n) => match('${n.category.name} ${n.entityId} ${n.branch}'),
                ))
          widgets.add(
            OrientPanel(
              child: ListTile(
                title: Text('${n.category.name} · ${n.entityId}'),
                subtitle: Text('${n.branch} | ${n.at}'),
                trailing: IconButton(
                  tooltip: 'Mark read',
                  onPressed: d.notices.read(a, n.id)
                      ? null
                      : () => run(() => d.notices.mark(a, n.id)),
                  icon: Icon(
                    d.notices.read(a, n.id)
                        ? Icons.done_all
                        : Icons.mark_email_read_outlined,
                  ),
                ),
              ),
            ),
          );
        widgets.add(
          OrientPanel(
            child: Column(
              children: [
                const Text('Notification preferences'),
                for (final c in NoticeCategory.values)
                  SwitchListTile(
                    title: Text(c.name),
                    value: !d.notices.muted(a, c),
                    onChanged: c == NoticeCategory.security
                        ? null
                        : (v) => run(() => d.notices.mute(a, c, !v)),
                  ),
              ],
            ),
          ),
        );
      case 'Settings':
        final s = d.settings.value;
        widgets.add(
          OrientPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name),
                Text('${s.language} | ${s.currency} | ${s.timezone}'),
                Text(
                  'Invoice prefix: ${s.invoicePrefix} | Low stock: ${s.lowStock} | Expiry days: ${s.expiryDays}',
                ),
                FilledButton(
                  onPressed: () async {
                    final data = await adminForm(
                      context,
                      'Local organization settings',
                      [
                        'Name',
                        'Contact',
                        'Language (English / Urdu)',
                        'Invoice prefix',
                        'Low stock threshold',
                        'Expiry days',
                        'Appearance (light / dark / system)',
                      ],
                      initial: [
                        s.name,
                        s.contact,
                        s.language,
                        s.invoicePrefix,
                        '${s.lowStock}',
                        '${s.expiryDays}',
                        s.appearance.name,
                      ],
                    );
                    if (data != null && mounted)
                      run(
                        () => d.settings.save(
                          a,
                          OrganizationSettings(
                            name: data[0],
                            contact: data[1],
                            language: data[2],
                            invoicePrefix: data[3],
                            lowStock: int.parse(data[4]),
                            expiryDays: int.parse(data[5]),
                            appearance: Appearance.values.byName(data[6]),
                          ),
                          DateTime.now(),
                        ),
                      );
                  },
                  child: const Text('Edit local settings'),
                ),
                const Text(
                  'Preferences are stored locally; business thresholds and language are not yet wired to every screen.',
                ),
                const Divider(),
                const Text(
                  'Supabase · Not connected\nFirebase · Not connected\nOrientRx-LM · Research pending\nPayments · Demo only',
                ),
              ],
            ),
          ),
        );
      case 'Audit':
        for (final e
            in d.audit
                .events(a, branch: a.organizationWide ? null : mainBranchId)
                .reversed
                .where(
                  (e) => match(
                    '${e.actorId} ${e.module} ${e.action} ${e.entityId} ${e.branch} ${e.at}',
                  ),
                ))
          widgets.add(
            OrientPanel(
              child: ListTile(
                title: Text('${e.module} · ${e.action}'),
                subtitle: Text(
                  '${e.id} | ${e.actorId} (${e.role.name})\n${e.entityId} | ${e.branch ?? 'Organization'} | ${e.at}',
                ),
                trailing: const Icon(Icons.lock_outline),
              ),
            ),
          );
        if (d.audit
            .events(a, branch: a.organizationWide ? null : mainBranchId)
            .isEmpty)
          widgets.add(const OrientEmpty(label: 'No audit events yet.'));
    }
    return OrientPage(
      title: widget.section,
      subtitle: 'Workforce and administration | synthetic local data',
      children: widgets,
    );
  }
}
