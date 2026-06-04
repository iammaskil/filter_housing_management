import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { P } from '../paths.js';

/**
 * Audit log infrastructure for Facility Maintenance.
 * Automatically logs changes to Complaints (when FM) and Financial Approvals.
 */

export const onComplaintWrittenAudit = onDocumentWritten(
    "estates/{estateId}/complaints/{complaintId}",
    async (event) => {
        const { estateId, complaintId } = event.params;
        const beforeData = event.data.before.data();
        const afterData = event.data.after.data();
        
        // Ensure it's an FM ticket
        const isFMBefore = beforeData?.is_facility_maintenance === true;
        const isFMAfter = afterData?.is_facility_maintenance === true;
        if (!isFMBefore && !isFMAfter) return;

        const db = getFirestore();
        let action = 'UPDATE';
        if (!beforeData && afterData) action = 'CREATE';
        if (beforeData && !afterData) action = 'DELETE';

        const performedBy = afterData?.updated_by || 'system';

        const auditLogRef = db.collection(`estates/${estateId}/audit_logs`).doc();
        
        await auditLogRef.set({
            id: auditLogRef.id,
            estate_id: estateId,
            entity_id: complaintId,
            entity_type: 'Ticket',
            action,
            performed_by: performedBy,
            performed_at: FieldValue.serverTimestamp(),
            previous_state: beforeData || null,
            new_state: afterData || null,
        });
    }
);

export const onFinancialApprovalWrittenAudit = onDocumentWritten(
    "estates/{estateId}/financial_approvals/{approvalId}",
    async (event) => {
        const { estateId, approvalId } = event.params;
        const beforeData = event.data.before.data();
        const afterData = event.data.after.data();

        const db = getFirestore();
        let action = 'UPDATE';
        if (!beforeData && afterData) action = 'CREATE';
        if (beforeData && !afterData) action = 'DELETE';

        const performedBy = afterData?.updated_by || 'system';

        const auditLogRef = db.collection(`estates/${estateId}/audit_logs`).doc();
        
        await auditLogRef.set({
            id: auditLogRef.id,
            estate_id: estateId,
            entity_id: approvalId,
            entity_type: 'FinancialApproval',
            action,
            performed_by: performedBy,
            performed_at: FieldValue.serverTimestamp(),
            previous_state: beforeData || null,
            new_state: afterData || null,
        });
    }
);
