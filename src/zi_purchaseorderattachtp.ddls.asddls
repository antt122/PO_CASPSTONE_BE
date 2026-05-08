@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Order Attachment'

define view entity ZI_PurchaseOrderAttachTP
  as select from zpoattach
  association to parent ZI_PurchaseOrderTP as _PoHeader on $projection.PoNumber = _PoHeader.PoNumber
{
  key attach_uuid           as AttachUuid,
      ponumber              as PoNumber,

      @Semantics.largeObject: {
          mimeType: 'MimeType',
          fileName: 'Filename',
          contentDispositionPreference: #INLINE
      }
      attachment            as Attachment,

      @Semantics.mimeType: true
      mime_type             as MimeType,
      filename              as Filename,
      local_last_changed_at as LocalLastChangedAt,

      _PoHeader
}
