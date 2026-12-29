enum Permission {
  dashboard,
  catalog,
  inventory,
  pos,
  orders,
  review,
  procurement,
  customers,
  finance,
  workforce,
  branches,
  transferView,
  transferCreate,
  transferApprove,
  transferDispatch,
  transferReceive,
  attendance,
  leaveApprove,
  roles,
  notifications,
  settings,
  audit,
  export,
  aiAdmin,
}

const mainBranchId = 'BR-MAIN';
const demoOrganizationId = 'ORG-DEMO';

enum StaffRole {
  owner,
  superAdmin,
  branchManager,
  pharmacist,
  cashier,
  inventoryManager,
  procurementOfficer,
  accountant,
  hrManager,
  customerSupport,
  deliveryManager,
  deliveryRider,
  auditor,
}

class Actor {
  Actor(
    this.id,
    this.role,
    Iterable<String> branches, {
    this.qualifiedPharmacist = false,
    this.active = true,
  }) : branches = Set.unmodifiable(branches);
  final String id;
  final StaffRole role;
  final Set<String> branches;
  final bool qualifiedPharmacist, active;
  bool get organizationWide =>
      role == StaffRole.owner || role == StaffRole.superAdmin;
}

class AccessPolicy {
  static final Map<StaffRole, Set<Permission>> grants = Map.unmodifiable({
    StaffRole.owner: Set.unmodifiable(
      Permission.values.where((p) => p != Permission.review),
    ),
    StaffRole.superAdmin: Set.unmodifiable(
      Permission.values.where(
        (p) => p != Permission.review && p != Permission.roles,
      ),
    ),
    StaffRole.branchManager: const {
      Permission.dashboard,
      Permission.catalog,
      Permission.inventory,
      Permission.pos,
      Permission.orders,
      Permission.procurement,
      Permission.customers,
      Permission.finance,
      Permission.workforce,
      Permission.branches,
      Permission.transferView,
      Permission.transferCreate,
      Permission.transferApprove,
      Permission.transferDispatch,
      Permission.transferReceive,
      Permission.attendance,
      Permission.leaveApprove,
      Permission.notifications,
      Permission.audit,
    },
    StaffRole.pharmacist: const {
      Permission.dashboard,
      Permission.catalog,
      Permission.review,
      Permission.notifications,
    },
    StaffRole.cashier: const {
      Permission.dashboard,
      Permission.catalog,
      Permission.pos,
      Permission.notifications,
    },
    StaffRole.inventoryManager: const {
      Permission.dashboard,
      Permission.inventory,
      Permission.transferView,
      Permission.transferCreate,
      Permission.transferDispatch,
      Permission.transferReceive,
      Permission.notifications,
    },
    StaffRole.procurementOfficer: const {
      Permission.dashboard,
      Permission.procurement,
      Permission.notifications,
    },
    StaffRole.accountant: const {
      Permission.dashboard,
      Permission.finance,
      Permission.export,
      Permission.notifications,
    },
    StaffRole.hrManager: const {
      Permission.dashboard,
      Permission.workforce,
      Permission.attendance,
      Permission.leaveApprove,
      Permission.notifications,
    },
    StaffRole.customerSupport: const {
      Permission.dashboard,
      Permission.customers,
      Permission.orders,
      Permission.notifications,
    },
    StaffRole.deliveryManager: const {
      Permission.dashboard,
      Permission.orders,
      Permission.notifications,
    },
    StaffRole.deliveryRider: const {Permission.notifications},
    StaffRole.auditor: const {
      Permission.audit,
      Permission.export,
      Permission.notifications,
    },
  });
  bool allows(Actor actor, Permission permission, {String? branch}) {
    if (!actor.active ||
        !RegExp(r'^[A-Za-z0-9_.:-]{1,100}$').hasMatch(actor.id) ||
        !(grants[actor.role]?.contains(permission) ?? false))
      return false;
    if (permission == Permission.review &&
        (!actor.qualifiedPharmacist || actor.role != StaffRole.pharmacist))
      return false;
    return branch == null
        ? actor.organizationWide
        : actor.organizationWide || actor.branches.contains(branch);
  }

  void require(Actor actor, Permission permission, {String? branch}) {
    if (!allows(actor, permission, branch: branch))
      throw StateError('Access denied: ${permission.name}');
  }

  void assignRole(Actor actor, String target, StaffRole role) {
    require(actor, Permission.roles);
    if (actor.id == target ||
        role == StaffRole.owner ||
        role == StaffRole.superAdmin)
      throw StateError('Privileged or self assignment denied');
  }
}
