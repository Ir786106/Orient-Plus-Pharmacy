# Feature completion matrix - initial source audit

Scope: 32 top-level surfaces listed in screen-inventory.md plus cross-cutting workflows below. No arbitrary completion percentage. Status applies to the complete connected feature, not isolated domain logic. Historical evidence is exact-source run 53122540157, not a new run.

| Feature | Status | Evidence / next gate |
|---|---|---|
| Demo role selection and routing | Mock-connected | 14 roles in WorkspaceRole; prior 5 unified widgets; expanded all-role test pending |
| Native sign-in/reset | Backend implemented | SupabaseGateway + LoginPage; isolated Auth REST checks historical; real UI session pending |
| Firebase email/Google OAuth/linking | Not implemented | Private registry only; resolver, account provisioning, migration, provider sessions pending |
| Customer catalogue and order history | Backend implemented | ConnectedReadRepository; authenticated read UI only; actual persistence journey pending |
| Customer search/cart | Mock-connected | Customer main; synthetic catalogue/cart |
| Customer profile/addresses/favorites | UI only | Account placeholder; connected write APIs/UI pending |
| Customer checkout/COD/cancel | Backend implemented | create_order/cancel_order RPC and isolated transactional tests; UI checkout disabled |
| Prescription upload/OCR/review | UI only | Private storage policies and review constraints; client upload and approval disabled |
| Dashboard | Mock-connected | Admin operations page; no connected analytics |
| Medicines/batches/stock adjustments | Mock-connected | Demo pages; independent adjust_stock RPC and inventory reads; connected writes pending |
| FEFO/POS/refund | Mock-connected | Demo POS; independent create_cash_sale/refund_cash_sale RPC; connected UI missing |
| Procurement/goods receipt | Mock-connected | Demo purchases; independent procurement RPC; connected UI missing |
| Supplier records/payments/returns | Mock-connected | Demo supplier/finance state; no verified connected supplier mutation |
| CRM/loyalty/feedback/support | Mock-connected | Demo CRM; actual support/preferences workflows pending |
| Finance/expenses/reconciliation | Mock-connected | Synthetic reports; actual merchant settlement pending |
| Workforce/shifts/attendance | Mock-connected | Demo administration; connected UI absent |
| Branches/roles/settings/audit | Mock-connected | Demo administration; independent server role/settings RPC and audit; no connected mutation UI |
| Transfers/reconciliation | Mock-connected | Demo transitions; independent create/approve/dispatch/receive/reconcile RPC |
| Notifications/FCM | Mock-connected | Local notices; FCM not connected |
| Assigned delivery/COD remittance | UI only | Restricted overview; workflow pending |
| Raast/bank/payment gateways | Not implemented | No merchant credentials or real payment activation |
| OrientRx-LM/OCR | Not implemented | No evaluated model or OCR integration |
| English/Urdu RTL | Partial UI only | English strings, theme/adaptive shell; full localization and responsive acceptance pending |
| Backup/monitoring/scaling | Not implemented | See production-readiness tracker; no performance measurements |
| Android/Windows native packages | Integration tested (prior artifact validation only) | v0.7.0-demo; device install/startup not tested |
| Web | Integration tested (prior compilation only) | 5 builds; actual browser/manual startup pending |

No feature is classified User acceptance tested. Backend tests do not imply integrated screen functionality.
