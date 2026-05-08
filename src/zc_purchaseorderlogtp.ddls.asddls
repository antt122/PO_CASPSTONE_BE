@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Protect view for ZI_PURCHASEORDERLOGTP'
@Metadata.allowExtensions: true
define view entity ZC_PURCHASEORDERLOGTP as projection on ZI_PurchaseOrderLogTP
{
    key LogID,
    PoNumber,
    PoItem,
    FieldName,
    OldValue,
    NewValue,
    ChangedBy,
    ChangedAt,
    ChangeReason,
    _PoHeader : redirected to parent ZC_PurchaseOrder
}
