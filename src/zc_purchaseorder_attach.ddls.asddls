@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Order Attachment'
@Metadata.allowExtensions: true
define view entity ZC_PurchaseOrder_Attach
  as projection on ZI_PurchaseOrderAttachTP
{
  key AttachUuid,
      PoNumber,
      Filename,


      @Semantics.largeObject: {
        mimeType: 'MimeType',
        fileName: 'Filename',
        contentDispositionPreference: #INLINE
      }
      Attachment,
      @Semantics.mimeType: true
      MimeType,
      LocalLastChangedAt,
      _PoHeader : redirected to parent ZC_PurchaseOrder
}
