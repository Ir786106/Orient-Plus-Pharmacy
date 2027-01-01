# Manual acceptance scenarios (synthetic data only)

| ID | Preconditions | Steps | Expected | Actual / status |
|---|---|---|---|---|
| A1 | Demo build | Select Customer, Browse, search fictional product, add to Cart, remove item | Quantity/subtotal update, checkout remains disabled | Not manually executed |
| A2 | Authorized isolated connected account | Sign in, inspect catalog and My orders, reload | No mock results, scoped reads only | Blocked local runtime |
| B | Demo Pharmacist and Customer | Open Rx and Review | Clearly unavailable; no upload/approval | Not manually executed |
| C | Demo Owner | Inspect Products, Inventory, Suppliers, Purchases; use synthetic batch/PO and Transfers | In-memory validation, no real records | Not manually executed |
| D | Demo Cashier | Open POS, synthetic sale/refund when eligible | FEFO and receipt; no real charge | Not manually executed |
| E | Demo | Inspect Cart and finance/payment labels | No real payment or checkout available | Not manually executed |
| F | Demo Delivery Rider | Open role overview | No assignment or proof-of-delivery action | Not manually executed |
| G | Demo Customer | Try unauthorized admin route or navigate using role menus | Denied; no elevated UI | Prior automated widget test; manual pending |
| H | Isolated backend | Competing orders, retry, reconnect | One reservation winner; rollback/idempotency; no duplicate | Prior CI backend verified; complete UI journey blocked |
| I | Demo build | Open all roles; test 360/390/768/1024/1440dp, theme, keyboard, large text, Urdu | No overflow or stranded navigation; localization gaps recorded | Not manually executed |
| J | Connected login test | Empty sign-in, bad email reset, valid test email reset | Visible validation; no request for invalid input | New widget test prepared; manual pending |

Do not submit genuine prescriptions, customer details, banking credentials, or payments. Record version, role, platform, steps, expected/actual, screenshot without sensitive data, defect ID and retest outcome. No user has accepted any scenario yet.
