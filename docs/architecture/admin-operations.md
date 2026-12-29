# Admin operations data model (mock implementation)

Admin uses Riverpod StateNotifier, a typed OperationsRepository, and an immutable OperationsSnapshot. No alternate identity or production data source. DemoOperationsRepository is synchronous and in-memory; customer demo is a separate read-only fixture, not synchronized with admin operations.

## Entities and planned relational mapping
| Domain type | PostgreSQL target | Important invariants |
|---|---|---|
| MedicineRecord | products / medicine_variants | Unique barcode; nonnegative integer PKR price; Rx classification cannot be silently downgraded |
| InventoryBatch | inventory_batches | Variant, lot, warehouse, branch scope, expiry, condition; quantity >= 0 |
| StockEvent | stock_movements | Immutable event, actor and reason in production; delta 0 permitted for block state |
| SaleReceipt / SaleLine | orders / order_items / invoices | Price snapshots, unique request key, exact integer totals |
| SaleAllocation | stock_reservations / fulfilled allocations | FEFO provenance by receipt and batch |
| RefundRecord | refunds | One full reversal per demo sale; no automatic restock; return quarantine |

## Mock workflow
Receive future-dated batches, record reason-coded adjustments, quarantine or recall (no release in demo), checkout validates non-Rx and available stock, allocates oldest expiry first in eligible batches, commits the whole snapshot only after all lines validate. Return preserves original allocation and creates quarantined return lots. Demo payment only; illustrative tax and discount are not legal or fiscal calculations.

## Production design gate
Backend must scope every record by organization and branch, validate roles and verified prescriptions, lock eligible batches transactionally, enforce idempotency and immutable accounting/stock movements, use server-computed amounts, and test RLS / concurrent last-unit cases. No schema deployed yet. Qualified pharmacist must approve any release of quarantined stock, classification change, or actual dispensing. No real patient data in this module.
