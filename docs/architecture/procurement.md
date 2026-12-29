# Procurement and CRM milestone architecture

## Single-branch demo data flow
Supplier → draft PO → approval → one lot receipt → existing inventory ledger → POS FEFO allocation. Partial receipts update the PO status. Receipt request IDs are idempotent; supplier invoice references and batch IDs are checked before mutation. Returns reference the originating receipt, cannot exceed remaining received units or physical stock, and create a stock adjustment. Payments decrease outstanding supplier payables; returns after settlement that would create a supplier credit balance are intentionally rejected until credit-note/refund accounting exists.

The procurement and POS controllers share the same OperationsRepository instance. Receiving refreshes the inventory state immediately. This is synchronous in-memory simulation: a future database adapter must use an authorized, locked transaction spanning receipt, stock movement, order state and supplier liability with unique idempotency constraints. A single receipt currently corresponds to one invoice reference/lot; multi-lot invoice lines are a future extension.

## CRM and reporting
CustomerRepository stores immutable synthetic customer fields and feedback; POS attaches stable profile IDs (existing legacy A/B identifiers retained). Customer history is derived from the POS ledger; refunds reverse illustrative loyalty points. No real customers or clinical information may be entered. Frontend demo storage is not authorization.

LedgerReport aggregates actual mock receipt/refund/payment events over a half-open date interval, plus current accounts payable and gross sold units by product. All money uses integer PKR minor units. Gross POS receipts include illustrative tax; not statutory turnover. Opening batch cost, expense, tax and receivable accounting are absent; COGS, inventory valuation and profit remain unavailable, not estimated from sales. CSV clipboard export contains aggregates only.

## Backend integration planning
Future PostgreSQL: suppliers, purchase_orders, purchase_order_items, goods_receipts, goods_receipt_items, supplier_invoices, supplier_credit_notes, supplier_payments, customers, customer_feedback. Add organization/branch scope and unique idempotency keys, immutable stock movements and explicit role permissions. Use RPC transaction for approval/receiving/return/payment with authenticated actor, branch scope and audit event. Record stable customer UUID on sales; maintain private contact fields and RLS. APIs must reject unauthorized actors even if clients allow navigation. No migration deployed in this milestone.

## Scope boundaries
Single branch and local memory only. Do not add inter-branch stock movement until branch-aware stock ownership, transfer in-transit and reconciliation are implemented. Suppliers and customers are fictional. No live payment, tax filing, clinical approval or fulfillment.
