# Unified application screen inventory - Phase 8QA (2027-01-01)

Source audit against baseline cd45d04e3c3aefee874233c96acb3df20e366647f361619c01a259c3bb9e53dc. This inventories top-level routes and connected surfaces, not every dialog or control. "Mock-connected" means in-memory synthetic state, never live persistence. Prior CI 53122540157 verified 11 widgets and five web builds; it did not visually inspect every route. New role entry tests are prepared for the current checkpoint.

| ID | Route/surface | Role | Source (relative) | UI/backend status | Acceptance |
|---|---|---|---|---|---|
| S01 | Demo welcome (before routing) | All 14 | apps/orient_plus_app/lib/app.dart | UI only; synthetic roles, no authentication | User acceptance pending |
| S02 | /home | Customer | apps/customer_app/lib/main.dart HomePage | Mock-connected links | Pending |
| S03 | /catalog | Customer | customer main CatalogPage | Mock-connected search, count, Rx gate | Pending |
| S04 | /rx | Customer | customer main PrescriptionPage | UI only; upload deliberately unavailable | Blocked |
| S05 | /cart | Customer | customer main CartPage | Mock-connected quantities, subtotal; checkout disabled | Blocked for order |
| S06 | /account | Customer | customer main AccountPage | UI only; profile/orders not connected here | Blocked |
| S07 | /dashboard | Owner, Super Admin | apps/admin_app/lib/operations_pages.dart DashboardPage | Mock-connected summaries | Pending |
| S08 | /products | Owner, Super Admin | operations_pages.dart CatalogPage | Mock-connected product edits | Pending |
| S09 | /inventory | Owner, Super Admin, Inventory Manager | operations_pages.dart InventoryPage | Mock-connected batches, adjustment/recall; database RPC independent | Pending |
| S10 | /pos | Owner, Super Admin, Cashier | apps/admin_app/lib/pos_page.dart | Mock-connected FEFO sale/refund; database RPC independent | Pending |
| S11 | /orders | Owner, Super Admin | apps/admin_app/lib/main.dart OrdersPage | UI only; fulfillment pending | Blocked |
| S12 | /review | Pharmacist | admin main ReviewPage | UI only; no clinical approval action | Blocked |
| S13 | /suppliers | Owner, Super Admin, Procurement Officer | apps/admin_app/lib/procurement_pages.dart SuppliersPage | Mock-connected suppliers/profile/payments | Pending |
| S14 | /purchases | Same as S13 | procurement_pages.dart PurchasesPage | Mock-connected purchase/receiving; database procurement RPC independent | Pending |
| S15 | /customers | Owner, Super Admin | apps/admin_app/lib/business_pages.dart CustomersPage | Mock-connected CRM | Pending |
| S16 | /finance | Owner, Super Admin, Accountant | business_pages.dart FinancePage | Mock-connected reports | Pending |
| S17 | /employees | Owner, Super Admin, HR Manager | apps/admin_app/lib/administration_pages.dart | Mock-connected workforce | Pending |
| S18 | /branches | Owner, Super Admin | administration_pages.dart | Mock-connected branches | Pending |
| S19 | /transfers | Owner, Super Admin, Inventory Manager | administration_pages.dart | Mock-connected workflow; database transfer RPC independent | Pending |
| S20 | /roles | Organization-wide if route permission permits | administration_pages.dart | Mock-connected role presentation; server assignments independent | Pending |
| S21 | /attendance | Owner, Super Admin, HR Manager | administration_pages.dart | Mock-connected attendance/leave | Pending |
| S22 | /notifications | Owner, Super Admin | administration_pages.dart | Mock-connected audit-derived notices; no live FCM | Pending |
| S23 | /settings | Owner, Super Admin | administration_pages.dart | Mock-connected settings | Pending |
| S24 | /audit | Owner, Super Admin, Auditor | administration_pages.dart | Mock-connected ledger; server audit independent | Pending |
| S25 | /workspace | Restricted staff | apps/orient_plus_app/lib/app.dart RoleOverview | UI only; role-specific unavailable message | Pending entry, blocked operation |
| S26 | /status | Branch Manager, Customer Support, Delivery Manager, Delivery Rider | same RoleOverview | UI only; same unavailable message | Pending entry |
| S27 | /denied | All | app.dart | UI only; route guard, not server authorization | Prior customer negative widget test |
| S28 | Sign-in/password reset | Connected | packages/data_access/lib/connected_app.dart LoginPage | Native Supabase Auth adapter; no Firebase/Google UI | Isolated Auth API historical, UI pending |
| S29 | Authorized workspace / denied / retry | Connected | apps/orient_plus_app/lib/connected.dart AuthorizedWorkspace | Backend implemented scope lookup, no synthetic fallback | Scope contract history; UI pending |
| S30 | Connected catalog / my orders | Customer | connected_app.dart ConnectedHome | Backend implemented read-only | Prior REST integration; UI pending |
| S31 | Connected scoped inventory | Inventory Manager | connected.dart ConnectedStaffRead | Backend implemented read-only | Prior REST integration; UI pending |
| S32 | Connected other staff workspace | Remaining roles | connected.dart ConnectedStaffRead | UI only, reads assignment scope; writes disabled | Blocked |

Route eligibility is enforced by synthetic routing or connected scope resolution respectively; server RLS/RPC authorization remains authoritative. Demo route selectors are not genuine permissions. Dialogs attached to routes: medicine/batch/adjustment, supplier/profile/payment, purchase/receiving, customer/profile, workforce/branch/transfer, POS confirmations; all use their parent synthetic domain state. No manual UI acceptance, device startup, persistence, or real clinical approval inferred.
