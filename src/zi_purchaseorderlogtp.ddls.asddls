@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Log thay đổi PO'
@Metadata.allowExtensions: true

/* This section configures the Change Log as a child entity in the 
   Business Object hierarchy, ensuring every log is tied to a specific PO.
*/
define view entity ZI_PurchaseOrderLogTP
  as select from zpochange
  association to parent ZI_PurchaseOrderTP as _PoHeader 
    on $projection.PoNumber = _PoHeader.PoNumber
{
  /* This key configures the unique technical ID for each log entry, 
     enabling precise tracking of sequential changes.
  */
  key log_id       as LogID,
      po_number    as PoNumber,
      po_item      as PoItem,
      
      /* This section configures the Delta Tracking fields, identifying 
         which specific technical field was changed and its value transition.
      */
      field_name   as FieldName,
      old_value    as OldValue,
      new_value    as NewValue,
      
      /* This logic configures the capture of the user's justification 
         for the modification, essential for business compliance.
      */
      change_reason as ChangeReason,
      
      /* This annotation configures the automatic capture of the user ID 
         responsible for the change, sourced from the system session.
      */
      @Semantics.user.createdBy: true
      changed_by   as ChangedBy,
      
      /* This annotation configures the high-precision system timestamp 
         to record exactly when the modification was finalized.
      */
      @Semantics.systemDateTime.lastChangedAt: true
      changed_at   as ChangedAt,
      
      _PoHeader
}
