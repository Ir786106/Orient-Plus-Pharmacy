# Server role model
13 fixed roles from Phase 4 represented as codes with a granular permission mapping. Active auth.uid(), active organization membership, active assignment and branch membership required for scoped operations. Only owner/super_admin assignments may be organization-wide. Owner assignment RPC cannot assign self, owner or super_admin. Custom role creation and editing, revocation UI, AAL2 enforcement and audit on role changes beyond assignment remain pending.

Clinical permission requires pharmacist assignment plus verified, unexpired and unrevoked qualification for the branch. Owner and super_admin grants exclude clinical review. Assigned review record required for prescription read; no approval, dispensing or AI writes to reviewed records.
